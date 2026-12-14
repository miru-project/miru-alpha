import 'dart:io';

import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/generate/proto/common.pb.dart'
    as pb_common;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pb.dart'
    as pb_download;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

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
      'getTemporaryPath': tmp.path,
      'getApplicationDocumentsPath': tmp.path,
      'getApplicationSupportPath': tmp.path,
      'getDownloadsPath': tmp.path,
    };
    PathProviderPlatform.instance = _FakePathProvider(fakePaths);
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
    FakeExtensionService.watchResponse = null;
    FakeExtensionService.mirrorResponse = null;
    FakeExtensionService.mirrorCalls.clear();
    FakeDownloadService.downloadRequests.clear();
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

/// Serves canned watch/mirror responses and records mirror calls. Only the
/// two methods the direct download path touches are implemented; every other
/// RPC no-ops so a surprise dependency fails the test loudly (empty/missing
/// oneof) rather than crashing the server.
class FakeExtensionService extends ExtensionServiceBase {
  static pb.WatchResponse? watchResponse;
  static pb.MirrorResponse? mirrorResponse;
  static final List<String> mirrorCalls = [];

  @override
  Future<pb.WatchResponse> watch(
    ServiceCall call,
    pb.WatchRequest request,
  ) async => watchResponse ?? pb.WatchResponse();

  @override
  Future<pb.MirrorResponse> mirror(ServiceCall call, pb.MirrorRequest request) {
    mirrorCalls.add(request.url);
    return Future.value(mirrorResponse ?? pb.MirrorResponse());
  }

  @override
  Future<pb.SearchResponse> search(
    ServiceCall call,
    pb.SearchRequest request,
  ) => Future.value(pb.SearchResponse());

  @override
  Future<pb.CreateFilterResponse> createFilter(
    ServiceCall call,
    pb.CreateFilterRequest request,
  ) => Future.value(pb.CreateFilterResponse());

  @override
  Future<pb.LatestResponse> latest(
    ServiceCall call,
    pb.LatestRequest request,
  ) => Future.value(pb.LatestResponse());

  @override
  Future<pb.DetailResponse> detail(
    ServiceCall call,
    pb.DetailRequest request,
  ) => Future.value(pb.DetailResponse());

  @override
  Future<pb.DownloadExtensionResponse> downloadExtension(
    ServiceCall call,
    pb.DownloadExtensionRequest request,
  ) => Future.value(pb.DownloadExtensionResponse());

  @override
  Future<pb.RemoveExtensionResponse> removeExtension(
    ServiceCall call,
    pb.RemoveExtensionRequest request,
  ) => Future.value(pb.RemoveExtensionResponse());

  @override
  Future<pb.GetExtensionSettingsResponse> getExtensionSettings(
    ServiceCall call,
    pb.GetExtensionSettingsRequest request,
  ) => Future.value(pb.GetExtensionSettingsResponse());

  @override
  Future<pb.SaveExtensionSettingsResponse> saveExtensionSettings(
    ServiceCall call,
    pb.SaveExtensionSettingsRequest request,
  ) => Future.value(pb.SaveExtensionSettingsResponse());
}

/// Records every queued DownloadRequest and answers with taskId 42.
class FakeDownloadService extends DownloadServiceBase {
  static final List<proto.DownloadRequest> downloadRequests = [];

  @override
  Future<proto.DownloadResponse> download(
    ServiceCall call,
    proto.DownloadRequest request,
  ) {
    downloadRequests.add(request);
    return Future.value(proto.DownloadResponse(taskId: 42));
  }

  @override
  Future<proto.GetDownloadStatusResponse> getDownloadStatus(
    ServiceCall call,
    proto.GetDownloadStatusRequest request,
  ) => Future.value(proto.GetDownloadStatusResponse());

  @override
  Future<proto.CancelDownloadResponse> cancelDownload(
    ServiceCall call,
    proto.CancelDownloadRequest request,
  ) => Future.value(proto.CancelDownloadResponse());

  @override
  Future<proto.ResumeDownloadResponse> resumeDownload(
    ServiceCall call,
    proto.ResumeDownloadRequest request,
  ) => Future.value(proto.ResumeDownloadResponse());

  @override
  Future<proto.PauseDownloadResponse> pauseDownload(
    ServiceCall call,
    proto.PauseDownloadRequest request,
  ) => Future.value(proto.PauseDownloadResponse());

  @override
  Future<proto.GetAllDownloadsResponse> getAllDownloads(
    ServiceCall call,
    proto.GetAllDownloadsRequest request,
  ) => Future.value(proto.GetAllDownloadsResponse());

  @override
  Future<proto.DeleteDownloadResponse> deleteDownload(
    ServiceCall call,
    proto.DeleteDownloadRequest request,
  ) => Future.value(proto.DeleteDownloadResponse());

  @override
  Future<proto.ListTorrentResponse> listTorrent(
    ServiceCall call,
    proto.ListTorrentRequest request,
  ) => Future.value(proto.ListTorrentResponse());

  @override
  Future<proto.AddTorrentResponse> addTorrent(
    ServiceCall call,
    proto.AddTorrentRequest request,
  ) => Future.value(proto.AddTorrentResponse());

  @override
  Future<proto.DeleteTorrentResponse> deleteTorrent(
    ServiceCall call,
    proto.DeleteTorrentRequest request,
  ) => Future.value(proto.DeleteTorrentResponse());

  @override
  Future<proto.AddMagnetResponse> addMagnet(
    ServiceCall call,
    proto.AddMagnetRequest request,
  ) => Future.value(proto.AddMagnetResponse());

  @override
  Future<proto.UpdateDownloadStatusResponse> updateDownloadStatus(
    ServiceCall call,
    proto.UpdateDownloadStatusRequest request,
  ) => Future.value(proto.UpdateDownloadStatusResponse());

  @override
  Future<proto.SetDownloadPriorityResponse> setDownloadPriority(
    ServiceCall call,
    proto.SetDownloadPriorityRequest request,
  ) => Future.value(proto.SetDownloadPriorityResponse());

  @override
  Future<proto.SetDownloadConcurrentResponse> setDownloadConcurrent(
    ServiceCall call,
    proto.SetDownloadConcurrentRequest request,
  ) => Future.value(proto.SetDownloadConcurrentResponse());

  @override
  Future<proto.ReorderDownloadsResponse> reorderDownloads(
    ServiceCall call,
    proto.ReorderDownloadsRequest request,
  ) => Future.value(proto.ReorderDownloadsResponse());

  @override
  Future<proto.GetStorageStatsResponse> getStorageStats(
    ServiceCall call,
    proto.GetStorageStatsRequest request,
  ) => Future.value(proto.GetStorageStatsResponse());

  @override
  Future<pb_download.GetDownloadsByPackageAndDetailUrlResponse>
  getDownloadsByPackageAndDetailUrl(
    ServiceCall call,
    pb_download.GetDownloadsByPackageAndDetailUrlRequest request,
  ) => Future.value(pb_download.GetDownloadsByPackageAndDetailUrlResponse());

  @override
  Future<pb_download.GetDownloadByPackageWatchUrlDetailUrlResponse>
  getDownloadByPackageWatchUrlDetailUrl(
    ServiceCall call,
    pb_download.GetDownloadByPackageWatchUrlDetailUrlRequest request,
  ) =>
      Future.value(pb_download.GetDownloadByPackageWatchUrlDetailUrlResponse());

  @override
  Future<pb_common.ProbeMediaResponse> probeMedia(
    ServiceCall call,
    pb_common.ProbeMediaRequest request,
  ) => Future.value(pb_common.ProbeMediaResponse());
}

/// Answers every path_provider call with a throwaway temp directory.
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this._paths);
  final Map<String, String> _paths;

  @override
  Future<String?> getTemporaryPath() async => _paths['getTemporaryPath'];

  @override
  Future<String?> getApplicationDocumentsPath() async =>
      _paths['getApplicationDocumentsPath'];

  @override
  Future<String?> getApplicationSupportPath() async =>
      _paths['getApplicationSupportPath'];

  @override
  Future<String?> getDownloadsPath() async => _paths['getDownloadsPath'];
}
