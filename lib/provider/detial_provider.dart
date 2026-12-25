import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:miru_alpha/utils/tracking/tracker_record.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/tracking/tmdb_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/core/toast.dart';

part 'detial_provider.g.dart';

/// Lifecycle of the upstream `GetDetail` gRPC call inside [Detial]. The page
/// widgets switch on this to render a skeleton, real content, or an inline retry
/// tile — without each one having to know the others exist.
enum DetialStatus { loading, ready, error }

class DetialState {
  final ValueNotifier<int> selectedGroup;
  final List<History> historyList;
  final List<proto.Download> downloadList;
  final TMDBDetail? tmdbDetail;
  final String castSource;
  final proto.Detail? detailInfo;

  /// Where the [GetDetail] call currently is. Defaults to [DetialStatus.loading]
  /// so the first frame of every page is askeleton instead of a content flash.
  final DetialStatus status;

  /// Last error message from a failed [GetDetail] call; null while loading or
  /// after a successful retry.
  final String? lastError;

  /// Stack trace of the last failed [GetDetail] call, feeding the error
  /// details block; null while loading or after a successful retry.
  final StackTrace? lastErrorStack;

  /// Optional toast message to show to user (e.g., refresh failed, using cached data).
  final String? toastMessage;

  /// Monotonic counter incremented by [Detial.retry]. Every retry bumps it so
  /// widgets can use it as a `ref.watch` key to rebuild independently.
  final int retryToken;

  /// Explicit refresh in flight; cached content stays on screen meanwhile.
  final bool refreshing;

  static const undefined = Object();

  DetialState({
    required this.selectedGroup,
    this.historyList = const [],
    this.downloadList = const [],
    this.tmdbDetail,
    this.castSource = "tmdb",
    this.detailInfo,
    this.status = DetialStatus.loading,
    this.lastError,
    this.lastErrorStack,
    this.toastMessage,
    this.retryToken = 0,
    this.refreshing = false,
  });

  DetialState copyWith({
    ValueNotifier<int>? selectedGroup,
    List<History>? historyList,
    List<proto.Download>? downloadList,
    Object? tmdbDetail = undefined,
    String? castSource,
    Object? detailInfo = undefined,
    DetialStatus? status,
    Object? lastError = undefined,
    Object? lastErrorStack = undefined,
    Object? toastMessage = undefined,
    int? retryToken,
    bool? refreshing,
  }) {
    return DetialState(
      selectedGroup: selectedGroup ?? this.selectedGroup,
      historyList: historyList ?? this.historyList,
      downloadList: downloadList ?? this.downloadList,
      tmdbDetail: tmdbDetail == undefined
          ? this.tmdbDetail
          : tmdbDetail as TMDBDetail?,
      castSource: castSource ?? this.castSource,
      detailInfo: detailInfo == undefined
          ? this.detailInfo
          : detailInfo as proto.Detail?,
      status: status ?? this.status,
      lastError: lastError == undefined ? this.lastError : lastError as String?,
      lastErrorStack: lastErrorStack == undefined
          ? this.lastErrorStack
          : lastErrorStack as StackTrace?,
      toastMessage: toastMessage == undefined
          ? this.toastMessage
          : toastMessage as String?,
      retryToken: retryToken ?? this.retryToken,
      refreshing: refreshing ?? this.refreshing,
    );
  }
}

@riverpod
class Detial extends _$Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return _init(meta.packageName, detailUrl);
  }

  DetialState _init(String packageName, String detailUrl) {
    final historyList = ref
        .read(historyPageProvider)
        .history
        .where((e) => e.package == packageName && e.detailUrl == detailUrl)
        .toList();
    // An undo or a removal made elsewhere shows here too.
    ref.listen(historyPageProvider, (before, now) {
      if (now.loading || identical(before?.history, now.history)) return;
      state = state.copyWith(
        historyList: [
          for (final h in now.history)
            if (h.package == packageName && h.detailUrl == detailUrl) h,
        ],
      );
    });
    initDetail(packageName, detailUrl);
    fetchDetailInfo(packageName, detailUrl);
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      historyList: historyList,
      status: DetialStatus.loading,
      retryToken: 0,
    );
  }

  void putHistory(History h) {
    if (!ref.mounted) return;
    state = state.copyWith(
      historyList: [
        h,
        ...state.historyList.where(
          (entry) => entry.package != h.package || entry.url != h.url,
        ),
      ],
    );
  }

  /// Marks the episode [row] describes as finished, or forgets it. Returns
  /// the undo, which also works once the page is gone; [onFailed] runs when
  /// the mark could not be saved and was taken back.
  void Function() setWatched(
    History row, {
    required History? previous,
    required bool watched,
    required void Function() onFailed,
  }) {
    final total = row.totalProgress > 0 ? row.totalProgress : 1;
    final next = watched
        ? (History.fromJson(row.toJson())
            ..progress = total
            ..totalProgress = total
            ..date = DateTime.now())
        : null;
    final undo = ref
        .read(historyPageProvider.notifier)
        .markDeferred(
          row,
          previous: previous,
          next: next,
          onBack: (back) => _putOrDrop(row, back),
          onFailed: onFailed,
        );
    _putOrDrop(row, next);
    return undo;
  }

  void _putOrDrop(History row, History? next) {
    if (!ref.mounted) return;
    if (next != null) return putHistory(next);
    state = state.copyWith(
      historyList: [
        for (final h in state.historyList)
          if (h.package != row.package || h.url != row.url) h,
      ],
    );
  }

  /// Saves where the title stands at a tracking service with the detail, and
  /// shows it. Also works once the page is gone.
  Future<void> keepTracker(proto.Tracker tracker) async {
    if (ref.mounted) {
      final saved = state.detailInfo?.trackers.of(tracker.provider);
      if (sameRecord(saved, tracker)) return;
      _putTracker(tracker.provider, tracker);
    }
    try {
      await MiruGrpcClient.dbClient.upsertTracker(
        proto.UpsertTrackerRequest()
          ..package = meta.packageName
          ..detailUrl = detailUrl
          ..tracker = tracker,
      );
    } catch (e) {
      logger.warning('Tracker not saved with the detail: $e');
    }
  }

  /// Forgets a service the title is no longer on.
  Future<void> dropTracker(proto.TrackerProvider provider) async {
    if (state.detailInfo?.trackers.of(provider) == null) return;
    _putTracker(provider, null);
    try {
      await MiruGrpcClient.dbClient.deleteTracker(
        proto.DeleteTrackerRequest()
          ..package = meta.packageName
          ..detailUrl = detailUrl
          ..provider = provider,
      );
    } catch (e) {
      logger.warning('Tracker not removed from the detail: $e');
    }
  }

  void _putTracker(proto.TrackerProvider provider, proto.Tracker? tracker) {
    final info = state.detailInfo;
    if (info == null) return;
    state = state.copyWith(
      detailInfo: info.deepCopy()
        ..trackers.removeWhere((t) => t.provider == provider)
        ..trackers.addAll([?tracker]),
    );
  }

  void setSelectedGroup(int v) {
    state.selectedGroup.value = v;
    state = state.copyWith();
  }

  Future<void> initDetail(String pkg, String url) async {
    final downloads = await ref
        .read(downloadProvider.notifier)
        .getDownloadsByPackageAndDetailUrl(pkg, url);

    if (!ref.mounted) return;
    state = state.copyWith(downloadList: downloads);
  }

  void setCastSource(String source) {
    state = state.copyWith(castSource: source);
  }

  Future<void> fetchDetailInfo(String pkg, String url) async {
    try {
      final resp = await MiruGrpcClient.dbClient.getDetail(
        proto.GetDetailRequest()
          ..package = pkg
          ..detailUrl = url,
      );
      if (resp.hasDetail() && resp.detail.package.isNotEmpty) {
        if (!ref.mounted) return;
        state = state.copyWith(
          detailInfo: resp.detail,
          status: DetialStatus.ready,
          lastError: null,
        );
        return;
      }
      // DB doesn't have detail — try extension (first load from web)
      try {
        final extDetail = await MiruCoreEndpoint.detail(pkg, url);
        final saved = await MiruCoreEndpoint.upsertDbDetail(extDetail);
        if (!ref.mounted) return;
        state = state.copyWith(
          detailInfo: _protoDetailFromSaved(saved),
          status: DetialStatus.ready,
          lastError: null,
        );
      } catch (e, st) {
        if (!ref.mounted) return;
        state = state.copyWith(
          status: DetialStatus.error,
          lastError: e.toString(),
          lastErrorStack: st,
        );
      }
    } catch (e, st) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: DetialStatus.error,
        lastError: e.toString(),
        lastErrorStack: st,
      );
    }
  }

  /// Re-runs the full detail load and bumps [DetialState.retryToken] so
  /// widgets watching it can rebuild independently of the gRPC status.
  /// Routes through [fetchDetailInfo] (DB first, extension on miss): a bare
  /// DB re-read could never recover the error tile when the DB row doesn't
  /// exist yet — e.g. the first load failed while the extension was down.
  Future<void> retry() async {
    state = state.copyWith(
      lastError: null,
      lastErrorStack: null,
      retryToken: state.retryToken + 1,
    );

    debugPrint(
      '[DetailProvider] retry() called for ${meta.packageName} $detailUrl',
    );
    await fetchDetailInfo(meta.packageName, detailUrl);
  }

  /// Explicit refresh (mobile pull-to-refresh, desktop header button):
  /// re-fetches the detail from the extension — not the DB copy — upserts
  /// the fresh data into the DB and swaps [DetialState.detailInfo]. Tracking
  /// links ([proto.Detail.trackIds]/[proto.Detail.trackers]) are user-side
  /// state the extension payload can't know, so they carry over. On failure
  /// the cached detail stays on screen ([_handleRefreshFailure]).
  ///
  /// Returns whether fresh data landed — the pull-to-refresh hands it to
  /// EasyRefresh as the header's success/fail state.
  Future<bool> refreshFromExtension() async {
    if (state.refreshing) return false;
    state = state.copyWith(
      lastError: null,
      retryToken: state.retryToken + 1,
      refreshing: true,
    );

    debugPrint(
      '[DetailProvider] refreshFromExtension called for '
      '${meta.packageName} $detailUrl',
    );
    try {
      final extDetail = await MiruCoreEndpoint.detail(
        meta.packageName,
        detailUrl,
      );
      final saved = await MiruCoreEndpoint.upsertDbDetail(extDetail);
      if (!ref.mounted) return false;
      state = state.copyWith(
        detailInfo: _protoDetailFromSaved(saved, previous: state.detailInfo),
        status: DetialStatus.ready,
        lastError: null,
        toastMessage: null,
        refreshing: false,
      );
      return true;
    } catch (e, st) {
      debugPrint('[DetailProvider] refreshFromExtension error: $e\n$st');
      _handleRefreshFailure(e.toString(), st);
      return false;
    }
  }

  void _handleRefreshFailure(String errorMsg, StackTrace stack) {
    if (!ref.mounted) return;
    final hasCachedData = state.detailInfo != null;
    if (hasCachedData) {
      // Keep cached data on screen and say why the refresh did nothing.
      showSimpleToast('common.refresh_failed_using_cache'.i18n);
      state = state.copyWith(
        toastMessage: 'common.refresh_failed_using_cache'.i18n,
        refreshing: false,
        lastError: errorMsg,
        lastErrorStack: stack,
      );
    } else {
      state = state.copyWith(
        status: DetialStatus.error,
        lastError: errorMsg,
        lastErrorStack: stack,
        toastMessage: errorMsg,
        refreshing: false,
      );
    }
  }

  Future<void> fetchTMDBDetail(String title, String mediaType) async {
    String? tmdbIdStr = state.detailInfo?.trackIds['TMDB'];

    if (tmdbIdStr != null) {
      final detail = await ref
          .read(tMDBProvider.notifier)
          .getDetail(int.parse(tmdbIdStr), mediaType);
      if (!ref.mounted) return;
      state = state.copyWith(tmdbDetail: detail);
      return;
    }

    final searchResult = await ref
        .read(tMDBProvider.notifier)
        .searchAndGetDetail(title, mediaType);

    if (!ref.mounted) return;
    if (searchResult != null) {
      final tmdbId = searchResult.id;
      final detailInfo =
          state.detailInfo ??
          (proto.Detail()
            ..package = meta.packageName
            ..detailUrl = detailUrl
            ..title = title);

      detailInfo.trackIds['TMDB'] = tmdbId.toString();

      try {
        await MiruGrpcClient.dbClient.upsertDetail(
          proto.UpsertDetailRequest()
            ..package = detailInfo.package
            ..detailUrl = detailInfo.detailUrl
            ..title = detailInfo.title
            ..trackIds.addAll(detailInfo.trackIds),
        );
        state = state.copyWith(detailInfo: detailInfo);
      } catch (e) {
        // Ignore upsert error
      }

      // 4. apiSearch already fetched the full detail — cache it and show
      // it directly instead of refetching the same id through getDetail.
      await ref
          .read(tMDBProvider.notifier)
          .cacheDetail(searchResult, mediaType);
      if (!ref.mounted) return;
      state = state.copyWith(tmdbDetail: searchResult);
    }
  }
}

/// Converts a saved [Detail] (the DB round-trip of an extension fetch) into
/// the [proto.Detail] carried in [DetialState.detailInfo]. [previous] carries
/// over fields the extension payload can't know — the user's tracking links.
proto.Detail _protoDetailFromSaved(Detail saved, {proto.Detail? previous}) {
  final protoDetail = proto.Detail()
    ..title = saved.title
    ..cover = saved.cover ?? ''
    ..desc = saved.desc ?? ''
    ..detailUrl = saved.detailUrl
    ..package = saved.package
    ..episodes = saved.episodes != null
        ? jsonEncode(saved.episodes!.map((e) => e.toProto3Json()).toList())
        : ''
    ..headers = saved.headers != null ? jsonEncode(saved.headers) : ''
    // The extension's detail tags (e.g. an AniList extension's AniList
    // tags) ride the same state — the hero chips read them from here.
    ..tags.addAll(saved.tags ?? const <String>[])
    ..downloaded.addAll(saved.downloaded);
  if (saved.id != null) protoDetail.id = saved.id!;
  if (previous != null) {
    protoDetail.trackIds.addAll(previous.trackIds);
    protoDetail.trackers.addAll(previous.trackers);
  }
  return protoDetail;
}
