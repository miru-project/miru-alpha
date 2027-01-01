import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/provider/network_provider.dart';
import 'package:miru_alpha/utils/http/request.dart';

const _master = '''
#EXTM3U
#EXT-X-STREAM-INF:BANDWIDTH=200000,RESOLUTION=320x180
low.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=3000000,RESOLUTION=1920x1080
high.m3u8
''';

void main() {
  late HttpServer server;
  late String base;
  late void Function(HttpResponse response) answer;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://127.0.0.1:${server.port}';
    server.listen((request) => answer(request.response));
  });
  tearDown(() => server.close(force: true));

  void serve(String type, List<int> body) => answer = (response) {
    response.headers.set('content-type', type);
    response.add(body);
    response.close();
  };

  for (final type in [
    'application/vnd.apple.mpegurl',
    'text/plain',
    'application/octet-stream',
  ]) {
    test('a master sent as $type collapses to one variant', () async {
      serve(type, utf8.encode(_master));
      final source = await resolvePlayback('$base/master', const {});
      expect(source.playbackUrl, '$base/low.m3u8');
      expect(source.qualityMap, {
        '1920x1080': '$base/high.m3u8',
        '320x180': '$base/low.m3u8',
      });
    });
  }

  test('a byte order mark and blank lines are no obstacle', () async {
    serve('text/plain', [0xEF, 0xBB, 0xBF, ...utf8.encode('\n\n$_master')]);
    final source = await resolvePlayback('$base/master', const {});
    expect(source.playbackUrl, '$base/low.m3u8');
  });

  test('a media playlist plays as it is', () async {
    serve(
      'text/plain',
      utf8.encode(
        '#EXTM3U\n#EXT-X-TARGETDURATION:4\n#EXTINF:4,\na.ts\n#EXT-X-ENDLIST\n',
      ),
    );
    final source = await resolvePlayback('$base/media', const {});
    expect(source.playbackUrl, '$base/media');
    expect(source.qualityMap, isEmpty);
  });

  test('a video is not read to its end', () async {
    Timer? feed;
    answer = (response) {
      response.headers.set('content-type', 'application/octet-stream');
      response.bufferOutput = false;
      response.done.ignore();
      feed = Timer.periodic(
        const Duration(milliseconds: 10),
        (_) => response.add(List.filled(4096, 0)),
      );
    };
    addTearDown(() => feed?.cancel());
    final source = await resolvePlayback(
      '$base/video',
      const {},
    ).timeout(const Duration(seconds: 3));
    expect(source.playbackUrl, '$base/video');
    expect(source.qualityMap, isEmpty);
  });

  // last: the core's address is set once for the whole file
  test('the engine only gets the core, and one variant', () async {
    MiruRequest.ensureInitalized(host: base);
    const outside = 'https://a.example/dir/v.m3u8?t=1';
    final url = MiruRequest.streamUrl(outside, const {'Referer': 'r'});
    expect(url, startsWith('$base/proxy/v.m3u8?__u='));
    expect('${MiruRequest.targetOf(Uri.parse(url))}', outside);
    expect(MiruRequest.streamUrl(url, const {}), url);
    for (final own in ['$base/torrent/data/x/v.mp4', '/home/v.mp4']) {
      expect(MiruRequest.streamUrl(own, const {}), own);
    }

    // sound in a playlist of its own
    final high = MiruRequest.streamUrl('https://a.example/high.m3u8', const {});
    serve(
      'text/plain',
      utf8.encode(
        '#EXTM3U\n'
        '#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",NAME="en",URI="$base/a.m3u8"\n'
        '#EXT-X-STREAM-INF:BANDWIDTH=9,RESOLUTION=1920x1080,AUDIO="a"\n'
        '$high\n',
      ),
    );
    final split = await resolvePlayback(outside, const {});
    final name = Uri.parse(high).queryParameters['__u'];
    expect(split.playbackUrl, endsWith('&__v=$name'));
    expect(split.qualityMap, {'1920x1080': split.playbackUrl});

    // the list did not come
    answer = (response) {
      response.statusCode = 503;
      response.close();
    };
    final failed = await resolvePlayback(outside, const {});
    expect(failed.playbackUrl, endsWith('&__v='));
  });
}
