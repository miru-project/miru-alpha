import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:path/path.dart' as p;

import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_sheet_provider.g.dart';

/// Quality preferences, best first; empty = top rung.
const downloadQualityOptions = ['1080p', '720p', '480p', '360p'];

/// What the download sheet can and cannot get from miru-core.
///
/// Read this before adding a column to the sheet. Everything marked backend is
/// re-derivable after a restart; everything marked client exists only because
/// the backend either cannot know it (a preference) or has no reason to (which
/// of several mirrors a person wants).
abstract final class DownloadSheetCapability {
  /// **Backend.** `ExtensionService.Watch` → the mirror groups for one episode.
  static const watchMirrors = true;

  /// **Backend.** `ExtensionService.Mirror` → the resolved stream for ONE
  /// chosen mirror, carrying subtitles, playback headers and a torrent handle.
  static const resolveMirror = true;

  /// **Backend, but only as a side effect.** `DownloadService.Download` returns
  /// `variant_summary` when the URL is an HLS **master** playlist; a media
  /// playlist returns none. It is the only way to learn the ladder, and it
  /// enqueues a task to do it — hence the probe-then-cancel below.
  static const resolutionLadder = true;

  /// **Backend.** `DownloadService.CancelDownload` drops the probe task.
  static const cancelProbe = true;

  /// **Client.** Which mirror the user picks. The backend receives one URL and
  /// never learns the others exist.
  static const chooseMirror = false;

  /// **Client.** The remembered quality — persisted in `SettingKey`, applied as
  /// "nearest available" because the next episode may offer a different ladder.
  static const rememberQuality = false;
}

/// The episode the sheet is picking a download for.
class DownloadTarget {
  const DownloadTarget({
    required this.meta,
    required this.title,
    required this.detailUrl,
    required this.watchUrl,
    required this.rowKey,
  });

  final ExtensionMeta meta;

  /// What the download is filed under ("Show – Episode 02").
  final String title;
  final String detailUrl;

  /// The episode URL `watch()` is called with. miru-core's bench resolves
  /// `Mirror` with THIS url rather than with the mirror url the list returned,
  /// so it is kept separate from the per-source url.
  final String watchUrl;

  /// The key the episode ROW keys its download state by. miru-core stores it on
  /// the task, and the row matches `active.firstWhereOrNull((e) => e.key == k)`
  /// — without it a queued download has no way back to the row that started it.
  final String rowKey;

  proto.DownloadCategory get category => meta.type.category;
  String get package => meta.packageName;

  /// A manga/novel chapter has no mirror or quality to pick — tapping download
  /// queues it directly, skipping the sheet entirely.
  bool get isPageDownload =>
      category == proto.DownloadCategory.manga ||
      category == proto.DownloadCategory.novel;

  /// Value equality: the sheet's provider is a family keyed by this object, so
  /// re-opening the sheet for the same episode must resolve the SAME element
  /// (with the mirror and ladder it already fetched) instead of a new one — and
  /// without it an override in a test can never match the element that mounts.
  @override
  bool operator ==(Object other) =>
      other is DownloadTarget &&
      other.package == package &&
      other.detailUrl == detailUrl &&
      other.watchUrl == watchUrl &&
      other.rowKey == rowKey;

  @override
  int get hashCode => Object.hash(package, detailUrl, watchUrl, rowKey);
}

/// One selectable source.
///
/// A group title is the source and a mirror inside it is the flavour of that
/// source (subtitled vs dubbed file), so both are kept for the subtitle line.
class DownloadSource {
  const DownloadSource({
    required this.mirrorUrl,
    required this.name,
    required this.groupTitle,
  });

  final String mirrorUrl;
  final String name;
  final String groupTitle;
}

/// One rung of the ladder, as the backend reported it.
class ResolutionOption {
  const ResolutionOption({
    required this.label,
    required this.url,
    this.codec = '',
    this.bytes = 0,
    this.bandwidth = 0,
  });

  final String label;
  final String url;
  final String codec;

  /// Estimated size in bytes from the backend probe; 0 when it could not say
  /// (no declared bitrate and no Content-Length). Never presented as exact.
  final int bytes;

  /// Declared bitrate (bits/s) when the playlist carried one.
  final int bandwidth;

  /// Height in pixels, used to rank "nearest to the remembered quality".
  int get height => int.tryParse(label.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
}

/// Which page the sheet shows.
enum DownloadSheetStep {
  /// Choose a mirror; skipped when `watch()` returned exactly one.
  mirror,

  /// Choose a resolution; skipped when the ladder has one rung or none.
  resolution,
}

/// Everything the sheet renders, derived in one place so the widget holds no
/// copy of the request state.
class DownloadSheetState {
  const DownloadSheetState({
    required this.target,
    this.sources = const [],
    this.active,
    this.stream,
    this.pages = const [],
    this.ladder,
    this.choice,
    this.loading = false,
    this.error,
    this.groups = 0,
    this.probeEstimated = false,
    this.streamBytes = 0,
  });

  final DownloadTarget target;
  final List<DownloadSource> sources;

  /// The mirror being resolved; null means the mirror page is showing.
  final DownloadSource? active;

  /// What `mirror()` returned: stream type, url and playback headers.
  final pb_extension.ExtensionBangumiWatch? stream;

  /// The manga/novel chapter's page URLs (a chapter = one download).
  final List<String> pages;

  /// `variant_summary` from the probe. Null means "no ladder" — either a plain
  /// media playlist or a probe that did not run.
  final List<ResolutionOption>? ladder;

  /// The chosen rung. Null means "download the mirror's own url".
  final ResolutionOption? choice;

  final bool loading;
  final Object? error;

  /// Number of distinct source groups `watch()` returned. The group title is a
  /// discriminator only when there are several; with one it is the same word on
  /// every row and is dropped.
  final int groups;

  /// True when the sizes came from a declared bitrate rather than a measured
  /// Content-Length, so the UI must present them as approximations.
  final bool probeEstimated;

  /// Size the probe measured for the resolved stream when it reported no
  /// ladder (a single file). 0 when unknown.
  final int streamBytes;

  /// Total size the backend probed for the RESOLVED stream. For a ladder this
  /// is the chosen rung's figure; for a single file it is the Content-Length.
  /// 0 when unknown.
  int get estimatedBytes => choice?.bytes ?? streamBytes;

  /// A mirror list of one is not a decision.
  bool get choosesMirror => sources.length > 1;

  /// A ladder that cannot be narrowed is not a decision either.
  bool get choosesResolution => (ladder?.length ?? 0) > 1;

  DownloadSheetStep get step => choosesMirror && active == null
      ? DownloadSheetStep.mirror
      : DownloadSheetStep.resolution;

  /// The url a confirm hands to `DownloadService.Download`.
  String? get downloadUrl => choice?.url ?? stream?.url;

  DownloadSheetState copyWith({
    DownloadSource? active,
    pb_extension.ExtensionBangumiWatch? stream,
    List<String>? pages,
    List<ResolutionOption>? ladder,
    ResolutionOption? choice,
    bool? loading,
    Object? error,
    bool resetResolution = false,
    bool resetError = false,
    bool? probeEstimated,
    int? streamBytes,
  }) => DownloadSheetState(
    target: target,
    groups: groups,
    probeEstimated: probeEstimated ?? this.probeEstimated,
    streamBytes: streamBytes ?? this.streamBytes,
    sources: sources,
    active: active ?? this.active,
    stream: resetResolution ? null : (stream ?? this.stream),
    pages: pages ?? this.pages,
    ladder: resetResolution ? null : (ladder ?? this.ladder),
    choice: resetResolution ? null : (choice ?? this.choice),
    loading: loading ?? this.loading,
    error: resetError ? null : (error ?? this.error),
  );
}

/// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
/// the ladder, and remember the quality the user keeps.
///
/// The phases stay explicit rather than one `AsyncValue` over the whole flow,
/// because each can fail alone: a failed probe must leave the resolved stream
/// downloadable at its own url, and a failed mirror resolve must leave the list
/// on screen so another mirror can be tried.
@riverpod
class DownloadSheetController extends _$DownloadSheetController {
  /// A probe queues a real task, so responses are cached per resolved url: a
  /// user who toggles back and forth must not spawn one download per tap.
  final Map<String, List<ResolutionOption>?> _ladderCache = {};

  /// Mirror the extension declares as default (what the player opens).
  String? _defaultMirrorUrl;

  @override
  DownloadSheetState build(DownloadTarget target) {
    // Nothing is fetched at build: the sheet opens from a rendered page, and an
    // await here would make every rebuild re-run the request.
    return DownloadSheetState(target: target);
  }

  /// `watch()` → the mirror list. Called once from the sheet's first frame.
  Future<void> start() async {
    if (state.sources.isNotEmpty ||
        state.stream != null ||
        state.pages.isNotEmpty) {
      return;
    }
    state = state.copyWith(loading: true, resetError: true);
    try {
      final meta = state.target.meta;
      final result = await MiruCoreEndpoint.watch(
        state.target.watchUrl,
        meta.packageName,
        meta,
      );
      // Golang V2 returns the source list; a V1 JS extension returns the
      // resolved per-type watch directly, which is already the stream.
      final sources = <DownloadSource>[];
      pb_extension.ExtensionBangumiWatch? stream;
      var pages = <String>[];
      switch (result) {
        case pb_extension.ExtensionWatch():
          _defaultMirrorUrl = _defaultMirror(result)?.url;
          for (final group in result.groups) {
            for (final mirror in group.mirrors) {
              sources.add(
                DownloadSource(
                  mirrorUrl: mirror.url,
                  name: mirror.name.isEmpty ? group.title : mirror.name,
                  groupTitle: group.title,
                ),
              );
            }
          }
        case pb_extension.ExtensionAllWatch():
          stream = result.hasBangumi() ? result.bangumi : null;
          pages = result.hasManga() ? result.manga.urls : const [];
          if (pages.isEmpty && result.hasFikushon()) {
            pages = [for (final c in result.fikushon.content) c];
          }
        case pb_extension.ExtensionBangumiWatch():
          stream = result;
        case pb_extension.ExtensionMangaWatch():
          pages = result.urls;
        case pb_extension.ExtensionFikushonWatch():
          pages = [for (final c in result.content) c];
        default:
          break;
      }
      // `loading` is still true here: the ladder probe below has not run yet.
      // Rebuilding the state WITHOUT carrying the flag would drop it to false
      // and re-enable the CTA mid-flight, so a press would queue the master
      // playlist instead of the chosen quality.
      state = DownloadSheetState(
        target: state.target,
        groups: result is pb_extension.ExtensionWatch
            ? result.groups.length
            : 0,
        sources: sources,
        stream: stream,
        pages: pages,
        choice: null,
        loading: true,
      );
      if (stream != null) {
        await _probe(stream);
      } else if (pages.isNotEmpty) {
        // A page chapter IS the download — nothing to resolve or probe.
        state = state.copyWith(loading: false);
      } else if (sources.length == 1) {
        // One source still has to be resolved — that is what turns a watch
        // entry into a playable url — so the sheet resolves it rather than
        // showing a one-row list.
        await resolve(sources.first.mirrorUrl);
      } else if (sources.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: StateError('watch() returned no downloadables'),
        );
      }
    } catch (e, st) {
      logger.severe('watch failed for ${target.watchUrl}: $e\n$st');
      state = state.copyWith(loading: false, error: e);
    }
  }

  /// `mirror(url)` → the resolved stream, then the ladder probe for it.
  Future<void> resolve(String mirrorUrl) async {
    final source = state.sources
        .where((s) => s.mirrorUrl == mirrorUrl)
        .firstOrNull;
    if (source == null) return;
    state = state.copyWith(
      active: source,
      loading: true,
      resetResolution: true,
      resetError: true,
    );
    try {
      final resolved = await MiruCoreEndpoint.mirror(
        state.target.package,
        mirrorUrl,
      );
      final stream = switch (resolved) {
        pb_extension.ExtensionBangumiWatch() => resolved,
        pb_extension.ExtensionAllWatch() =>
          resolved.hasBangumi() ? resolved.bangumi : null,
        _ => null,
      };
      final pages = switch (resolved) {
        pb_extension.ExtensionAllWatch() =>
          resolved.hasManga()
              ? resolved.manga.urls
              : (resolved.hasFikushon()
                    ? [for (final c in resolved.fikushon.content) c]
                    : const <String>[]),
        pb_extension.ExtensionMangaWatch() => resolved.urls,
        pb_extension.ExtensionFikushonWatch() => [
          for (final c in resolved.content) c,
        ],
        _ => const <String>[],
      };
      // A page chapter has no stream to probe — the pages ARE the download.
      if (stream == null && pages.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: StateError('mirror() returned no playable url'),
        );
        return;
      }
      if (stream != null && stream.url.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: StateError('mirror() returned no playable url'),
        );
        return;
      }
      state = state.copyWith(stream: stream, pages: pages);
      if (stream != null) {
        await _probe(stream);
      } else {
        state = state.copyWith(loading: false);
      }
    } catch (e, st) {
      // Surfaced, not swallowed: an unresolvable mirror otherwise shows only a
      // generic sheet message and the real cause never reaches the log.
      logger.severe('mirror resolve failed for $mirrorUrl: $e\n$st');
      state = state.copyWith(loading: false, error: e);
    }
  }

  /// Asks miru-core what the resolved url is and how big it will be.
  ///
  /// This is the read-only `ProbeMedia` RPC, so it queues NOTHING: the earlier
  /// shape started a real download and cancelled it to read `variant_summary`,
  /// which put a task in the user's history every time the sheet opened.
  ///
  /// A failed probe is not a failed download: the stream stays usable and the
  /// sheet simply has no ladder, which is the pre-existing behaviour for a
  /// source that exposes no qualities.
  Future<void> _probe(pb_extension.ExtensionBangumiWatch stream) async {
    if (!DownloadSheetCapability.resolutionLadder) {
      state = state.copyWith(loading: false);
      return;
    }
    if (_ladderCache.containsKey(stream.url)) {
      _applyLadder(_ladderCache[stream.url]);
      return;
    }
    try {
      final probe = await MiruCoreEndpoint.probeMedia(
        url: stream.url,
        mediaType: stream.type,
        headers: stream.headers,
      );
      final ladder = [
        for (final v in probe.variants)
          if (v.url.isNotEmpty)
            ResolutionOption(
              label: v.resolution.isEmpty
                  ? _durationLabel(probe.durationSeconds)
                  : _shortQuality(v.resolution),
              url: v.url,
              codec: v.codec,
              bytes: v.estimatedBytes.toInt(),
              bandwidth: v.bandwidth.toInt(),
            ),
      ];
      _ladderCache[stream.url] = ladder.isEmpty ? null : ladder;
      state = state.copyWith(
        probeEstimated: probe.estimated,
        streamBytes: ladder.isEmpty ? probe.estimatedBytes.toInt() : 0,
      );
      _applyLadder(_ladderCache[stream.url]);
    } catch (e) {
      // Surfaced, not swallowed: a probe that fails silently looks exactly like
      // a source that offers one file, and the two need different fixes.
      logger.info('probe failed for ${stream.url}: $e');
      _ladderCache[stream.url] = null;
      _applyLadder(null);
    }
  }

  /// `1920x1080` → `1080p`, which is what every other quality picker in the app
  /// says. A label with no `WxH` shape is passed through untouched.
  static String _shortQuality(String resolution) {
    final height = resolution.split('x').lastOrNull;
    if (height == null) return resolution;
    final pixels = int.tryParse(height.trim());
    return pixels == null ? resolution : '${pixels}p';
  }

  /// A single media playlist has no resolution label; its duration is the one
  /// true fact the probe learned, so that becomes the row's label.
  static String _durationLabel(double seconds) {
    if (seconds <= 0) return 'auto';
    final minutes = (seconds / 60).round();
    return minutes > 0 ? '${minutes}m' : '${seconds.round()}s';
  }

  void _applyLadder(List<ResolutionOption>? ladder) {
    state = state.copyWith(
      loading: false,
      ladder: ladder,
      choice: ladder == null ? null : nearest(ladder, _rememberedQuality()),
    );
  }

  /// The user tapped a rung.
  void select(String label) {
    final found = state.ladder?.where((o) => o.label == label).firstOrNull;
    if (found == null) return;
    state = state.copyWith(choice: found);
  }

  String? _rememberedQuality() {
    final value = MiruSettings.getSetting<String>(SettingKey.downloadQuality);
    return value == null || value.isEmpty ? null : value;
  }

  /// Nearest rung at or below the remembered height, falling back to the top
  /// one — a 360p-only release must still download something.
  static ResolutionOption nearest(List<ResolutionOption> ladder, String? want) {
    final sorted = [...ladder]..sort((a, b) => b.height.compareTo(a.height));
    if (want == null) return sorted.first;
    final digits = want.replaceAll(RegExp(r'[^0-9]'), '');
    final target = int.tryParse(digits) ?? 0;
    if (target == 0) return sorted.first;
    for (final option in sorted) {
      if (option.height > 0 && option.height <= target) return option;
    }
    return sorted.last;
  }

  /// Persists the preference. Global, because the backend has no per-episode
  /// notion of a preferred quality.
  void rememberQuality(bool remember) {
    final label = state.choice?.label;
    MiruSettings.setSettingSync(
      SettingKey.downloadQuality,
      remember && label != null ? label : '',
    );
  }

  /// Batch entry: no sheet. Pages directly; video = default mirror + nearest
  /// rung to [quality]. No fallback to another mirror: it may be a dub.
  Future<int> downloadUnattended({String quality = ''}) async {
    if (target.isPageDownload) return downloadPagesDirectly();
    await start();
    final mirror = _defaultMirrorUrl;
    if (state.error == null && state.active == null && mirror != null) {
      await resolve(mirror);
    }
    if (state.error case final error?) throw error;
    if (state.ladder case final ladder?) {
      state = state.copyWith(choice: nearest(ladder, quality));
    }
    return download();
  }

  /// Queues a manga/novel chapter DIRECTLY: there is no mirror or quality to
  /// pick, so the tap resolves the page list and queues — the sheet never
  /// opens.
  ///
  /// The V2 contract (see the JS runtime's watch()/mirror() docs): watch()
  /// returns the MIRROR LIST and mirror() returns the final per-type watch.
  /// Some extensions skip the list and return the per-type pages straight
  /// from watch(), so both shapes are accepted: a mirror list resolves the
  /// default mirror first (the same default-group/default-index rule the
  /// video sheet applies), a per-type watch is used as-is.
  Future<int> downloadPagesDirectly() async {
    if (!target.isPageDownload) {
      throw StateError('downloadPagesDirectly is page-download only');
    }
    final result = await MiruCoreEndpoint.watch(
      target.watchUrl,
      target.package,
      target.meta,
    );
    // A mirror list from watch() — resolve the default mirror to the final
    // per-type watch, exactly the step the video sheet performs on its
    // resolution page.
    if (result is pb_extension.ExtensionWatch) {
      final mirror = _defaultMirror(result);
      if (mirror == null) {
        throw StateError('watch() returned no mirrors to resolve');
      }
      return _downloadResolvedPages(
        await MiruCoreEndpoint.mirror(target.package, mirror.url),
      );
    }
    return _downloadResolvedPages(result);
  }

  /// The default mirror of a V2 watch list: the declared default group and
  /// index, falling back to the first group / first mirror. Mirrors the
  /// video sheet's default-selection logic (download_sheet.dart flow).
  pb_extension.ExtensionMirror? _defaultMirror(
    pb_extension.ExtensionWatch watch,
  ) {
    for (final group in watch.groups) {
      if (watch.hasDefaultGroup() && group.title == watch.defaultGroup) {
        if (group.mirrors.isEmpty) continue;
        final index = watch.hasDefaultIndex() ? watch.defaultIndex : 0;
        return (index >= 0 && index < group.mirrors.length)
            ? group.mirrors[index]
            : group.mirrors.first;
      }
    }
    for (final group in watch.groups) {
      if (group.mirrors.isNotEmpty) return group.mirrors.first;
    }
    return null;
  }

  /// Extracts the page list from a resolved per-type watch and queues it.
  Future<int> _downloadResolvedPages(dynamic resolved) async {
    // The network policy gates EVERY queue point, direct page downloads
    // included: the sheet path is a fresh task start, the same thing
    // requeueDownload refuses to do on a held policy.
    if (await downloadNetworkBlocked()) {
      showSimpleToast('download.held_by_policy'.i18n);
      return -1;
    }
    final pages = switch (resolved) {
      pb_extension.ExtensionMangaWatch() => resolved.urls,
      pb_extension.ExtensionFikushonWatch() => [
        for (final c in resolved.content) c,
      ],
      pb_extension.ExtensionAllWatch() =>
        resolved.hasManga()
            ? resolved.manga.urls
            : (resolved.hasFikushon()
                  ? [for (final c in resolved.fikushon.content) c]
                  : const <String>[]),
      _ => const <String>[],
    };
    if (pages.isEmpty) {
      throw StateError('mirror() returned no pages to download');
    }
    final headers = switch (resolved) {
      pb_extension.ExtensionMangaWatch() => resolved.headers,
      pb_extension.ExtensionAllWatch() when resolved.hasManga() =>
        resolved.manga.headers,
      _ => const <String, String>{},
    };
    final dir = await MiruDirectory.getTempDownloadDirectory();
    final response = await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest(
        // The WHOLE url list, pipe-separated — the backend fetches each page
        // and packages the set (CBZ for manga, TXT for novel) before marking
        // the task Completed.
        url: pages.join('|'),
        downloadPath: p.join(dir, target.title),
        mediaType: target.category == proto.DownloadCategory.manga
            ? proto.DownloadMediaType.media_type_manga
            : proto.DownloadMediaType.media_type_novel,
        category: target.category,
        package: target.package,
        detailUrl: target.detailUrl,
        title: target.title,
        watchUrl: target.watchUrl,
        key: target.rowKey,
      )..headers.addAll(headers),
    );
    return response.taskId;
  }

  /// The one write the backend needs: queue the download of the chosen url.
  /// Returns -1 (nothing queued) when the network policy holds the start.
  Future<int> download() async {
    // The network policy gates EVERY queue point: this is a fresh task
    // start, the same thing requeueDownload refuses to do on a held policy.
    if (await downloadNetworkBlocked()) {
      showSimpleToast('download.held_by_policy'.i18n);
      return -1;
    }
    final url = state.downloadUrl;
    if (url == null) throw StateError('nothing resolved to download');
    // The CTA is disabled while loading, but a stale frame or a double tap can
    // still land here: queueing the MASTER playlist (choice == null, ladder in
    // flight) would start a download of the wrong url. Refuse instead.
    if (state.loading) {
      throw StateError('refusing to queue while the stream is still resolving');
    }
    // The backend writes the file under this path; an empty string made it fall
    // back to the process CWD, so the download started and landed somewhere the
    // app never looked. Same directory the old inline path used.
    final dir = await MiruDirectory.getTempDownloadDirectory();
    final isManga = state.target.category == proto.DownloadCategory.manga;
    final isNovel = state.target.category == proto.DownloadCategory.novel;
    final response = await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest(
        // A page chapter carries the WHOLE url list (pipe-separated — the
        // DownloadRequest has one url string); the backend writes the pages
        // and packages them (CBZ for manga, TXT for novel).
        url: isManga || isNovel ? state.pages.join('|') : url,
        downloadPath: p.join(dir, state.target.title),
        mediaType: isManga
            ? proto.DownloadMediaType.media_type_manga
            : isNovel
            ? proto.DownloadMediaType.media_type_novel
            : _mediaType(state.stream?.type ?? ''),
        category: state.target.category,
        package: state.target.package,
        detailUrl: state.target.detailUrl,
        title: state.target.title,
        watchUrl: state.target.watchUrl,
        // The row matches the running task by this key; omitting it is why a
        // started download showed no progress on its episode row.
        key: state.target.rowKey,
      )..headers.addAll(state.stream?.headers ?? const {}),
    );
    return response.taskId;
  }

  proto.DownloadMediaType _mediaType(String type) => switch (type) {
    'hls' => proto.DownloadMediaType.hls,
    'mp4' => proto.DownloadMediaType.mp4,
    'torrent' => proto.DownloadMediaType.torrent,
    'magnet' => proto.DownloadMediaType.magnet,
    _ => proto.DownloadMediaType.media_type_unspecified,
  };
}
