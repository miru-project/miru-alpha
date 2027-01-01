import 'dart:async';
import 'dart:io';

import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/utils/network/index.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:miru_alpha/provider/watch/chapter_watch_cache.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
part 'extension_provider.g.dart';

/// Thrown when the V2 watch call resolved the mirror groups but resolving
/// the chosen mirror failed. Carries the resolved [v2watch] so the error UI
/// can offer the remaining mirrors as a fallback ("Switch Mirror").
class WatchMirrorException implements Exception {
  const WatchMirrorException(this.v2watch, this.cause, {this.mirrorUrl});

  final pb_extension.ExtensionWatch v2watch;
  final Object cause;

  /// The one that failed.
  final String? mirrorUrl;

  @override
  String toString() => 'Mirror resolution failed: $cause';
}

/// The one watch session: the content pipeline for whichever watch surface is
/// open. The shell injects the request on entry — and re-injects on every
/// episode / mirror change — through [WatchSession.load]; leaving the page
/// disposes the element back to the idle state. Not a family: the request
/// args belong to the page that is open, not to provider identity.
@riverpod
class WatchSession extends _$WatchSession {
  String? _watchUrl;
  String? _detailUrl;
  ExtensionMeta? _meta;
  String? _mirrorUrl;

  /// Watch url the data in [state] belongs to: right after a switch it is
  /// still the chapter before. Null = nothing loaded.
  String? get loadedUrl => _loadedUrl;
  String? _loadedUrl;

  /// Bumped per fetch; a stale completion never overwrites a newer one.
  int _fetchToken = 0;

  @override
  AsyncValue<WatchResult> build() {
    ref.onDispose(() {
      _watchUrl = null;
      _detailUrl = null;
      _meta = null;
      _mirrorUrl = null;
      _loadedUrl = null;
    });
    return const AsyncLoading();
  }

  /// Loads the content for [watchUrl]. The shell's effect keys on the
  /// selected episode's url and the chosen mirror, so both drive this.
  Future<void> load({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  }) async {
    _watchUrl = watchUrl;
    _detailUrl = detailUrl;
    _meta = meta;
    _mirrorUrl = mirrorUrl;
    await _fetch();
  }

  /// Asks the extension again. A stream that stopped playing is still in the
  /// cache: its link is dead, a new one is needed.
  Future<void> retry() {
    if (_watchUrl case final url?) WatchChapterCache.evict(url);
    return _fetch();
  }

  Future<void> _fetch() async {
    final watchUrl = _watchUrl;
    final detailUrl = _detailUrl;
    final meta = _meta;
    if (watchUrl == null || detailUrl == null || meta == null) return;
    final token = ++_fetchToken;
    // A chapter the reader windows already resolved must not take the app
    // through another loading pass: hit the shared cache and hand the
    // session the same result, synchronously enough that no loading branch
    // is mounted at all.
    var cached = WatchChapterCache.peek(watchUrl, mirrorUrl: _mirrorUrl);
    // A cached stream may be older than a download finished since: look for
    // the file before replaying it. A reader moving between chapters skips
    // this, so its flips stay synchronous.
    if (cached != null &&
        cached.data is! proto.Download &&
        (_loadedUrl == null || meta.type == ExtensionType.bangumi)) {
      state = const AsyncLoading();
      final saved = await findFinishedDownload(
        watchUrl: watchUrl,
        detailUrl: detailUrl,
        package: meta.packageName,
      );
      if (token != _fetchToken) return;
      if (saved != null) {
        WatchChapterCache.evict(watchUrl);
        cached = WatchResult(data: saved);
      }
    }
    if (cached != null) {
      _loadedUrl = watchUrl;
      state = AsyncData(cached);
      return;
    }
    state = const AsyncLoading();
    try {
      final result = await WatchChapterCache.resolve(
        watchUrl: watchUrl,
        detailUrl: detailUrl,
        meta: meta,
        mirrorUrl: _mirrorUrl,
      );
      if (token != _fetchToken) return;
      _loadedUrl = watchUrl;
      state = AsyncData(result);
    } catch (error, stack) {
      if (token != _fetchToken) return;
      state = AsyncError(error, stack);
    }
  }
}

/// The finished download of an episode, or null when there is none to play
/// (never downloaded, still running, or its file is gone).
Future<proto.Download?> findFinishedDownload({
  required String watchUrl,
  required String detailUrl,
  required String package,
}) async {
  try {
    final downloaded = await MiruGrpcClient.downloadClient
        .getDownloadByPackageWatchUrlDetailUrl(
          proto.GetDownloadByPackageWatchUrlDetailUrlRequest(
            package: package,
            watchUrl: watchUrl,
            detailUrl: detailUrl,
          ),
        );
    final savePath = downloaded.download.savePath;
    // ONLY a finished artifact short-circuits to local. The DB row exists
    // from the moment the task starts (SyncDB on task creation) with
    // savePath pointing at the temp page dir — trusting existence alone
    // served a half-written download to the reader. An in-progress or
    // paused download falls through to the network watch (the "remote"
    // source); once the task completes, this resolver picks the local file
    // up on the next resolve.
    //
    // The deliverable must be a FILE: page tasks whose packaging failed or
    // whose artifact was cleaned up leave savePath pointing at an empty
    // (but existing) directory — existsSync alone is true there, and the
    // reader opened a 0/0 chapter instead of streaming. A directory (or a
    // missing path) falls through to remote.
    final saveFile = File(savePath);
    final isFinished =
        downloaded.download.status == proto.DownloadStatus.COMPLETED &&
        await saveFile.exists() &&
        !await Directory(savePath).exists();
    if (isFinished) {
      return downloaded.download;
    }
    // The row claims COMPLETED but the artifact is gone (deleted on disk,
    // cleared storage, a failed packaging). Unmark it — the row would
    // otherwise keep rendering a downloaded check on the detail page for a
    // chapter that can no longer be read offline. The backend refuses to
    // downgrade a COMPLETED row, so the record is dropped outright; the
    // detail page re-reads its download rows on init, so it unchecks on the
    // next visit.
    if (downloaded.download.status == proto.DownloadStatus.COMPLETED) {
      logger.warning(
        'Download artifact missing for $watchUrl, unmarking: $savePath',
      );
      try {
        await MiruGrpcClient.downloadClient.deleteDownload(
          proto.DeleteDownloadRequest()..id = downloaded.download.id,
        );
      } catch (e) {
        logger.warning('Failed to unmark dead download row: $e');
      }
    }
    return null;
  } catch (_) {
    // The backend answers "no such download" with an error.
    return null;
  }
}

/// The content pipeline the session runs: download short-circuit, extension
/// watch call, V2 mirror resolution.
/// The mirror with [url], whichever group it is in, else the extension's own
/// default. Null when it has none.
pb_extension.ExtensionMirror? pickMirror(
  pb_extension.ExtensionWatch watch,
  String? url,
) {
  for (final group in watch.groups) {
    for (final mirror in group.mirrors) {
      if (mirror.url == url) return mirror;
    }
  }
  if (watch.groups.isEmpty) return null;
  final mirrors = watch.groups
      .firstWhere(
        (group) => watch.hasDefaultGroup() && group.title == watch.defaultGroup,
        orElse: () => watch.groups.first,
      )
      .mirrors;
  final index = watch.hasDefaultIndex() ? watch.defaultIndex : 0;
  return mirrors.elementAtOrNull(index < 0 ? 0 : index) ?? mirrors.firstOrNull;
}

Future<WatchResult> resolveWatch({
  required String watchUrl,
  required String detailUrl,
  required ExtensionMeta meta,
  String? mirrorUrl,
}) async {
  final saved = await findFinishedDownload(
    watchUrl: watchUrl,
    detailUrl: detailUrl,
    package: meta.packageName,
  );
  if (saved != null) return WatchResult(data: saved);

  var watchResult = await MiruCoreEndpoint.watch(
    watchUrl,
    meta.packageName,
    meta,
  );
  if (meta.api == "2" && watchResult is pb_extension.ExtensionWatch) {
    if (pickMirror(watchResult, mirrorUrl) case final mirror?) {
      try {
        final resolved = await MiruCoreEndpoint.mirror(
          meta.packageName,
          mirror.url,
        );
        return WatchResult(
          data: resolved,
          v2watch: watchResult,
          mirrorUrl: mirror.url,
        );
      } catch (e) {
        // The mirror list itself resolved — surface it so the error UI
        // can offer another mirror instead of a dead-end retry.
        throw WatchMirrorException(watchResult, e, mirrorUrl: mirror.url);
      }
    }
    throw Exception("Can't find mirror link in extension V2");
  }

  return WatchResult(data: watchResult);
}

@riverpod
Future<List<ExtensionRepo>> fetchExtensionRepo(Ref ref) async {
  final result = await GithubNetwork.fetchRepo();
  return result;
}

Future<Detail?> fetchDetailFromExtension(String pkg, String url) async {
  final data = await MiruCoreEndpoint.detail(pkg, url);

  await MiruCoreEndpoint.upsertDbDetail(data);
  return data;
}

Future<Detail?> fetchDetailFromDb(String pkg, String detailUrl) async {
  final dbDetail = await MiruCoreEndpoint.getDbDetail(pkg, detailUrl);
  if (dbDetail != null) {
    return dbDetail;
  } else {
    return null;
  }
}

@riverpod
Future<Detail> fetchDetail(
  Ref ref,
  String pkg,
  String url, {
  bool force = false,
}) async {
  if (force) {
    final detail = await fetchDetailFromExtension(pkg, url);
    return detail!;
  }
  final detail =
      await fetchDetailFromDb(pkg, url) ??
      await fetchDetailFromExtension(pkg, url);
  return detail!;
}

@riverpod
Future<List<ExtensionListItem>> fetchExtensionLatest(
  Ref ref,
  String pkg,
  int page,
) async {
  return await MiruCoreEndpoint.latest(pkg, page);
}

@riverpod
Future<List<ExtensionListItem>> fetchExtensionSearch(
  Ref ref,
  String package,
  String query,
  int page, {
  proto.FilterSelection? filter,
}) async {
  final result = await MiruCoreEndpoint.search(
    package,
    query,
    page,
    filter: filter,
  );
  return result;
}

/// Search results kept for the lifetime of one `/search` page visit.
///
/// The result providers are `autoDispose`, so any rebuild that swaps the body
/// (a sort/filter chip, a layout switch) can tear a family entry down and the
/// next build would hit the extension's origin server again for data it
/// already has. This cache holds the last successful page per
/// `(package, query, page)` and is cleared when the page itself is disposed —
/// not when a chip changes.
class SearchResultCache {
  final Map<String, List<ExtensionListItem>> _pages =
      <String, List<ExtensionListItem>>{};

  /// Number of cached pages.
  int get length => _pages.length;

  static String key(String package, int page, String? query) =>
      '$package\u0000${query ?? ''}\u0000$page';

  /// The cached page, or the result of [fetch] stored for next time.
  ///
  /// [fetch] runs at most once per key until that key is [evict]ed or the whole
  /// cache is [clear]ed: that is what stops a chip change from re-querying the
  /// extension.
  Future<List<ExtensionListItem>> getOrFetch(
    String package,
    int page,
    String? query,
    Future<List<ExtensionListItem>> Function() fetch, {
    bool forceRefresh = false,
  }) async {
    final k = key(package, page, query);
    if (!forceRefresh) {
      final hit = _pages[k];
      if (hit != null) return hit;
    }
    final result = await fetch();
    _pages[k] = result;
    return result;
  }

  /// Drops one page, or every page of one source/query.
  ///
  /// The retry and pull-to-refresh paths `ref.invalidate` the provider; without
  /// dropping the cached entry first that refetch would hand the same stored
  /// list straight back and the retry would silently do nothing.
  void evict(String package, String? query) {
    _pages.removeWhere((k, _) {
      final parts = k.split('\u0000');
      return parts.isNotEmpty &&
          parts[0] == package &&
          parts.length > 1 &&
          parts[1] == (query ?? '');
    });
  }

  void clear() => _pages.clear();
}

/// The page-scoped cache instance.
final SearchResultCache searchResultCache = SearchResultCache();

/// Drops every cached search page. Called when the `/search` page unmounts, so
/// a fresh visit re-queries the extensions.
void clearSearchResultCache() => searchResultCache.clear();

@riverpod
Future<List<ExtensionListItem>> fetchExtensionSearchLatest(
  Ref ref,
  String package,
  int page, {
  String? query,
  proto.FilterSelection? filter,
}) async {
  final hasFilter =
      filter?.selections.values.any(
        (v) => v.values.where((e) => e.isNotEmpty).isNotEmpty,
      ) ??
      false;

  // Filtered searches are never cached: the filter selection is the identity of
  // the request and it changes per extension dialog.
  if (hasFilter) {
    return MiruCoreEndpoint.search(package, query ?? "", page, filter: filter);
  }

  return searchResultCache.getOrFetch(
    package,
    page,
    query,
    () => (query == null || query.isEmpty)
        ? MiruCoreEndpoint.latest(package, page)
        : MiruCoreEndpoint.search(package, query, page),
  );
}
