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
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'download_fakes.dart';

/// Records the network type the channel last reported so the mock can be
/// flipped mid-test.
String _connectivityResult = 'mobile';

void main() {
  setUpAll(() async {
    MiruSettings.seedDefaultsForTest();
    final tmp = await Directory.systemTemp.createTemp('miru_gate_test');
    addTearDown(() => tmp.delete(recursive: true));
    PathProviderPlatform.instance = FakePathProvider({
      'docs': tmp.path,
      'temp': tmp.path,
      'support': tmp.path,
      'downloads': tmp.path,
    });
    await MiruDirectory.ensureInitialized();
    final server = Server.create(services: [FakeDownloadService()]);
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
    // The fixed two-task fixture: one running, one held. reset() also clears
    // the request recorders each test measures.
    FakeDownloadService.reset();
    FakeDownloadService.seedRow(
      1,
      title: 'Run A',
      status: proto.DownloadStatus.DOWNLOADING,
      detailUrl: 'd-1',
    );
    FakeDownloadService.seedRow(
      2,
      title: 'Run B',
      status: proto.DownloadStatus.PAUSED,
      detailUrl: 'd-2',
    );
    FakeDownloadService.autoPromote = false;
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
    expect(FakeDownloadService.resumedTaskIds, isEmpty);
  });

  test('walking out of wifi STOPS the running transfers', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Startup on wifi under wifi-only: the hold is off and the task runs.
    _connectivityResult = 'wifi';
    expect(await waitingForNetwork(container), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // ignore: avoid_print
    print('paused after wifi: ${FakeDownloadService.pausedTaskIds}');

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
    expect(FakeDownloadService.pausedTaskIds, [1]);
  });

  test('coming back to wifi REFILLS the freed slots', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Mobile under wifi-only: the hold parks the running transfer.
    _connectivityResult = 'mobile';
    expect(await waitingForNetwork(container), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('paused on mobile: ${FakeDownloadService.pausedTaskIds}');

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
    expect(FakeDownloadService.resumedTaskIds, isNotEmpty);
  });
}
