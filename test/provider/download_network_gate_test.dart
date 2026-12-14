// The download guardrail's live half: flipping the network policy setting
// must re-evaluate the hold even though the device's interfaces did not
// change. Regression for the strip staying "normal" (pure decoration) after
// the Wi-Fi-only setting was switched on while the device was on mobile.
//
// The provider runs against an in-process gRPC fake (the repo's established
// download-test pattern) with connectivity_plus's method channel mocked to
// report a mobile-only device.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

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

/// Records the network type the channel last reported so the mock can be
/// flipped mid-test.
String _connectivityResult = 'mobile';

class _FakeDownloadService extends DownloadServiceBase {
  /// Task ids the client asked to pause — the safeguard's observable act.
  final List<int> paused = [];

  /// Task ids the client asked to resume.
  final List<int> resumed = [];

  @override
  Future<proto.GetDownloadStatusResponse> getDownloadStatus(
    ServiceCall call,
    proto.GetDownloadStatusRequest request,
  ) => Future.value(
    proto.GetDownloadStatusResponse()
      ..downloadStatus[1] = (proto.DownloadProgress()
        ..taskId = 1
        ..title = 'Run A'
        ..package = 'test.pkg'
        ..status = proto.DownloadStatus.DOWNLOADING
        ..detailUrl = 'd-1')
      ..downloadStatus[2] = (proto.DownloadProgress()
        ..taskId = 2
        ..title = 'Run B'
        ..package = 'test.pkg'
        ..status = proto.DownloadStatus.PAUSED
        ..detailUrl = 'd-2'),
  );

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
  Future<proto.ResumeDownloadResponse> resumeDownload(
    ServiceCall call,
    proto.ResumeDownloadRequest request,
  ) {
    resumed.add(request.taskId);
    return Future.value(proto.ResumeDownloadResponse());
  }

  @override
  Future<proto.PauseDownloadResponse> pauseDownload(
    ServiceCall call,
    proto.PauseDownloadRequest request,
  ) {
    paused.add(request.taskId);
    return Future.value(proto.PauseDownloadResponse());
  }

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

late _FakeDownloadService _fake;

void main() {
  setUpAll(() async {
    MiruSettings.seedDefaultsForTest();
    final tmp = await Directory.systemTemp.createTemp('miru_gate_test');
    addTearDown(() => tmp.delete(recursive: true));
    PathProviderPlatform.instance = _FakePathProvider({
      'docs': tmp.path,
      'temp': tmp.path,
      'support': tmp.path,
      'downloads': tmp.path,
    });
    await MiruDirectory.ensureInitialized();
    _fake = _FakeDownloadService();
    final server = Server.create(services: [_fake]);
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
    // The channel outlives the fake server otherwise: grpc-dart keeps its
    // connections for the idle timeout (~5 min), stalling the test process.
    addTearDown(MiruGrpcClient.channel.shutdown);
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async {
            // connectivity_plus's MethodChannelConnectivity calls 'check'.
            if (call.method == 'check') return [_connectivityResult];
            return null;
          },
        );
    // The event channel (…/connectivity_status) keeps its REAL handler: an
    // EventChannel registers a message handler on subscribe, and a mock on
    // the same name would swallow the envelopes the test pushes into it.
    // Its 'listen' call replies null in tests, which is all it needs.
  });

  setUp(() {
    // The fake service is shared across the file; each test measures its own
    // act, so the recorders start empty.
    _fake.paused.clear();
    _fake.resumed.clear();
    _connectivityResult = 'mobile';
    // The app's default policy is wifiOnly; a mobile-only device then HOLDS.
    MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'wifiOnly');
  });

  /// Reads the provider until its first data lands (the notifier dials the
  /// fake server asynchronously on build).
  Future<bool> waitingForNetwork(ProviderContainer container) async {
    final subscription = container.listen(
      downloadProvider,
      (_, _) {},
      fireImmediately: true,
    );
    for (var i = 0; i < 60; i++) {
      final waiting = container.read(downloadProvider).value?.waitingForNetwork;
      if (waiting != null) {
        subscription.close();
        return waiting;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    subscription.close();
    fail('download state never landed');
  }

  test(
    'the policy setting flip re-evaluates the hold with no network event',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Startup on mobile data under wifi-only: the hold must be live from the
      // first state, not waiting for a connectivity event.
      expect(await waitingForNetwork(container), isTrue);

      // The reported bug: switching the policy alone left the strip stale.
      MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'both');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        container.read(downloadProvider).value!.waitingForNetwork,
        isFalse,
      );

      // And back: the hold returns when wifi-only is restored.
      MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, 'wifiOnly');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(container.read(downloadProvider).value!.waitingForNetwork, isTrue);
    },
  );

  test('a connectivity event still re-evaluates the hold', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(await waitingForNetwork(container), isTrue);
    // wifi-only is satisfied by wifi: switching the device to wifi releases
    // the hold through the network stream alone.
    _connectivityResult = 'wifi';
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          // The event channel's own name — not the method channel's.
          'dev.fluttercommunity.plus/connectivity_status',
          const StandardMethodCodec().encodeSuccessEnvelope(['wifi']),
          (_) {},
        );
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(container.read(downloadProvider).value!.waitingForNetwork, isFalse);
  });

  test('a launch on an ALLOWED network starts nothing', () async {
    // The launch must come back held: the gate evaluates the policy on
    // every connect, and a release that filled the slots unconditionally
    // started the queue the user had left waiting — the app began
    // downloading on its own.
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Startup on wifi under wifi-only: the hold is OFF, so there is
    // nothing to release — and nothing may start.
    _connectivityResult = 'wifi';
    expect(await waitingForNetwork(container), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 300));

    // The waiting entry (task 2, PAUSED) was NOT resumed.
    expect(_fake.resumed, isEmpty);
  });

  test('walking out of wifi STOPS the running transfers', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Startup on wifi under wifi-only: the hold is off and the task runs.
    _connectivityResult = 'wifi';
    expect(await waitingForNetwork(container), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // ignore: avoid_print
    print('paused after wifi: ${_fake.paused}');

    // The user walks out of wifi: the running transfer must be STOPPED, not
    // merely flagged — the safeguard fires on the connectivity event with no
    // settings change involved.
    _connectivityResult = 'mobile';
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'dev.fluttercommunity.plus/connectivity_status',
          const StandardMethodCodec().encodeSuccessEnvelope(['mobile']),
          (_) {},
        );
    for (var i = 0; i < 20; i++) {
      if (container.read(downloadProvider).value?.waitingForNetwork ?? false) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(container.read(downloadProvider).value!.waitingForNetwork, isTrue);
    expect(_fake.paused, [1]);
  });

  test('coming back to wifi REFILLS the freed slots', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Mobile under wifi-only: the hold parks the running transfer.
    _connectivityResult = 'mobile';
    expect(await waitingForNetwork(container), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('paused on mobile: ${_fake.paused}');

    // Back on wifi: the held work takes the free slots again.
    _connectivityResult = 'wifi';
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'dev.fluttercommunity.plus/connectivity_status',
          const StandardMethodCodec().encodeSuccessEnvelope(['wifi']),
          (_) {},
        );
    for (var i = 0; i < 20; i++) {
      if (!(container.read(downloadProvider).value?.waitingForNetwork ??
          true)) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(container.read(downloadProvider).value!.waitingForNetwork, isFalse);
    expect(_fake.resumed, isNotEmpty);
  });
}
