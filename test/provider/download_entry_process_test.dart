// THE DOWNLOAD ENTRY PROCESS, end to end — the core mechanism.
//
// One entry's whole life, from the tap on a detail page to the moment it
// leaves the queue, driven through the REAL pieces: the real sheet
// controller (watch → mirror → probe → enqueue), the REAL provider
// (pause / resume / cancel / reorder / retry / undo), and the REAL
// adapters the hub renders from. Everything sits on an in-process gRPC
// server whose DownloadService is STATEFUL: it records every request and
// answers with the task's real status, and it emulates the core's
// scheduler (one running task per detail entry, global cap) so the
// frontend's decisions are exercised against backend-shaped answers
// rather than canned stubs.
//
// The situations and edges covered:
//   enqueue: wire contract per media type, remembered quality, the two
//     refusal guards (still-resolving, held network policy), page path
//   first moments: starts with a free slot / parks when full, one task
//     per detail entry, the badge's sibling count
//   lifecycle: pause, resume, cancel (and the freed slot), idempotent
//     pause/resume, an unknown task
//   remove + undo: cancels every task, restores with the SAME identity
//   retry: cancels the dead task first, then queues a fresh download
//   reorder/priority: the user's order survives the next backend tick
//   edges: cap 1, cap 8, an entry with no detail url, a backend tick
//     that regresses progress
import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/common.pb.dart'
    as pb_common;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pb.dart'
    as pb_download;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_series_identity.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

/// The core's scheduler, emulated over the fake's task map: a task runs
/// when the global running count is under the cap AND its detail entry has
/// nothing running — the same rule
/// `pkg/download/download.go`'s scheduleDownloads enforces.
class FakeDownloadService extends DownloadServiceBase {
  static final List<proto.DownloadRequest> downloadRequests = [];
  static final Map<int, proto.DownloadProgress> rows = {};
  static final List<int> pausedTaskIds = [];
  static final List<int> resumedTaskIds = [];
  static final List<int> cancelledTaskIds = [];
  static final List<List<int>> reordered = [];
  static final List<(int, int)> priorities = [];
  static final List<int> concurrentRequests = [];
  static List<proto.Download> history = [];
  static int nextTaskId = 100;
  static int maxConcurrent = 3;

  static void reset() {
    downloadRequests.clear();
    rows.clear();
    pausedTaskIds.clear();
    resumedTaskIds.clear();
    cancelledTaskIds.clear();
    reordered.clear();
    priorities.clear();
    concurrentRequests.clear();
    history = [];
    nextTaskId = 100;
    maxConcurrent = 3;
  }

  /// Seeds a live task with the full identity a real task row carries.
  static void seedRow(
    int taskId, {
    required String title,
    required proto.DownloadStatus status,
    String detailUrl = '',
    String package = 'test.pkg',
    String key = 'ep1',
    proto.DownloadMediaType mediaType = proto.DownloadMediaType.hls,
    proto.DownloadCategory category = proto.DownloadCategory.video,
    String url = 'https://example.com/ep.m3u8',
    int progress = 0,
    int total = 100,
    String error = '',
  }) {
    rows[taskId] = proto.DownloadProgress()
      ..taskId = taskId
      ..title = title
      ..status = status
      ..progress = progress
      ..total = total
      ..package = package
      ..key = key
      ..detailUrl = detailUrl
      ..mediaType = mediaType
      ..category = category
      ..url = url
      ..error = error;
  }

  static List<proto.DownloadProgress> get running => rows.values
      .where(
        (t) =>
            t.status == proto.DownloadStatus.DOWNLOADING ||
            t.status == proto.DownloadStatus.CONVERTING,
      )
      .toList();

  /// The core's promotion loop, called after every lifecycle change.
  static void schedule() {
    while (running.length < maxConcurrent) {
      final busyEntries = running.map(detailEntryKeyOf).toSet();
      final next = rows.values
          .where(
            (t) =>
                t.status == proto.DownloadStatus.QUEUED &&
                !busyEntries.contains(detailEntryKeyOf(t)),
          )
          .firstOrNull;
      if (next == null) return;
      next.status = proto.DownloadStatus.DOWNLOADING;
    }
  }

  static void seedHistoryRow(proto.Download row) => history.add(row);

  proto.GetDownloadStatusResponse get _statusResponse {
    final res = proto.GetDownloadStatusResponse();
    for (final row in rows.values) {
      res.downloadStatus[row.taskId] = row;
    }
    return res;
  }

  @override
  Future<proto.DownloadResponse> download(
    ServiceCall call,
    proto.DownloadRequest request,
  ) async {
    downloadRequests.add(request);
    final id = nextTaskId++;
    rows[id] = proto.DownloadProgress()
      ..taskId = id
      ..title = request.title
      ..status = proto.DownloadStatus.QUEUED
      ..package = request.package
      ..key = request.key
      ..detailUrl = request.detailUrl
      ..mediaType = request.mediaType
      ..category = request.category
      ..url = request.url;
    schedule();
    return proto.DownloadResponse(taskId: id);
  }

  @override
  Future<proto.PauseDownloadResponse> pauseDownload(
    ServiceCall call,
    proto.PauseDownloadRequest request,
  ) async {
    pausedTaskIds.add(request.taskId);
    final row = rows[request.taskId];
    if (row != null) row.status = proto.DownloadStatus.PAUSED;
    schedule();
    return proto.PauseDownloadResponse();
  }

  @override
  Future<proto.ResumeDownloadResponse> resumeDownload(
    ServiceCall call,
    proto.ResumeDownloadRequest request,
  ) async {
    resumedTaskIds.add(request.taskId);
    final row = rows[request.taskId];
    if (row != null) {
      final busyEntries = running.map(detailEntryKeyOf).toSet();
      row.status =
          running.length < maxConcurrent &&
              !busyEntries.contains(detailEntryKeyOf(row))
          ? proto.DownloadStatus.DOWNLOADING
          : proto.DownloadStatus.QUEUED;
    }
    schedule();
    return proto.ResumeDownloadResponse();
  }

  @override
  Future<proto.CancelDownloadResponse> cancelDownload(
    ServiceCall call,
    proto.CancelDownloadRequest request,
  ) async {
    cancelledTaskIds.add(request.taskId);
    rows.remove(request.taskId);
    schedule();
    return proto.CancelDownloadResponse();
  }

  @override
  Future<proto.SetDownloadConcurrentResponse> setDownloadConcurrent(
    ServiceCall call,
    proto.SetDownloadConcurrentRequest request,
  ) async {
    concurrentRequests.add(request.maxConcurrent);
    maxConcurrent = request.maxConcurrent < 1 ? 1 : request.maxConcurrent;
    // NO schedule(): the frontend's connect is PUSH-ONLY — a launch (or
    // a re-push of the stored cap) must never start transfers on its
    // own. Promoting here would silently start the seeded waiting entry
    // the moment the provider connects.
    return proto.SetDownloadConcurrentResponse();
  }

  @override
  Future<proto.ReorderDownloadsResponse> reorderDownloads(
    ServiceCall call,
    proto.ReorderDownloadsRequest request,
  ) async {
    reordered.add(request.orderedTaskIds.toList());
    return proto.ReorderDownloadsResponse();
  }

  @override
  Future<proto.SetDownloadPriorityResponse> setDownloadPriority(
    ServiceCall call,
    proto.SetDownloadPriorityRequest request,
  ) async {
    priorities.add((request.taskId, request.priority));
    return proto.SetDownloadPriorityResponse();
  }

  @override
  Future<proto.GetStorageStatsResponse> getStorageStats(
    ServiceCall call,
    proto.GetStorageStatsRequest request,
  ) => Future.value(proto.GetStorageStatsResponse());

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
  Future<proto.GetDownloadStatusResponse> getDownloadStatus(
    ServiceCall call,
    proto.GetDownloadStatusRequest request,
  ) => Future.value(_statusResponse);

  @override
  Future<proto.GetAllDownloadsResponse> getAllDownloads(
    ServiceCall call,
    proto.GetAllDownloadsRequest request,
  ) => Future.value(proto.GetAllDownloadsResponse()..downloads.addAll(history));

  @override
  Future<proto.DeleteDownloadResponse> deleteDownload(
    ServiceCall call,
    proto.DeleteDownloadRequest request,
  ) => Future.value(proto.DeleteDownloadResponse());

  @override
  Future<proto.UpdateDownloadStatusResponse> updateDownloadStatus(
    ServiceCall call,
    proto.UpdateDownloadStatusRequest request,
  ) => Future.value(proto.UpdateDownloadStatusResponse());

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
  ) => Future.value(probeResponse ?? pb_common.ProbeMediaResponse());

  /// The canned ladder the probe answers with; null means no qualities.
  static pb_common.ProbeMediaResponse? probeResponse;
}

/// Serves one canned watch/mirror pair for the video sheet path.
class FakeExtensionService extends ExtensionServiceBase {
  static pb.WatchResponse? watchResponse;
  static pb.MirrorResponse? mirrorResponse;
  static final List<String> mirrorCalls = [];

  static void reset() {
    watchResponse = null;
    mirrorResponse = null;
    mirrorCalls.clear();
  }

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

/// Answers every path_provider call with a throwaway temp directory.
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this._paths);
  final Map<String, String> _paths;

  @override
  Future<String?> getTemporaryPath() async => _paths['temp'];

  @override
  Future<String?> getApplicationDocumentsPath() async => _paths['docs'];

  @override
  Future<String?> getApplicationSupportPath() async => _paths['support'];

  @override
  Future<String?> getDownloadsPath() async => _paths['downloads'];
}

// ---------------------------------------------------------------------------
// Fixtures / helpers
// ---------------------------------------------------------------------------

final _videoMeta = ExtensionMeta(
  name: 'Test Src',
  version: '1.0.0',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.pkg',
  webSite: 'https://example.com',
  description: '',
  tags: const [],
  api: '2',
  type: ExtensionType.bangumi,
);

final _mangaMeta = ExtensionMeta(
  name: 'Manga Src',
  version: '1.0.0',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.pkg',
  webSite: 'https://example.com',
  description: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);

DownloadTarget _videoTarget({
  String rowKey = 'test.pkg_Group_Ep 01',
  String detailUrl = 'https://example.com/series/one',
}) => DownloadTarget(
  meta: _videoMeta,
  title: 'One Piece-Group-Ep 01',
  detailUrl: detailUrl,
  watchUrl: 'https://example.com/watch/1',
  rowKey: rowKey,
);

DownloadTarget _mangaTarget() => DownloadTarget(
  meta: _mangaMeta,
  title: 'Manga-Ch 01',
  detailUrl: 'https://example.com/manga/one',
  watchUrl: 'https://example.com/watch/m1',
  rowKey: 'test.pkg_Group_Ch 01',
);

/// A two-rung ladder: 1080p first, 360p second — the remembered-quality
/// rule picks by height, so the ladder's own order matters.
void _seedLadder() {
  FakeDownloadService.probeResponse = pb_common.ProbeMediaResponse()
    ..variants.addAll([
      pb_common.AvailableHlsVariant()
        ..url = 'https://cdn/ep-1080.m3u8'
        ..resolution = '1920x1080'
        ..codec = 'h264'
        ..estimatedBytes = Int64(400000000)
        ..bandwidth = Int64(5000000),
      pb_common.AvailableHlsVariant()
        ..url = 'https://cdn/ep-360.m3u8'
        ..resolution = '640x360'
        ..estimatedBytes = Int64(120000000)
        ..bandwidth = Int64(800000),
    ]);
}

/// The canned extension answers every queued video entry needs: a one-mirror
/// watch list and the resolved master playlist behind it. Group A's tests
/// set these locally (they assert the request the sheet builds); the
/// provider-level tests only need a resolvable source.
void _seedVideoSource() {
  FakeExtensionService.watchResponse = pb.WatchResponse(
    watch: pb_extension.ExtensionWatch(
      groups: [
        pb_extension.ExtensionMirrorGroup(
          title: 'Server',
          mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
        ),
      ],
    ),
  );
  FakeExtensionService.mirrorResponse = pb.MirrorResponse(
    bangumi: pb_extension.ExtensionBangumiWatch(
      url: 'https://cdn/master.m3u8',
      type: 'hls',
    ),
  );
}

/// Runs the REAL sheet flow end to end and returns the queued task id.
Future<int> _queueVideo(DownloadTarget target) async {
  final container = _sheetContainer(target);
  await container.notifier.start();
  return container.notifier.download();
}

/// The sheet controller with its family element kept ALIVE: the provider
/// is autoDispose, and a bare `read` lets it dispose mid-await ("Ref used
/// inside onDispose"), so a listener holds it until the flow finishes.
class _SheetHandle {
  _SheetHandle(this.notifier, this._subscription);

  final DownloadSheetController notifier;
  final ProviderSubscription<DownloadSheetState> _subscription;

  void close() => _subscription.close();
}

_SheetHandle _sheetContainer(DownloadTarget target) {
  final container = ProviderContainer();
  final subscription = container.listen(
    downloadSheetControllerProvider(target),
    (_, _) {},
  );
  addTearDown(container.dispose);
  return _SheetHandle(
    container.read(downloadSheetControllerProvider(target).notifier),
    subscription,
  );
}

/// The provider running against the fake, with a live BuildContext for
/// the actions that toast on failure.
class _Harness {
  _Harness(this.tester, this.container, this.context);

  final ProviderContainer container;
  final BuildContext context;

  DownloadNotifier get notifier => container.read(downloadProvider.notifier);

  DownloadState get state => container.read(downloadProvider).value!;

  /// Waits for the provider's first gRPC snapshot to land.
  ///
  /// It runs inside [WidgetTester.runAsync]: the gRPC futures are real
  /// socket I/O, and the widget test's fake clock never advances them —
  /// only the real event loop runAsync opens does.
  Future<void> waitForFirstData() async {
    final subscription = container.listen(downloadProvider, (_, _) {});
    for (var i = 0; i < 60; i++) {
      if (container.read(downloadProvider).value != null) {
        subscription.close();
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    subscription.close();
    fail('download state never landed');
  }

  /// Runs real-async work (every gRPC call) inside the real event loop.
  Future<T?> async<T>(Future<T> Function() body) => tester.runAsync(body);

  final WidgetTester tester;
}

Future<_Harness> _pumpProvider(WidgetTester tester) async {
  // A standalone container drives the provider; the pumped widget only
  // supplies the BuildContext the action API takes (it is consulted on
  // the error path, where the toast is dropped without a toaster).
  final container = ProviderContainer();
  addTearDown(() async {
    // The notifier schedules 1s/3s confirm refreshes after every action;
    // let them land before the container goes, or they touch a disposed
    // provider and throw after the test has already passed.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 4)),
    );
    container.dispose();
  });
  BuildContext? context;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    ),
  );
  final harness = _Harness(tester, container, context!);
  await tester.runAsync(harness.waitForFirstData);
  return harness;
}

proto.DownloadProgress _row(int taskId) => FakeDownloadService.rows[taskId]!;

List<String> _ids(Iterable<proto.DownloadProgress> tasks) =>
    tasks.map((t) => '${t.taskId}').toList();

void main() {
  setUpAll(() async {
    MiruSettings.seedDefaultsForTest();
    // The default policy is wifiOnly: on a host with no connectivity
    // plugin every queue point would be refused before it reaches the
    // fake. One test flips it back on purpose.
    MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'both');
    final tmp = await Directory.systemTemp.createTemp('miru_entry_test');
    addTearDown(() => tmp.delete(recursive: true));
    PathProviderPlatform.instance = _FakePathProvider({
      'temp': tmp.path,
      'docs': tmp.path,
      'support': tmp.path,
      'downloads': tmp.path,
    });
    await MiruDirectory.ensureInitialized();
    final server = Server.create(
      services: [FakeExtensionService(), FakeDownloadService()],
    );
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
    // The provider's network gate asks the connectivity plugin for the
    // live interfaces; without a mock the channel never answers in a
    // widget test and the first provider read blocks forever.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async {
            if (call.method == 'check') return ['wifi'];
            return null;
          },
        );
    // The gate also LISTENS: the same plugin's event channel has no
    // implementation on a test host, and the provider subscribes on
    // every connect — a mock that never emits keeps the subscription
    // alive without throwing MissingPluginException into the test.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
          MockStreamHandler.inline(onListen: (_, _) {}, onCancel: (_) {}),
        );
  });

  setUp(() {
    FakeExtensionService.reset();
    FakeDownloadService.reset();
    MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'both');
    MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '3');
    MiruSettings.setSettingSync(SettingKey.downloadQuality, '');
    _seedLadder();
  });

  // =========================================================================
  // A. Enqueue — the entry's first RPC
  // =========================================================================

  group('enqueue — the entry lands on the wire intact', () {
    test(
      'the video sheet queues the chosen rung with the full identity',
      () async {
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            groups: [
              pb_extension.ExtensionMirrorGroup(
                title: 'Server',
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          bangumi: pb_extension.ExtensionBangumiWatch(
            url: 'https://cdn/master.m3u8',
            type: 'hls',
            headers: {'Referer': 'https://example.com'}.entries,
          ),
        );

        final taskId = await _queueVideo(_videoTarget());

        expect(taskId, greaterThan(0));
        expect(FakeExtensionService.mirrorCalls, ['mirror/1']);
        final req = FakeDownloadService.downloadRequests.single;
        // The CHOSEN rung, not the master playlist.
        expect(req.url, 'https://cdn/ep-1080.m3u8');
        expect(req.mediaType, proto.DownloadMediaType.hls);
        expect(req.category, proto.DownloadCategory.video);
        expect(req.package, 'test.pkg');
        expect(req.detailUrl, 'https://example.com/series/one');
        expect(req.title, 'One Piece-Group-Ep 01');
        expect(req.watchUrl, 'https://example.com/watch/1');
        // The row matches its running task by this key; without it the
        // episode row shows no progress.
        expect(req.key, 'test.pkg_Group_Ep 01');
        expect(req.headers['Referer'], 'https://example.com');
        // The file lands under the app's temp download dir, not the CWD.
        expect(req.downloadPath, contains('One Piece-Group-Ep 01'));
      },
    );

    test('an mp4 stream maps to the mp4 media type', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        watch: pb_extension.ExtensionWatch(
          groups: [
            pb_extension.ExtensionMirrorGroup(
              mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
            ),
          ],
        ),
      );
      FakeExtensionService.mirrorResponse = pb.MirrorResponse(
        bangumi: pb_extension.ExtensionBangumiWatch(
          url: 'https://cdn/ep.mp4',
          type: 'mp4',
        ),
      );
      FakeDownloadService.probeResponse = null;

      await _queueVideo(_videoTarget());

      final req = FakeDownloadService.downloadRequests.single;
      expect(req.mediaType, proto.DownloadMediaType.mp4);
      // With no ladder the mirror's own url is queued.
      expect(req.url, 'https://cdn/ep.mp4');
    });

    test(
      'the remembered quality picks the nearest rung at or below it',
      () async {
        MiruSettings.setSettingSync(SettingKey.downloadQuality, '480');
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            groups: [
              pb_extension.ExtensionMirrorGroup(
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          bangumi: pb_extension.ExtensionBangumiWatch(
            url: 'https://cdn/master.m3u8',
            type: 'hls',
          ),
        );

        await _queueVideo(_videoTarget());

        // 1080p is above the remembered 480, so 360p is the pick.
        expect(
          FakeDownloadService.downloadRequests.single.url,
          'https://cdn/ep-360.m3u8',
        );
      },
    );

    test(
      'a mid-resolve queue is refused instead of queueing the master',
      () async {
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            groups: [
              pb_extension.ExtensionMirrorGroup(
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          bangumi: pb_extension.ExtensionBangumiWatch(
            url: 'https://cdn/master.m3u8',
            type: 'hls',
          ),
        );

        final controller = _sheetContainer(_videoTarget()).notifier;
        // The confirm lands while the flow is still RESOLVING: the
        // ladder probe has not answered, so the state carries no choice
        // yet. A queued master playlist is the wrong url — refuse.
        final started = controller.start();
        await expectLater(controller.download(), throwsStateError);
        await started;
        expect(FakeDownloadService.downloadRequests, isEmpty);
      },
    );

    test(
      'a held network policy refuses the start and queues nothing',
      () async {
        // The mock reports a live WIFI interface (see setUpAll), so the policy
        // that holds the queue is the one wifi does NOT satisfy.
        MiruSettings.setSettingSync(
          SettingKey.downloadNetworkPolicy,
          'mobileOnly',
        );
        FakeExtensionService.watchResponse = pb.WatchResponse(
          watch: pb_extension.ExtensionWatch(
            groups: [
              pb_extension.ExtensionMirrorGroup(
                mirrors: [pb_extension.ExtensionMirror(url: 'mirror/1')],
              ),
            ],
          ),
        );
        FakeExtensionService.mirrorResponse = pb.MirrorResponse(
          bangumi: pb_extension.ExtensionBangumiWatch(
            url: 'https://cdn/master.m3u8',
            type: 'hls',
          ),
        );

        final controller = _sheetContainer(_videoTarget()).notifier;
        await controller.start();

        // -1 is the policy hold's own answer: nothing queued.
        expect(await controller.download(), -1);
        expect(FakeDownloadService.downloadRequests, isEmpty);
      },
    );

    test('a page chapter queues the pipe-joined page list', () async {
      FakeExtensionService.watchResponse = pb.WatchResponse(
        manga: pb_extension.ExtensionMangaWatch(urls: ['p/1.jpg', 'p/2.jpg']),
      );

      final controller = _sheetContainer(_mangaTarget()).notifier;
      final taskId = await controller.downloadPagesDirectly();

      expect(taskId, greaterThan(0));
      final req = FakeDownloadService.downloadRequests.single;
      expect(req.url, 'p/1.jpg|p/2.jpg');
      expect(req.mediaType, proto.DownloadMediaType.media_type_manga);
      expect(req.category, proto.DownloadCategory.manga);
    });
  });

  // =========================================================================
  // B. A new entry's first moments
  // =========================================================================

  group('a new entry’s first moments', () {
    testWidgets('a free slot takes the new entry straight into Downloading', (
      tester,
    ) async {
      final harness = await _pumpProvider(tester);

      // A resolvable source, so the sheet flow has a stream to queue.
      _seedVideoSource();
      final taskId = (await harness.async(() => _queueVideo(_videoTarget())))!;

      // The fake's scheduler started it: the provider sees it running and
      // the hub shows one slot card, never a queue row for it.
      await harness.async(() async {
        await harness.notifier.refreshActiveStatus();
      });
      expect(_row(taskId).status, proto.DownloadStatus.DOWNLOADING);
      final slots = slotsFromActive(harness.state.active);
      expect(slots.map((s) => s.id), ['$taskId']);
      expect(slots.single.paused, isFalse);
      expect(batchesFromActive(harness.state.active), isEmpty);
    });

    testWidgets('a full cap parks the new entry in Up Next', (tester) async {
      // Three entries occupy the three slots (cap 3).
      for (final id in [1, 2, 3]) {
        FakeDownloadService.seedRow(
          id,
          title: 'Show $id--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-$id',
        );
      }
      final harness = await _pumpProvider(tester);

      _seedVideoSource();
      final taskId = (await harness.async(() => _queueVideo(_videoTarget())))!;
      await harness.async(() async {
        await harness.notifier.refreshActiveStatus();
      });

      expect(_row(taskId).status, proto.DownloadStatus.QUEUED);
      // Still three slot cards; the new entry is the queue's content.
      expect(slotsFromActive(harness.state.active), hasLength(3));
      final queue = batchesFromActive(harness.state.active);
      expect(queue.map((b) => b.id), contains(detailEntryKeyOf(_row(taskId))));
    });

    testWidgets('two episodes of one entry never run side by side', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'One Piece-Group-Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'https://example.com/series/one',
      );
      final harness = await _pumpProvider(tester);

      // A second episode of the SAME detail entry, queued the same way
      // the detail page would.
      FakeDownloadService.seedRow(
        2,
        title: 'One Piece-Group-Ep 02',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'https://example.com/series/one',
      );
      await harness.async(() async {
        await harness.notifier.refreshActiveStatus();
      });

      // The core holds one running task per detail entry, so the second
      // episode stays queued and the adapter shows ONE card for the show.
      expect(_row(2).status, proto.DownloadStatus.QUEUED);
      final slots = slotsFromActive(harness.state.active);
      expect(slots, hasLength(1));
      expect(slots.single.batchId, 'test.pkg|https://example.com/series/one');
    });

    testWidgets('the slot badge counts the entry’s queued siblings', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'One Piece-Group-Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'https://example.com/series/one',
      );
      for (final n in [2, 3]) {
        FakeDownloadService.seedRow(
          n,
          title: 'One Piece-Group-Ep 0$n',
          status: proto.DownloadStatus.QUEUED,
          detailUrl: 'https://example.com/series/one',
        );
      }
      final harness = await _pumpProvider(tester);

      final slots = slotsFromActive(harness.state.active);
      expect(slots, hasLength(1));
      // One running unit plus its two queued siblings.
      expect(slots.single.batchTotal, 3);
      expect(slots.single.nextUnitLabel, startsWith('Ep 02'));
    });
  });

  // =========================================================================
  // C. Pause / resume / cancel
  // =========================================================================

  group('pause, resume, cancel', () {
    testWidgets('pausing keeps the entry in Downloading as a paused card', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'One Piece-Group-Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      FakeDownloadService.seedRow(
        2,
        title: 'Waiting--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-2',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '1',
          proto.DownloadAction.PAUSE,
        );
        await harness.notifier.refreshActiveStatus();
      });

      expect(FakeDownloadService.pausedTaskIds, [1]);
      expect(_row(1).status, proto.DownloadStatus.PAUSED);
      // The paused entry stays a paused SLOT card — and the core's
      // scheduler hands the freed slot to the waiting entry, so it is
      // now the running one. Neither is a queue row: the queue holds only
      // work still WAITING for a slot, and nothing is.
      final slots = slotsFromActive(harness.state.active);
      expect(slots.map((s) => s.id), ['1', '2']);
      expect(slots.first.paused, isTrue);
      expect(slots.last.paused, isFalse);
      expect(batchesFromActive(harness.state.active), isEmpty);
    });

    testWidgets('resuming starts the held entry into the free slot', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'One Piece-Group-Ep 01',
        status: proto.DownloadStatus.PAUSED,
        detailUrl: 'd-1',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '1',
          proto.DownloadAction.RESUME,
        );
        await harness.notifier.refreshActiveStatus();
      });

      expect(FakeDownloadService.resumedTaskIds, [1]);
      expect(_row(1).status, proto.DownloadStatus.DOWNLOADING);
      final slots = slotsFromActive(harness.state.active);
      expect(slots.single.paused, isFalse);
    });

    testWidgets('cancelling frees the slot for the next waiting entry', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'Running--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      FakeDownloadService.seedRow(
        2,
        title: 'Waiting--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-2',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '1',
          proto.DownloadAction.CANCEL,
        );
        await harness.notifier.refreshActiveStatus();
      });

      expect(FakeDownloadService.cancelledTaskIds, [1]);
      expect(FakeDownloadService.rows.containsKey(1), isFalse);
      // The core's scheduler promoted the waiting entry into the slot.
      expect(_row(2).status, proto.DownloadStatus.DOWNLOADING);
      expect(slotsFromActive(harness.state.active).map((s) => s.id), ['2']);
      expect(batchesFromActive(harness.state.active), isEmpty);
    });

    testWidgets('pausing an already-held entry succeeds and stops nothing', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'Held--Ep 01',
        status: proto.DownloadStatus.PAUSED,
        detailUrl: 'd-1',
      );
      FakeDownloadService.seedRow(
        2,
        title: 'Running--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-2',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '1',
          proto.DownloadAction.PAUSE,
        );
      });

      // No error, and the RUNNING entry is untouched: the pause reached
      // only the entry the user named.
      expect(FakeDownloadService.pausedTaskIds, [1]);
      expect(_row(2).status, proto.DownloadStatus.DOWNLOADING);
    });

    testWidgets('resuming an already-running entry adds no second transfer', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'Running--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '1',
          proto.DownloadAction.RESUME,
        );
        await harness.notifier.refreshActiveStatus();
      });

      expect(_row(1).status, proto.DownloadStatus.DOWNLOADING);
      expect(slotsFromActive(harness.state.active), hasLength(1));
    });

    testWidgets('an action on an unknown task fails without breaking state', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'Running--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.sendAction(
          harness.context,
          '999',
          proto.DownloadAction.PAUSE,
        );
      });

      // The core's error is toasted, not thrown: the queue the user has
      // keeps running exactly as it was.
      expect(harness.state.active, hasLength(1));
      expect(_row(1).status, proto.DownloadStatus.DOWNLOADING);
      expect(tester.takeException(), isNull);
    });
  });

  // =========================================================================
  // D. Remove + undo restore
  // =========================================================================

  group('remove and undo restore', () {
    testWidgets('removing a batch cancels every task of the entry', (
      tester,
    ) async {
      for (final n in [1, 2]) {
        FakeDownloadService.seedRow(
          n,
          title: 'Show--Ep 0$n',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-1',
        );
      }
      final harness = await _pumpProvider(tester);

      final tasks = tasksForBatch(harness.state.active, 'test.pkg|d-1');
      for (final task in tasks) {
        await harness.async(() async {
          await harness.notifier.sendAction(
            harness.context,
            '${task.taskId}',
            proto.DownloadAction.CANCEL,
          );
        });
      }

      expect(FakeDownloadService.cancelledTaskIds, [1, 2]);
      expect(FakeDownloadService.rows, isEmpty);
      expect(harness.state.active, isEmpty);
    });

    testWidgets('the undo restore re-queues with the SAME identity', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        7,
        title: 'One Piece-Group-Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'https://example.com/series/one',
        url: 'https://cdn/ep.m3u8',
        key: 'test.pkg_Group_Ep 01',
      );
      final harness = await _pumpProvider(tester);

      final task = _row(7);
      harness.notifier.stashRemovedBatch('test.pkg|d', [task]);
      await harness.async(() async {
        await harness.notifier.restoreRemovedBatch('test.pkg|d');
      });

      final restored = FakeDownloadService.downloadRequests.single;
      // Every identity field the original request carried survives the
      // round trip — a restore that lost the detail url would re-file the
      // episode under a NEW entry and split the series in the queue.
      expect(restored.url, 'https://cdn/ep.m3u8');
      expect(restored.package, 'test.pkg');
      expect(restored.detailUrl, 'https://example.com/series/one');
      expect(restored.key, 'test.pkg_Group_Ep 01');
      expect(restored.title, 'One Piece-Group-Ep 01');
      expect(restored.mediaType, proto.DownloadMediaType.hls);
      expect(restored.category, proto.DownloadCategory.video);
    });

    testWidgets('a removed failed entry restores too', (tester) async {
      FakeDownloadService.seedRow(
        9,
        title: 'Broken--Ep 01',
        status: proto.DownloadStatus.FAILED,
        detailUrl: 'd-1',
        error: 'Link expired',
      );
      final harness = await _pumpProvider(tester);

      harness.notifier.stashRemovedBatch('test.pkg|d-1', [_row(9)]);
      await harness.async(() async {
        await harness.notifier.restoreRemovedBatch('test.pkg|d-1');
      });

      // A fresh task exists for the failed entry, not a silent drop.
      expect(FakeDownloadService.downloadRequests, hasLength(1));
      expect(FakeDownloadService.rows.values.last.status, isNotNull);
    });
  });

  // =========================================================================
  // E. Retry a failed entry
  // =========================================================================

  group('retry a failed entry', () {
    testWidgets('retry cancels the dead task first, then queues a fresh one', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        5,
        title: 'Broken--Ep 01',
        status: proto.DownloadStatus.FAILED,
        detailUrl: 'd-1',
        url: 'https://cdn/expired.m3u8',
        error: 'Link expired',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.retryFailedTask(_row(5));
      });

      // The dead task is cancelled BEFORE the fresh one is queued, so the
      // queue never shows the stale row beside its replacement.
      expect(FakeDownloadService.cancelledTaskIds, [5]);
      final req = FakeDownloadService.downloadRequests.single;
      expect(req.url, 'https://cdn/expired.m3u8');
      expect(req.detailUrl, 'd-1');
    });

    testWidgets(
      'retry re-resolves the detail url from history when the row has none',
      (tester) async {
        FakeDownloadService.seedRow(
          6,
          title: 'Broken--Ep 02',
          status: proto.DownloadStatus.FAILED,
          detailUrl: '',
          url: 'https://cdn/expired2.m3u8',
          error: 'Link expired',
        );
        FakeDownloadService.seedHistoryRow(
          proto.Download()
            ..package = 'test.pkg'
            ..title = 'Broken--Ep 01'
            ..key = 'ep1'
            ..detailUrl = 'https://example.com/series/two'
            ..status = proto.DownloadStatus.COMPLETED
            ..savePath = '/tmp/a.mp4',
        );
        final harness = await _pumpProvider(tester);

        await harness.async(() async {
          await harness.notifier.retryFailedTask(_row(6));
        });

        // The history row supplies the url the task row no longer carries,
        // so the retry re-files under the SAME entry instead of a fresh one.
        final req = FakeDownloadService.downloadRequests.single;
        expect(req.detailUrl, 'https://example.com/series/two');
      },
    );

    testWidgets('retrying a task that is not failed does nothing', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        8,
        title: 'Running--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.retryFailedTask(_row(8));
      });

      // A RESUME would restart a transfer the user did not ask to
      // restart; a retry is for FAILED work only.
      expect(FakeDownloadService.downloadRequests, isEmpty);
      expect(FakeDownloadService.cancelledTaskIds, isEmpty);
    });
  });

  // =========================================================================
  // F. Reorder and priority
  // =========================================================================

  group('reorder and priority', () {
    testWidgets('the user’s order survives the next backend tick', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'A--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-1',
      );
      FakeDownloadService.seedRow(
        2,
        title: 'B--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-2',
      );
      FakeDownloadService.seedRow(
        3,
        title: 'C--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-3',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.reorderActive([3, 1, 2]);
        await harness.notifier.refreshActiveStatus();
      });

      expect(FakeDownloadService.reordered.single, [3, 1, 2]);
      // The frontend re-asserts the user's order against the tick: a
      // progress update must never silently restore the backend order.
      expect(_ids(harness.state.active), ['3', '1', '2']);
    });

    testWidgets('a single task’s priority reaches the backend', (tester) async {
      FakeDownloadService.seedRow(
        4,
        title: 'A--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-1',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.setDownloadPriority(4, 7);
      });

      expect(FakeDownloadService.priorities, [(4, 7)]);
    });
  });

  // =========================================================================
  // G. Edges
  // =========================================================================

  group('edges', () {
    testWidgets('cap 1 with two entries runs exactly one', (tester) async {
      MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '1');
      FakeDownloadService.seedRow(
        1,
        title: 'A--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
      );
      FakeDownloadService.seedRow(
        2,
        title: 'B--Ep 01',
        status: proto.DownloadStatus.QUEUED,
        detailUrl: 'd-2',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.setMaxConcurrent(1);
      });

      // One slot card for the running entry, and the other is Up Next's
      // content — never a second card.
      expect(slotsFromActive(harness.state.active), hasLength(1));
      expect(batchesFromActive(harness.state.active), hasLength(1));
      expect(FakeDownloadService.concurrentRequests, contains(1));
    });

    testWidgets('cap 8 with nine entries leaves exactly one waiting', (
      tester,
    ) async {
      MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '8');
      for (var i = 1; i <= 9; i++) {
        FakeDownloadService.seedRow(
          i,
          title: 'Show $i--Ep 01',
          status: i <= 8
              ? proto.DownloadStatus.DOWNLOADING
              : proto.DownloadStatus.QUEUED,
          detailUrl: 'd-$i',
        );
      }
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.setMaxConcurrent(8);
      });

      expect(slotsFromActive(harness.state.active), hasLength(8));
      expect(batchesFromActive(harness.state.active), hasLength(1));
      // All eight keep their slot: nothing was demoted by the re-stated
      // cap.
      expect(FakeDownloadService.pausedTaskIds, isEmpty);
    });

    testWidgets('two entries with no detail url never run as one entry', (
      tester,
    ) async {
      // A task queued before the detailUrl field existed falls back to
      // its own identity, so two such tasks are two entries — the
      // per-entry rule must not merge them into one card.
      FakeDownloadService.seedRow(
        11,
        title: 'Legacy A--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: '',
      );
      FakeDownloadService.seedRow(
        12,
        title: 'Legacy B--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: '',
      );
      final harness = await _pumpProvider(tester);

      await harness.async(() async {
        await harness.notifier.setMaxConcurrent(2);
        await harness.notifier.refreshActiveStatus();
      });

      expect(slotsFromActive(harness.state.active), hasLength(2));
    });

    testWidgets('a backend tick that regresses progress is not believed', (
      tester,
    ) async {
      FakeDownloadService.seedRow(
        1,
        title: 'A--Ep 01',
        status: proto.DownloadStatus.DOWNLOADING,
        detailUrl: 'd-1',
        progress: 50,
        total: 100,
      );
      final harness = await _pumpProvider(tester);
      expect(harness.state.active.single.progress, 50);

      // The backend re-emits a stale tick: same status, progress back to
      // zero. The bar on screen must not jump backwards.
      _row(1).progress = 0;
      await harness.async(() async {
        await harness.notifier.refreshActiveStatus();
      });

      expect(harness.state.active.single.progress, 50);
    });
  });
}
