import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/model/extension_meta_data.dart';

import 'download_sheet_provider.dart';

/// The shaped result of `watch()`: the mirror list, the already-resolved
/// stream, or the page list — exactly one of the three, per the V2/V1 shape
/// switch the caller used to inline.
class WatchResolution {
  const WatchResolution({
    required this.sources,
    required this.stream,
    required this.pages,
    required this.groups,
    required this.watchList,
    this.headers = const {},
  });

  final List<DownloadSource> sources;
  final pb_extension.ExtensionBangumiWatch? stream;
  final List<String> pages;

  /// Number of distinct source groups; 0 when the result was not a group list.
  final int groups;

  /// The raw group list when `watch()` returned one, so a direct page download
  /// can pick its default mirror from the same response it resolved.
  final pb_extension.ExtensionWatch? watchList;

  /// Page-fetch headers of a DIRECT page result (a V1 manga watch). Video
  /// streams carry their own headers on the stream message. Empty otherwise.
  final Map<String, String> headers;

  bool get isMirrorList => watchList != null;
}

/// The shaped result of `mirror()`: the resolved stream, the page list, or
/// neither (which the caller turns into the sheet's "no playable url" error).
class MirrorResolution {
  const MirrorResolution({
    required this.stream,
    required this.pages,
    this.pageHeaders = const {},
  });

  final pb_extension.ExtensionBangumiWatch? stream;
  final List<String> pages;

  /// Page-fetch headers when [pages] came from a manga watch; empty otherwise.
  final Map<String, String> pageHeaders;
}

/// What one probe run learned about a resolved stream.
class LadderProbe {
  const LadderProbe({
    required this.ladder,
    required this.estimated,
    required this.estimatedBytes,
  });

  /// Possibly empty — an empty ladder means "no qualities reported".
  final List<ResolutionOption> ladder;

  /// True when the sizes came from a declared bitrate rather than a measured
  /// Content-Length, so the UI must present them as approximations.
  final bool estimated;

  /// Size measured for the resolved stream when it reported no ladder.
  final int estimatedBytes;
}

/// Stateless resolve pipeline for the download sheet: the `watch()`/`mirror()`
/// shape switches, the ladder probe and its labels, and the default-mirror
/// rule. No Riverpod state — the controller owns state transitions and the
/// ladder cache, and delegates the fetch-and-shape work here.
abstract final class DownloadResolver {
  /// `watch()` → either the mirror list (Golang V2) or the resolved per-type
  /// watch a V1 JS extension returns, which is already the stream.
  static Future<WatchResolution> watch(
    String watchUrl,
    String package,
    ExtensionMeta meta,
  ) async {
    final result = await MiruCoreEndpoint.watch(watchUrl, package, meta);
    final sources = <DownloadSource>[];
    pb_extension.ExtensionBangumiWatch? stream;
    var pages = <String>[];
    // Golang V2 returns the source list; a V1 JS extension returns the
    // resolved per-type watch directly, which is already the stream.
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
    return WatchResolution(
      sources: sources,
      stream: stream,
      pages: pages,
      groups: result is pb_extension.ExtensionWatch ? result.groups.length : 0,
      watchList: result is pb_extension.ExtensionWatch ? result : null,
      headers: switch (result) {
        pb_extension.ExtensionMangaWatch() => result.headers,
        pb_extension.ExtensionAllWatch() when result.hasManga() =>
          result.manga.headers,
        _ => const {},
      },
    );
  }

  /// `mirror(url)` → the resolved stream for that mirror, or its page list.
  static Future<MirrorResolution> mirror(
    String package,
    String mirrorUrl,
  ) async {
    final resolved = await MiruCoreEndpoint.mirror(package, mirrorUrl);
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
    final pageHeaders = switch (resolved) {
      pb_extension.ExtensionMangaWatch() => resolved.headers,
      pb_extension.ExtensionAllWatch() when resolved.hasManga() =>
        resolved.manga.headers,
      _ => const <String, String>{},
    };
    return MirrorResolution(
      stream: stream,
      pages: pages,
      pageHeaders: pageHeaders,
    );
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
  static Future<LadderProbe> probe({
    required String url,
    required String mediaType,
    required Map<String, String> headers,
  }) async {
    final probe = await MiruCoreEndpoint.probeMedia(
      url: url,
      mediaType: mediaType,
      headers: headers,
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
    return LadderProbe(
      ladder: ladder,
      estimated: probe.estimated,
      estimatedBytes: probe.estimatedBytes.toInt(),
    );
  }

  /// The default mirror of a V2 watch list: the declared default group and
  /// index, falling back to the first group / first mirror. Mirrors the
  /// video sheet's default-selection logic (download_sheet.dart flow).
  static pb_extension.ExtensionMirror? defaultMirror(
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
}
