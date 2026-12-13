import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:path/path.dart' as p;

import 'download_resolver.dart';
import 'download_sheet_provider.dart';

/// Stateless queueing half of the download flow: the network-policy gate, the
/// temp directory join, and the `DownloadRequest` construction. No Riverpod
/// state — the controller decides WHAT url/pages to queue and delegates the
/// HOW here, so every queue point shares one gate and one request shape.
abstract final class DownloadEnqueuer {
  /// The one write the backend needs: queue the download of the chosen url.
  /// Returns -1 (nothing queued) when the network policy holds the start.
  ///
  /// A page chapter carries the WHOLE url list in [pages] (pipe-separated —
  /// the DownloadRequest has one url string); the backend writes the pages
  /// and packages them (CBZ for manga, TXT for novel).
  ///
  /// [streamType]/[streamHeaders] describe the resolved video stream; they are
  /// absent for page downloads, which carry their own headers. A null [url]
  /// and a [stillResolving] flag arrive as explicit values because the guards
  /// below must run in the same order relative to the policy gate as before:
  /// a held policy wins over both, a refused mid-resolve queue wins over the
  /// request build.
  static Future<int> enqueue({
    required DownloadTarget target,
    required String? url,
    List<String> pages = const [],
    String? streamType,
    Map<String, String> streamHeaders = const {},
    bool stillResolving = false,
  }) async {
    // The network policy gates EVERY queue point: this is a fresh task
    // start, the same thing requeueDownload refuses to do on a held policy.
    if (await downloadNetworkBlocked()) {
      showSimpleToast('download.held_by_policy'.i18n);
      return -1;
    }
    final resolvedUrl = url;
    if (resolvedUrl == null) {
      throw StateError('nothing resolved to download');
    }
    // The CTA is disabled while loading, but a stale frame or a double tap can
    // still land here: queueing the MASTER playlist (choice == null, ladder in
    // flight) would start a download of the wrong url. Refuse instead.
    if (stillResolving) {
      throw StateError('refusing to queue while the stream is still resolving');
    }
    // The backend writes the file under this path; an empty string made it fall
    // back to the process CWD, so the download started and landed somewhere the
    // app never looked. Same directory the old inline path used.
    final dir = await MiruDirectory.getTempDownloadDirectory();
    final isManga = target.category == proto.DownloadCategory.manga;
    final isNovel = target.category == proto.DownloadCategory.novel;
    final response = await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest(
        url: isManga || isNovel ? pages.join('|') : resolvedUrl,
        downloadPath: p.join(dir, target.title),
        mediaType: isManga
            ? proto.DownloadMediaType.media_type_manga
            : isNovel
            ? proto.DownloadMediaType.media_type_novel
            : _mediaType(streamType ?? ''),
        category: target.category,
        package: target.package,
        detailUrl: target.detailUrl,
        title: target.title,
        watchUrl: target.watchUrl,
        // The row matches the running task by this key; omitting it is why a
        // started download showed no progress on its episode row.
        key: target.rowKey,
      )..headers.addAll(streamHeaders),
    );
    // The backend's scheduler owns the per-detail-entry slot (one running
    // task per detail url) and the global cap; the submit returns QUEUED
    // when it may not run yet, so no frontend hold is needed here.
    return response.taskId;
  }

  /// Extracts the page list from a resolved per-type watch and queues it.
  ///
  /// The network policy gates EVERY queue point, direct page downloads
  /// included: the sheet path is a fresh task start, the same thing
  /// requeueDownload refuses to do on a held policy.
  static Future<int> enqueuePages({
    required DownloadTarget target,
    required dynamic resolved,
  }) async {
    if (await downloadNetworkBlocked()) {
      showSimpleToast('download.held_by_policy'.i18n);
      return -1;
    }
    // The caller hands over a SHAPED resolution (WatchResolution or
    // MirrorResolution), not a raw protobuf message: the shape switch on the
    // raw messages read every page list as empty once the resolver started
    // returning its own objects.
    final pages = switch (resolved) {
      WatchResolution() => resolved.pages,
      MirrorResolution() => resolved.pages,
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
      WatchResolution() => resolved.headers,
      MirrorResolution() => resolved.pageHeaders,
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
    // Same as the video path: the backend scheduler owns the per-detail
    // slot and the global cap; the submit parks QUEUED when it may not run.
    return response.taskId;
  }

  static proto.DownloadMediaType _mediaType(String type) => switch (type) {
    'hls' => proto.DownloadMediaType.hls,
    'mp4' => proto.DownloadMediaType.mp4,
    'torrent' => proto.DownloadMediaType.torrent,
    'magnet' => proto.DownloadMediaType.magnet,
    _ => proto.DownloadMediaType.media_type_unspecified,
  };
}
