// The concurrency cap change must bite from the FRONT END at once: lowering
// the cap pauses the transfers beyond it immediately (lowest priority first,
// the same victim order the backend's own demotion picks), the setting is
// persisted, and the hub repaints before the next stream tick.
//
// The provider runs against an in-process gRPC fake whose status map is
// STATEFUL — a recorded pause flips the task's status, so the post-pause
// refresh reads the truth instead of reverting the optimistic write.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_provider_helpers.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The package id every fake task carries; the detail entry key is
/// `package|detailUrl`, so tasks sharing a seeded detail url belong to the
/// same entry.
const kTestPackage = 'test.pkg';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.paths);
  final Map<String, String> paths;

  @override
  Future<String?> getApplicationDocumentsPath() async => paths['docs'];
  @override
  Future<String?> getTemporaryPath() async => paths['temp'];
  @override
  Future<String?> getApplicationSupportPath() async => paths['support'];
  @override
  Future<String?> getDownloadsPath() async => paths['downloads'];
}

class _FakeDownloadService extends DownloadServiceBase {
  static final Map<int, proto.DownloadStatus> statuses = {};
  static final List<int> pausedTaskIds = [];
  static final List<int> resumedTaskIds = [];
  static final List<int> concurrentRequests = [];

  /// The detail entry each task belongs to (`package|detailUrl`), so the
  /// provider's per-entry accounting groups them the way the core does.
  static final Map<int, String> detailUrls = {};

  static void reset() {
    statuses.clear();
    pausedTaskIds.clear();
    resumedTaskIds.clear();
    concurrentRequests.clear();
    detailUrls.clear();
  }

  proto.GetDownloadStatusResponse get _statusResponse {
    final res = proto.GetDownloadStatusResponse();
    for (final entry in statuses.entries) {
      res.downloadStatus[entry.key] = proto.DownloadProgress(
        taskId: entry.key,
        status: entry.value,
        priority: _priorityOf(entry.key),
        package: kTestPackage,
        detailUrl: detailUrls[entry.key] ?? '',
      );
    }
    return res;
  }

  static int _priorityOf(int taskId) => _priorities[taskId] ?? 0;
  static final Map<int, int> _priorities = {};

  @override
  Future<proto.GetDownloadStatusResponse> getDownloadStatus(
    ServiceCall call,
    proto.GetDownloadStatusRequest request,
  ) => Future.value(_statusResponse);

  @override
  Future<proto.PauseDownloadResponse> pauseDownload(
    ServiceCall call,
    proto.PauseDownloadRequest request,
  ) async {
    pausedTaskIds.add(request.taskId);
    statuses[request.taskId] = proto.DownloadStatus.PAUSED;
    return proto.PauseDownloadResponse();
  }

  @override
  Future<proto.ResumeDownloadResponse> resumeDownload(
    ServiceCall call,
    proto.ResumeDownloadRequest request,
  ) async {
    resumedTaskIds.add(request.taskId);
    statuses[request.taskId] = proto.DownloadStatus.DOWNLOADING;
    return proto.ResumeDownloadResponse();
  }

  @override
  Future<proto.SetDownloadConcurrentResponse> setDownloadConcurrent(
    ServiceCall call,
    proto.SetDownloadConcurrentRequest request,
  ) async {
    concurrentRequests.add(request.maxConcurrent);
    return proto.SetDownloadConcurrentResponse();
  }

  @override
  Future<proto.GetAllDownloadsResponse> getAllDownloads(
    ServiceCall call,
    proto.GetAllDownloadsRequest request,
  ) => Future.value(proto.GetAllDownloadsResponse());

  @override
  Future<proto.CancelDownloadResponse> cancelDownload(
    ServiceCall call,
    proto.CancelDownloadRequest request,
  ) => Future.value(proto.CancelDownloadResponse());

  @override
  Future<proto.ReorderDownloadsResponse> reorderDownloads(
    ServiceCall call,
    proto.ReorderDownloadsRequest request,
  ) => Future.value(proto.ReorderDownloadsResponse());

  @override
  Future<proto.SetDownloadPriorityResponse> setDownloadPriority(
    ServiceCall call,
    proto.SetDownloadPriorityRequest request,
  ) => Future.value(proto.SetDownloadPriorityResponse());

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
  Future<proto.GetStorageStatsResponse> getStorageStats(
    ServiceCall call,
    proto.GetStorageStatsRequest request,
  ) => Future.value(proto.GetStorageStatsResponse());

  @override
  Future<proto.GetDownloadsByPackageAndDetailUrlResponse>
  getDownloadsByPackageAndDetailUrl(
    ServiceCall call,
    proto.GetDownloadsByPackageAndDetailUrlRequest request,
  ) => Future.value(proto.GetDownloadsByPackageAndDetailUrlResponse());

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
  Future<proto.ProbeMediaResponse> probeMedia(
    ServiceCall call,
    proto.ProbeMediaRequest request,
  ) => Future.value(proto.ProbeMediaResponse());

  @override
  Future<proto.GetDownloadByPackageWatchUrlDetailUrlResponse>
  getDownloadByPackageWatchUrlDetailUrl(
    ServiceCall call,
    proto.GetDownloadByPackageWatchUrlDetailUrlRequest request,
  ) => Future.value(proto.GetDownloadByPackageWatchUrlDetailUrlResponse());

  @override
  Future<proto.DownloadResponse> download(
    ServiceCall call,
    proto.DownloadRequest request,
  ) => Future.value(proto.DownloadResponse(taskId: 1));
}

void main() {
  setUpAll(() async {
    MiruSettings.seedDefaultsForTest();
    final tmp = await Directory.systemTemp.createTemp('miru_cap_test');
    addTearDown(() => tmp.delete(recursive: true));
    PathProviderPlatform.instance = _FakePathProvider({
      'docs': tmp.path,
      'temp': tmp.path,
      'support': tmp.path,
      'downloads': tmp.path,
    });
    await MiruDirectory.ensureInitialized();
    final server = Server.create(services: [_FakeDownloadService()]);
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
    addTearDown(MiruGrpcClient.channel.shutdown);
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async {
            if (call.method == 'check') return ['wifi'];
            return null;
          },
        );
  });

  setUp(() {
    _FakeDownloadService.reset();
    _FakeDownloadService._priorities.clear();
    MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'both');
    MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '3');
  });

  /// Seeds the fake's status map; [priorities] is what the victim selection
  /// sorts on (the backend's scheduler priority, carried on the row), and
  /// [detailUrls] the entry each task belongs to.
  void seedTasks(
    Map<int, proto.DownloadStatus> tasks, {
    Map<int, int> priorities = const {},
    Map<int, String> detailUrls = const {},
  }) {
    _FakeDownloadService.statuses.addAll(tasks);
    _FakeDownloadService._priorities.addAll(priorities);
    _FakeDownloadService.detailUrls.addAll(detailUrls);
  }

  Future<void> waitForFirstData(ProviderContainer container) async {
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

  proto.DownloadProgress? taskById(DownloadState state, int taskId) {
    for (final task in state.active) {
      if (task.taskId == taskId) return task;
    }
    return null;
  }

  group('runningTasksBeyondCap', () {
    test('pauses the lowest-priority running tasks beyond the cap', () {
      final tasks = [
        proto.DownloadProgress(
          taskId: 1,
          status: proto.DownloadStatus.DOWNLOADING,
          priority: 5,
        ),
        proto.DownloadProgress(
          taskId: 2,
          status: proto.DownloadStatus.DOWNLOADING,
          priority: 1,
        ),
        proto.DownloadProgress(
          taskId: 3,
          status: proto.DownloadStatus.DOWNLOADING,
          priority: 4,
        ),
        proto.DownloadProgress(
          taskId: 4,
          status: proto.DownloadStatus.DOWNLOADING,
          priority: 3,
        ),
      ];

      // Priority 1 (task 2) is the first victim, then priority 3 (task 4);
      // the 4- and 5-priority tasks keep the two slots.
      final excess = runningTasksBeyondCap(tasks, 2);
      expect(excess.map((t) => t.taskId), [2, 4]);
    });

    test('a paused tail leaves converting and queued tasks alone', () {
      final tasks = [
        proto.DownloadProgress(
          taskId: 1,
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        proto.DownloadProgress(
          taskId: 2,
          status: proto.DownloadStatus.CONVERTING,
        ),
        proto.DownloadProgress(taskId: 3, status: proto.DownloadStatus.QUEUED),
      ];

      // Only one task transfers, so a cap of 1 has nothing to stop.
      expect(runningTasksBeyondCap(tasks, 1), isEmpty);
    });

    test('a cap at or above the running count stops nothing', () {
      final tasks = [
        proto.DownloadProgress(
          taskId: 1,
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        proto.DownloadProgress(
          taskId: 2,
          status: proto.DownloadStatus.DOWNLOADING,
        ),
      ];

      expect(runningTasksBeyondCap(tasks, 2), isEmpty);
      expect(runningTasksBeyondCap(tasks, 5), isEmpty);
    });

    test('a cap below one is treated as one slot', () {
      final tasks = [
        proto.DownloadProgress(
          taskId: 1,
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        proto.DownloadProgress(
          taskId: 2,
          status: proto.DownloadStatus.DOWNLOADING,
        ),
      ];

      expect(runningTasksBeyondCap(tasks, 0).map((t) => t.taskId), [2]);
      expect(runningTasksBeyondCap(tasks, -3).map((t) => t.taskId), [2]);
    });
  });

  group('global order splices', () {
    proto.DownloadProgress task(int id) => proto.DownloadProgress(taskId: id);

    test('a known new order splices into the full task order', () {
      // The full queue's drag hands over the reordered BATCH ids; here
      // they are already flattened to tasks. The visible order [5,1,3]
      // is written back at the positions those tasks hold in the full
      // order, and the tasks the view was not showing (2,4,6) stay put.
      final full = [task(1), task(2), task(3), task(4), task(5), task(6)];
      final filtered = [task(5), task(1), task(3)];

      expect(globalOrderFromFiltered(full: full, filtered: filtered), [
        5,
        2,
        1,
        4,
        3,
        6,
      ]);
    });

    test('an index-based reorder produces the same splice', () {
      final full = [task(1), task(2), task(3), task(4), task(5), task(6)];
      final filtered = [task(1), task(3), task(5)];

      // newIndex is already adjusted for the removed item, so dragging
      // the first visible task below the third lands it at index 2.
      expect(
        globalOrderAfterReorder(
          full: full,
          filtered: filtered,
          oldIndex: 0,
          newIndex: 2,
        ),
        [3, 2, 5, 4, 1, 6],
      );
      // The two entry points agree: the same final visible order, one
      // expressed as a move and one as the finished list.
      expect(
        globalOrderAfterReorder(
          full: full,
          filtered: filtered,
          oldIndex: 0,
          newIndex: 2,
        ),
        globalOrderFromFiltered(
          full: full,
          filtered: [task(3), task(5), task(1)],
        ),
      );
    });

    test('an empty visible list returns nothing', () {
      final full = [task(1)];
      expect(
        globalOrderFromFiltered(full: full, filtered: const []),
        const <int>[],
      );
      expect(
        globalOrderAfterReorder(
          full: full,
          filtered: const [],
          oldIndex: 0,
          newIndex: 0,
        ),
        const <int>[],
      );
    });
  });

  group('setMaxConcurrent', () {
    test('lowering the cap pauses the beyond-cap transfers at once', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      seedTasks(
        {
          1: proto.DownloadStatus.DOWNLOADING,
          2: proto.DownloadStatus.DOWNLOADING,
          3: proto.DownloadStatus.DOWNLOADING,
          4: proto.DownloadStatus.DOWNLOADING,
          5: proto.DownloadStatus.CONVERTING,
          6: proto.DownloadStatus.QUEUED,
        },
        priorities: {1: 5, 2: 3, 3: 4, 4: 1},
      );
      await waitForFirstData(container);

      await container.read(downloadProvider.notifier).setMaxConcurrent(2);

      // The cap itself was pushed to the backend scheduler (the notifier
      // also re-pushes the stored cap when it connects, so the new value is
      // asserted by membership, not as the only request).
      expect(_FakeDownloadService.concurrentRequests, contains(2));
      // The lowest-priority running transfers stopped first, in victim
      // order — the converting task (no slot, frontend-driven) untouched.
      expect(_FakeDownloadService.pausedTaskIds, [4, 2]);
      // The setting is what the user sees, so it must already read 2.
      expect(
        MiruSettings.getSettingSync<int>(SettingKey.downloadConcurrent),
        2,
      );

      // The optimistic write repaints the hub before the next stream tick.
      var state = container.read(downloadProvider).value!;
      expect(taskById(state, 4)!.status, proto.DownloadStatus.PAUSED);
      expect(taskById(state, 2)!.status, proto.DownloadStatus.PAUSED);
      expect(taskById(state, 1)!.status, proto.DownloadStatus.DOWNLOADING);
      expect(taskById(state, 3)!.status, proto.DownloadStatus.DOWNLOADING);
      expect(taskById(state, 5)!.status, proto.DownloadStatus.CONVERTING);
      expect(taskById(state, 6)!.status, proto.DownloadStatus.QUEUED);

      // The delayed reloads fire inside the test and must CONFIRM the pause
      // (the fake flips the status, so a revert would fail here).
      await Future<void>.delayed(const Duration(seconds: 4));
      state = container.read(downloadProvider).value!;
      expect(taskById(state, 4)!.status, proto.DownloadStatus.PAUSED);
      expect(taskById(state, 2)!.status, proto.DownloadStatus.PAUSED);
      expect(_FakeDownloadService.pausedTaskIds, [4, 2]);
    });

    test('a cap with room for every running task pauses nothing', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      seedTasks({
        1: proto.DownloadStatus.DOWNLOADING,
        2: proto.DownloadStatus.DOWNLOADING,
        3: proto.DownloadStatus.CONVERTING,
      });
      await waitForFirstData(container);

      await container.read(downloadProvider.notifier).setMaxConcurrent(5);

      expect(_FakeDownloadService.concurrentRequests, contains(5));
      expect(_FakeDownloadService.pausedTaskIds, isEmpty);
      final state = container.read(downloadProvider).value!;
      expect(taskById(state, 1)!.status, proto.DownloadStatus.DOWNLOADING);
      expect(taskById(state, 2)!.status, proto.DownloadStatus.DOWNLOADING);
    });
  });

  group('slot fill on cap change', () {
    test('a cap with free slots starts the held entries, in order', () async {
      // The reported case: four entries held and nothing running. The
      // connect re-plan fills the two slots the stored cap (2) allows;
      // raising the cap to 3 starts one more, and the fourth waits — so
      // Up Next has content only because the slots are full.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '2');
      seedTasks(
        {
          1: proto.DownloadStatus.PAUSED,
          2: proto.DownloadStatus.PAUSED,
          3: proto.DownloadStatus.PAUSED,
          4: proto.DownloadStatus.PAUSED,
        },
        detailUrls: {1: 'd-1', 2: 'd-2', 3: 'd-3', 4: 'd-4'},
      );
      await waitForFirstData(container);

      // Connect PUSHES the cap but starts nothing: a launch never starts
      // transfers on its own, so all four entries are still held.
      expect(_FakeDownloadService.resumedTaskIds, isEmpty);

      await container.read(downloadProvider.notifier).setMaxConcurrent(3);

      expect(_FakeDownloadService.resumedTaskIds, [1, 2, 3]);
      // The held fourth stays held — it is the one entry Up Next lists.
      final held = container.read(downloadProvider).value!;
      expect(taskById(held, 4)!.status, proto.DownloadStatus.PAUSED);
      // The resumed three show as running on the optimistic write, and the
      // refresh confirms it (the fake flips the status to Downloading).
      for (final id in [1, 2, 3]) {
        expect(taskById(held, id)!.status, proto.DownloadStatus.DOWNLOADING);
      }
      await Future<void>.delayed(const Duration(seconds: 4));
      final refreshed = container.read(downloadProvider).value!;
      for (final id in [1, 2, 3]) {
        expect(
          taskById(refreshed, id)!.status,
          proto.DownloadStatus.DOWNLOADING,
        );
      }
      expect(_FakeDownloadService.resumedTaskIds, [1, 2, 3]);
    });

    test('a held entry whose detail entry already runs is skipped', () async {
      // One entry, two held entries: only the first can take the slot;
      // the sibling must wait its turn, so the backend's own per-entry
      // rule is never violated from here.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      seedTasks(
        {1: proto.DownloadStatus.DOWNLOADING, 2: proto.DownloadStatus.PAUSED},
        detailUrls: {1: 'd-1', 2: 'd-1'},
      );
      await waitForFirstData(container);

      await container.read(downloadProvider.notifier).setMaxConcurrent(2);

      // One entry running and one free slot, but the free slot belongs to
      // a held entry whose entry is already running.
      expect(_FakeDownloadService.resumedTaskIds, isEmpty);
    });

    test('a full queue resumes nothing', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      // Cap 2 from the start, so the connect re-plan already sees the two
      // slots taken and the held entry simply waits.
      MiruSettings.setSettingSync(SettingKey.downloadConcurrent, '2');
      seedTasks(
        {
          1: proto.DownloadStatus.DOWNLOADING,
          2: proto.DownloadStatus.DOWNLOADING,
          3: proto.DownloadStatus.PAUSED,
        },
        detailUrls: {1: 'd-1', 2: 'd-2', 3: 'd-3'},
      );
      await waitForFirstData(container);

      await container.read(downloadProvider.notifier).setMaxConcurrent(2);

      expect(_FakeDownloadService.resumedTaskIds, isEmpty);
      expect(
        taskById(container.read(downloadProvider).value!, 3)!.status,
        proto.DownloadStatus.PAUSED,
      );
    });
  });

  group('connect re-plan', () {
    test('connecting starts nothing', () async {
      // A launch must never start transfers on its own: the held queue
      // stays held — the user starts it with a cap change or a row's play.
      //
      // The connect does NOT push the cap any more: the push was not a
      // neutral write (the backend's SetMaxConcurrent ends in
      // scheduleDownloads()), so pushing it on connect PROMOTED the waiting
      // tasks and the app began downloading on launch. The backend loads
      // its own persisted cap on Init, and the slider pushes the app's
      // value on every change, so the two stores agree again the moment
      // the user touches the setting.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      seedTasks(
        {
          1: proto.DownloadStatus.PAUSED,
          2: proto.DownloadStatus.PAUSED,
          3: proto.DownloadStatus.PAUSED,
        },
        detailUrls: {1: 'd-1', 2: 'd-2', 3: 'd-3'},
      );

      // Reading the provider for the first time IS the connect: _init runs
      // on the first build and its work is async, so wait for it.
      final subscription = container.listen(downloadProvider, (_, _) {});
      for (var i = 0; i < 60; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      subscription.close();
      // Nothing ran, and nothing was pushed.
      expect(_FakeDownloadService.concurrentRequests, isEmpty);
      expect(_FakeDownloadService.pausedTaskIds, isEmpty);
      expect(_FakeDownloadService.resumedTaskIds, isEmpty);
    });
  });
}
