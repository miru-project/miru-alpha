import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:path/path.dart' as p;

import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_sheet_provider.g.dart';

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

  @override
  DownloadSheetState build(DownloadTarget target) {
    // Nothing is fetched at build: the sheet opens from a rendered page, and an
    // await here would make every rebuild re-run the request.
    return DownloadSheetState(target: target);
  }

  /// `watch()` → the mirror list. Called once from the sheet's first frame.
  Future<void> start() async {
    if (state.sources.isNotEmpty || state.stream != null) return;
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
      switch (result) {
        case pb_extension.ExtensionWatch():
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
        case pb_extension.ExtensionBangumiWatch():
          stream = result;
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
        choice: null,
        loading: true,
      );
      if (stream != null) {
        await _probe(stream);
      } else if (sources.length == 1) {
        // One source still has to be resolved — that is what turns a watch
        // entry into a playable url — so the sheet resolves it rather than
        // showing a one-row list.
        await resolve(sources.first.mirrorUrl);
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
      if (stream == null || stream.url.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: StateError('mirror() returned no playable url'),
        );
        return;
      }
      state = state.copyWith(stream: stream);
      await _probe(stream);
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

  /// The one write the backend needs: queue the download of the chosen url.
  Future<int> download() async {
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
    final response = await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest(
        url: url,
        downloadPath: p.join(dir, state.target.title),
        mediaType: _mediaType(state.stream?.type ?? ''),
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
