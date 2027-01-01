// What a failed episode is blamed on, and that the server is asked.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';

void main() {
  test('the mirror, the core, the extension', () {
    WatchCause of(Object error) => WatchFailure.of(error).cause;
    expect(of(GrpcError.unavailable('refused')), WatchCause.core);
    expect(of(GrpcError.internal('anything')), WatchCause.extension);
    final mirror = WatchFailure.of(
      WatchMirrorException(
        pb.ExtensionWatch(
          groups: [
            pb.ExtensionMirrorGroup(
              title: 'A',
              mirrors: [
                pb.ExtensionMirror(url: 'a'),
                pb.ExtensionMirror(url: 'b'),
              ],
            ),
          ],
        ),
        GrpcError.internal('504'),
        mirrorUrl: 'a',
      ),
    );
    expect(mirror.cause, WatchCause.mirror);
    // not the one that just failed
    expect(mirror.mirrors.single.mirrors.single.url, 'b');
  });

  // as the core sends them
  test('a script error keeps its name, whatever words are in it', () {
    for (final (sent, message, trace) in [
      (
        'extension code 404: Js exception: ReferenceError: unpack is not '
            'defined\n\tat <eval>:1:7(3)\n\tat watch (example.a.js:15:17(6))\n'
            '\tat <eval>:1:10(3)',
        'ReferenceError: unpack is not defined',
        '  at watch (example.a.js:15:17(6))',
      ),
      (
        'extension code 404: Js exception: SyntaxError: SyntaxError: '
            'Unexpected end of input at <eval>:1:24\n'
            '\tat watch (example.a.js:15:17(6))',
        'SyntaxError: Unexpected end of input at <eval>:1:24',
        '  at watch (example.a.js:15:17(6))',
      ),
      (
        'extension code 404: Js exception: TypeError: timeout is not a '
            'function\n\tat watch (example.a.js:15:11(3))',
        'TypeError: timeout is not a function',
        '  at watch (example.a.js:15:11(3))',
      ),
      (
        'extension code 404: extension example.a not loaded: SyntaxError: '
            'Unexpected identifier at example.a.js:14:26',
        'SyntaxError: Unexpected identifier at example.a.js:14:26',
        '',
      ),
      ('extension code 404: no source', 'no source', ''),
    ]) {
      final failure = WatchFailure.of(
        GrpcError.internal('watch example.a: $sent'),
      );
      expect(failure.cause, WatchCause.extension, reason: message);
      expect(failure.message, message);
      expect(failure.trace, trace);
    }
  });

  test('where it happened, short', () {
    String? where(String trace) =>
        WatchFailure(.extension, message: 'm', trace: trace).where;
    expect(
      where('  at parse (native)\n  at watch (example.a.js:15:23(4))'),
      'at watch (example.a.js:15)',
    );
    expect(
      where('example.a.Watch(...)\n    example.a.go:89'),
      'at example.a.go:89',
    );
    expect(where(''), isNull);
  });

  test('mirrors: V2 only, in any group', () {
    pb.ExtensionMirrorGroup group(String title, List<String> urls) =>
        pb.ExtensionMirrorGroup(
          title: title,
          mirrors: [for (final url in urls) pb.ExtensionMirror(url: url)],
        );
    final watch = pb.ExtensionWatch(
      groups: [
        group('A', ['a1', 'a2']),
        group('B', ['b1']),
      ],
      defaultGroup: 'A',
      defaultIndex: 1,
    );
    expect(pickMirror(watch, null)!.url, 'a2');
    // was looked for in the default group only
    expect(pickMirror(watch, 'b1')!.url, 'b1');
    expect(pickMirror(pb.ExtensionWatch(), null), isNull);

    expect(otherMirrors(watch, 'b1').map((g) => g.title), ['A']);
    expect(otherMirrors(null, null), isEmpty);
    final one = pb.ExtensionWatch(
      groups: [
        group('A', ['a1']),
      ],
    );
    expect(otherMirrors(one, 'a1'), isEmpty);
  });

  group('the stream', () {
    late HttpServer server;
    Map<String, String>? asked;
    setUpAll(() => MiruRequest.ensureInitalized(host: 'http://127.0.0.1:1'));
    setUp(() async {
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((request) {
        asked = {'referer': request.headers.value('referer') ?? ''};
        final path = request.uri.pathSegments.first;
        final response = request.response;
        response.statusCode = int.tryParse(path) ?? 200;
        if (path == 'mp4') {
          response.headers.contentType = ContentType('video', 'mp4');
        }
        response.close();
      });
    });
    tearDown(() => server.close(force: true));

    Future<WatchFailure> ask(String path) => diagnoseStream(
      'http://127.0.0.1:${server.port}/$path',
      headers: const {'referer': 'https://site'},
      message: 'media open error',
    );

    test('is shown by its answer', () async {
      for (final (path, answer) in [
        ('403', '403 Forbidden'),
        ('404', '404 Not Found'),
        ('503', '503 Service Unavailable'),
        ('mp4', 'video/mp4'),
      ]) {
        final failure = await ask(path);
        expect(failure.cause, WatchCause.video);
        expect(failure.answer, answer);
      }
      expect(asked!['referer'], 'https://site');
    });

    test('nobody there, no address, no file', () async {
      final port = server.port;
      await server.close(force: true);
      Future<WatchCause> cause(String url, {bool isFile = false}) async =>
          (await diagnoseStream(
            url,
            headers: const {},
            message: '',
            isFile: isFile,
          )).cause;
      expect(await cause('http://127.0.0.1:$port/x'), WatchCause.video);
      expect(await cause('v1.FuVKDycOKxSMSkIRF6xJ'), WatchCause.extension);
      expect(await cause('/gone/e1.mp4', isFile: true), WatchCause.file);
    });

    test('is named by its own host behind the proxy', () {
      String host(String url) => MiruRequest.targetOf(Uri.parse(url)).host;
      // https://a.example/v.m3u8?t=1, unpadded as the core writes it
      const target = 'aHR0cHM6Ly9hLmV4YW1wbGUvdi5tM3U4P3Q9MQ';
      expect(
        host('http://127.0.0.1:3000/proxy/v.m3u8?__u=$target'),
        'a.example',
      );
      expect(host('http://127.0.0.1:3000/proxy/v.m3u8?__u=%00'), '127.0.0.1');
      expect(host('https://b.example/v.m3u8?__u=$target'), 'b.example');
    });
  });
}
