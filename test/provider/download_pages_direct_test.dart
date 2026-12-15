import 'dart:io';

import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

import 'download_fakes.dart';

/// The manga/novel DIRECT download path (`downloadPagesDirectly`): there is
/// no mirror or quality to pick, so the tap resolves the page list and
/// queues — the sheet never opens.
///
/// Both extension API generations must work:
///
/// - **V1** (legacy JS per-type watch): `watch()` returns the final
///   per-type watch directly (`ExtensionMangaWatch` / `ExtensionFikushonWatch`
///   in the response oneof).
/// - **V2** (golang + JS V2 contract): `watch()` returns a MIRROR LIST and
///   `mirror()` returns the final per-type watch; the default mirror
///   (default group / index, else first) is resolved first.
///
/// The gRPC clients are REAL generated clients pointed at an in-process
/// server whose ExtensionService/DownloadService are fakes recording every
/// request — so the test drives the actual wire path (watch → mirror →
/// download) without a miru-core process.
void main() {
  setUpAll(() async {
    // The sheet's confirm path asks the network gate, whose connectivity
    // plugin has no test implementation: mock the channel to report a live
    // WIFI interface so the 'both'/wifi policies allow the start.
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => call.method == 'check' ? ['wifi'] : null,
        );
    MiruSettings.seedDefaultsForTest();
    // Point path_provider at a throwaway temp dir so MiruDirectory can init.
    final tmp = await Directory.systemTemp.createTemp('miru_dl_test');
    addTearDown(() => tmp.delete(recursive: true));
    final fakePaths = <String, String>{
      'temp': tmp.path,
      'docs': tmp.path,
      'support': tmp.path,
      'downloads': tmp.path,
    };
    PathProviderPlatform.instance = FakePathProvider(fakePaths);
    await MiruDirectory.ensureInitialized();
    final server = Server.create(
      services: [FakeExtensionService(), FakeDownloadService()],
    );
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
  });

  setUp(() {
    FakeExtensionService.reset();
    FakeDownloadService.reset();
    // The direct-path fake answers every enqueue with a fixed task id and
    // must not promote on its own — the sheet drives the flow, not the core.
    FakeDownloadService.nextTaskId = 42;
    FakeDownloadService.autoPromote = false;
  });

  group('V1 — per-type watch() returns the pages directly', () {
    test('manga watch() pages queue a pipe-joined manga task', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        manga: pb_extension.ExtensionMangaWatch(
          urls: ['v1/1.jpg', 'v1/2.jpg', 'v1/3.jpg'],
          headers: {'Referer': 'https://example.org'}.entries,
        ),
      );

      final taskId = await _queue(_mangaTarget());

      expect(taskId, 42);
      // V1 has no mirror step.
      expect(FakeExtensionService.mirrorCalls, isEmpty);
      final req = FakeDownloadService.downloadRequests.single;
      expect(req.url, 'v1/1.jpg|v1/2.jpg|v1/3.jpg');
      expect(req.mediaType, proto.DownloadMediaType.media_type_manga);
      expect(req.category, proto.DownloadCategory.manga);
      expect(req.key, 'row-key');
      expect(req.headers['Referer'], 'https://example.org');
    });

    test('fikushon watch() content queues a pipe-joined novel task', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        fikushon: pb_extension.ExtensionFikushonWatch(
          content: ['text page 1', 'text page 2'],
        ),
      );

      final taskId = await _queue(_novelTarget());

      final req = FakeDownloadService.downloadRequests.single;
      expect(req.url, 'text page 1|text page 2');
      expect(req.mediaType, proto.DownloadMediaType.media_type_novel);
      expect(req.category, proto.DownloadCategory.novel);
      expect(taskId, 42);
    });
  });

  group('V2 — watch() mirror list, mirror() resolves the pages', () {
    test('the default mirror is resolved, then queued', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        watch: pb_extension.ExtensionWatch(
          groups: [
            pb_extension.ExtensionMirrorGroup(
              title: 'Server 1',
              mirrors: [
                pb_extension.ExtensionMirror(name: 'Main', url: 'mirror/1'),
              ],
            ),
          ],
        ),
      );
      FakeExtensionService.mirrorResponse = pb.MirrorResponse(
        manga: pb_extension.ExtensionMangaWatch(urls: ['v2/1.jpg', 'v2/2.jpg']),
      );

      final taskId = await _queue(_mangaTarget());

      expect(taskId, 42);
      expect(FakeExtensionService.mirrorCalls, ['mirror/1']);
      final req = FakeDownloadService.downloadRequests.single;
      expect(req.url, 'v2/1.jpg|v2/2.jpg');
      expect(req.mediaType, proto.DownloadMediaType.media_type_manga);
    });

    test(
      'the declared default group/index wins over the first mirror',
      () async {
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            defaultGroup: 'Server 2',
            defaultIndex: 1,
            groups: [
              pb_extension.ExtensionMirrorGroup(
                title: 'Server 1',
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1a')],
              ),
              pb_extension.ExtensionMirrorGroup(
                title: 'Server 2',
                mirrors: [
                  pb_extension.ExtensionMirror(url: 'mirror/2a'),
                  pb_extension.ExtensionMirror(url: 'mirror/2b'),
                ],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          manga: pb_extension.ExtensionMangaWatch(urls: ['p/1.jpg']),
        );

        await _queue(_mangaTarget());

        // Server 2's SECOND mirror is the declared default.
        expect(FakeExtensionService.mirrorCalls, ['mirror/2b']);
      },
    );

    test(
      'novel chapters queue with the novel media type after resolve',
      () async {
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            groups: [
              pb_extension.ExtensionMirrorGroup(
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/n1')],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          fikushon: pb_extension.ExtensionFikushonWatch(
            content: ['novel page 1', 'novel page 2'],
          ),
        );

        final taskId = await _queue(_novelTarget());

        final req = FakeDownloadService.downloadRequests.single;
        expect(req.url, 'novel page 1|novel page 2');
        expect(req.mediaType, proto.DownloadMediaType.media_type_novel);
        expect(req.category, proto.DownloadCategory.novel);
        expect(taskId, 42);
      },
    );

    test('an all-extension watch() carries the manga member pages', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        all: pb_extension.ExtensionAllWatch(
          manga: pb_extension.ExtensionMangaWatch(urls: ['a/1.jpg']),
        ),
      );

      await _queue(_mangaTarget());

      expect(FakeExtensionService.mirrorCalls, isEmpty);
      expect(FakeDownloadService.downloadRequests.single.url, 'a/1.jpg');
    });
  });

  group('failures surface instead of queueing empty tasks', () {
    test('an empty page list fails loudly', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        manga: pb_extension.ExtensionMangaWatch(),
      );

      await expectLater(_queue(_mangaTarget()), throwsStateError);
      expect(FakeDownloadService.downloadRequests, isEmpty);
    });

    test('a V2 mirror list with no mirrors fails loudly', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        watch: pb_extension.ExtensionWatch(),
      );

      await expectLater(_queue(_mangaTarget()), throwsStateError);
      expect(FakeDownloadService.downloadRequests, isEmpty);
    });

    test('mirror() returning no pages fails loudly', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        watch: pb_extension.ExtensionWatch(
          groups: [
            pb_extension.ExtensionMirrorGroup(
              mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
            ),
          ],
        ),
      );
      FakeExtensionService.mirrorResponse = pb.MirrorResponse();

      await expectLater(_queue(_mangaTarget()), throwsException);
      expect(FakeDownloadService.downloadRequests, isEmpty);
    });
  });
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

final _mangaMeta = ExtensionMeta(
  name: 'Manga Src',
  version: '1.0.0',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.manga',
  webSite: 'https://example.com',
  description: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);

final _novelMeta = ExtensionMeta(
  name: 'Novel Src',
  version: '1.0.0',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.novel',
  webSite: 'https://example.com',
  description: '',
  tags: const [],
  api: '2',
  type: ExtensionType.fikushon,
);

DownloadTarget _mangaTarget() => DownloadTarget(
  meta: _mangaMeta,
  title: 'Manga · Ch. 1',
  detailUrl: 'd',
  watchUrl: 'w',
  rowKey: 'row-key',
);

DownloadTarget _novelTarget() => DownloadTarget(
  meta: _novelMeta,
  title: 'Novel · Ch. 1',
  detailUrl: 'd',
  watchUrl: 'w',
  rowKey: 'row-key',
);

/// Runs the controller against the real gRPC clients (wired to the fake
/// in-process server).
Future<int> _queue(DownloadTarget target) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container
      .read(downloadSheetControllerProvider(target).notifier)
      .downloadPagesDirectly();
}
