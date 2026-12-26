import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_hls_parser/flutter_hls_parser.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/core/log.dart';

/// A resolved playback source: the variant URL the player loads and the
/// variant map for the manual quality menu (empty = nothing to choose).
typedef PlaybackSource = ({Map<String, String> qualityMap, String playbackUrl});

/// The player waits for the manifest: a slow server costs this much.
const _manifestTimeout = Duration(seconds: 8);

/// Fetches and parses [url]'s HLS manifest ONCE, then decides what the
/// player loads. A multi-variant master playlist collapses to its FIRST
/// media playlist: handing mdk/ffmpeg a master makes them probe EVERY
/// variant on open (all playlists + segments of each bitrate — ~5x the
/// bandwidth and seconds of start delay), while this app switches quality
/// by URL itself. Media playlists, non-HLS urls, masters whose audio is a
/// playlist of its own (one variant would be silent) and any failure come
/// back unchanged.
Future<PlaybackSource> resolvePlayback(
  String url,
  Map<String, dynamic> headers,
) async {
  final fallback = (qualityMap: const <String, String>{}, playbackUrl: url);
  final cancel = CancelToken();
  try {
    final playlist = await _manifest(
      url,
      headers,
      cancel,
    ).timeout(_manifestTimeout);
    if (playlist is! HlsMasterPlaylist ||
        playlist.variants.isEmpty ||
        playlist.audios.any((it) => it.url != null)) {
      return fallback;
    }
    return (
      qualityMap: _qualities(playlist.variants),
      playbackUrl: playlist.variants.first.url.toString(),
    );
  } catch (e) {
    logger.warning('manifest not read, playing as-is', e);
    return fallback;
  } finally {
    // a plain video is still downloading
    cancel.cancel();
  }
}

/// Null when [url] is no playlist.
Future<HlsPlaylist?> _manifest(
  String url,
  Map<String, dynamic> headers,
  CancelToken cancel,
) async {
  // straight from the server, like the player: relative variants resolve
  // against the final address
  final response = await MiruRequest.rawStream(
    url,
    headers: headers,
    cancelToken: cancel,
  );
  final type = response.headers.value('content-type')?.toLowerCase() ?? '';
  if (!type.contains('mpegurl') &&
      !type.contains('m3u8') &&
      !type.contains('mp2t')) {
    return null;
  }
  final text = await utf8.decodeStream(response.data!.stream);
  return HlsPlaylistParser.create().parseString(response.realUri, text);
}

/// "1280x720"; the bitrate where the size is missing or not unique.
Map<String, String> _qualities(List<Variant> variants) {
  final qualities = <String, String>{};
  // best first; manifests list them in any order
  final sorted = [...variants]
    ..sort((a, b) {
      final size = (b.format.height ?? 0).compareTo(a.format.height ?? 0);
      return size != 0
          ? size
          : (b.format.bitrate ?? 0).compareTo(a.format.bitrate ?? 0);
    });
  for (final variant in sorted) {
    final format = variant.format;
    final size = format.width == null || format.height == null
        ? null
        : '${format.width}x${format.height}';
    final rate = format.bitrate == null
        ? null
        : '${(format.bitrate! / 1000).round()} kbps';
    final label = size != null && !qualities.containsKey(size)
        ? size
        : [?size, ?rate].join(' · ');
    if (label.isNotEmpty) {
      qualities.putIfAbsent(label, () => variant.url.toString());
    }
  }
  return qualities;
}
