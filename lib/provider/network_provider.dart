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
/// by URL itself. Where the audio is a playlist of its own, one variant
/// would be silent: the core then serves the master with only that variant
/// and its audio. Not read in time, it is opened the same way. Media
/// playlists and non-HLS urls come back unchanged.
Future<PlaybackSource> resolvePlayback(
  String url,
  Map<String, dynamic> headers,
) async {
  url = MiruRequest.streamUrl(url, headers);
  final cancel = CancelToken();
  try {
    final playlist = await _manifest(
      url,
      headers,
      cancel,
    ).timeout(_manifestTimeout);
    if (playlist is! HlsMasterPlaylist || playlist.variants.isEmpty) {
      return (qualityMap: const <String, String>{}, playbackUrl: url);
    }
    final split = playlist.audios.any((it) => it.url != null);
    String open(Uri variant) =>
        split ? MiruRequest.singleVariant(url, variant) : '$variant';
    return (
      qualityMap: _qualities(playlist.variants, open),
      playbackUrl: open(playlist.variants.first.url),
    );
  } catch (e) {
    logger.warning('manifest not read, playing its first variant', e);
    return (
      qualityMap: const <String, String>{},
      playbackUrl: MiruRequest.singleVariant(url),
    );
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
  // the same url as the player: the core's proxy, which already rewrote the
  // links; a direct one resolves against the final address
  final response = await MiruRequest.rawStream(
    url,
    headers: headers,
    cancelToken: cancel,
  );
  final bytes = <int>[];
  var known = false;
  await for (final chunk in response.data!.stream) {
    bytes.addAll(chunk);
    if (known || bytes.length < _sniffLength) continue;
    if (!_isPlaylist(bytes)) return null;
    known = true;
  }
  if (!_isPlaylist(bytes)) return null;
  final text = utf8.decode(bytes);
  return HlsPlaylistParser.create().parseString(response.realUri, text);
}

/// Room for a byte order mark and blank lines before the header.
const _sniffLength = 64;

/// By the body: servers also send playlists as text/plain or octet-stream.
bool _isPlaylist(List<int> bytes) => utf8
    .decode(bytes.take(_sniffLength).toList(), allowMalformed: true)
    .trimLeft()
    .startsWith('#EXTM3U');

/// "1280x720"; the bitrate where the size is missing or not unique.
Map<String, String> _qualities(
  List<Variant> variants,
  String Function(Uri variant) open,
) {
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
      qualities.putIfAbsent(label, () => open(variant.url));
    }
  }
  return qualities;
}
