// The download guardrail's decision layer: which interfaces satisfy a
// network policy, and the line the hub's guardrail strip reads in each
// state. Pure logic — the strip renders whatever these return, so the two
// states it can show are pinned here.
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

Future<void> main() async {
  // The i18n extension reads the navigator key, which needs a live binding,
  // and warmUp loads the English table the strings resolve through.
  // seedDefaults seeds the settings cache: the released guardrail line now
  // names the STORED policy, so the store must hold one to read.
  TestWidgetsFlutterBinding.ensureInitialized();
  await I18nStatic.warmUp();
  MiruSettings.seedDefaults();

  group('NetworkWatcher.allowedBy', () {
    test('wifi only is satisfied by wifi and never by mobile', () {
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.wifi,
          DownloadNetworkPolicy.wifiOnly,
        ),
        isTrue,
      );
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.mobile,
          DownloadNetworkPolicy.wifiOnly,
        ),
        isFalse,
      );
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.none,
          DownloadNetworkPolicy.wifiOnly,
        ),
        isFalse,
      );
    });

    test('mobile only is satisfied by mobile and never by wifi', () {
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.mobile,
          DownloadNetworkPolicy.mobileOnly,
        ),
        isTrue,
      );
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.wifi,
          DownloadNetworkPolicy.mobileOnly,
        ),
        isFalse,
      );
    });

    test('both is satisfied by either live interface, not by none', () {
      expect(
        NetworkWatcher.allowedBy(NetworkType.wifi, DownloadNetworkPolicy.both),
        isTrue,
      );
      expect(
        NetworkWatcher.allowedBy(
          NetworkType.mobile,
          DownloadNetworkPolicy.both,
        ),
        isTrue,
      );
      expect(
        NetworkWatcher.allowedBy(NetworkType.none, DownloadNetworkPolicy.both),
        isFalse,
      );
    });

    test('a policy flip alone can close the gate on the same device', () {
      // Mobile data: wifi-only holds, both runs. This is the state the
      // strip has to follow when the setting changes with no network event.
      const device = NetworkType.mobile;
      expect(
        NetworkWatcher.allowedBy(device, DownloadNetworkPolicy.wifiOnly),
        isFalse,
      );
      expect(
        NetworkWatcher.allowedBy(device, DownloadNetworkPolicy.both),
        isTrue,
      );
    });
  });

  group('guardrailSummaryFor', () {
    test('a held queue names the policy and says it is unavailable', () {
      final summary = guardrailSummaryFor(
        42,
        waitingForNetwork: true,
        policy: DownloadNetworkPolicy.wifiOnly,
      );
      expect(summary, contains('Wi-Fi only'));
      expect(summary, isNot(contains('queued')));
    });

    test('a released queue counts what is waiting', () {
      final summary = guardrailSummaryFor(
        42,
        waitingForNetwork: false,
        grouped: '42',
      );
      expect(summary, contains('42'));
    });

    test('a released queue falls back to the stored policy', () {
      // No explicit policy: the stored setting speaks (the store is seeded
      // in setUpAll, so this names the default policy).
      MiruSettings.setSettingSync(
        SettingKey.downloadNetworkPolicy,
        DownloadNetworkPolicy.both.name,
      );
      final summary = guardrailSummaryFor(42, waitingForNetwork: false);
      expect(summary, contains('Wi-Fi & mobile data'));
      expect(summary, contains('42'));
    });

    test('a released queue names the ACTIVE policy, not wifi-only', () {
      // The reported bug: flipping the sheet's switch off (policy -> both)
      // left the strip reading "Wi-Fi only" while the queue ran.
      final summary = guardrailSummaryFor(
        42,
        waitingForNetwork: false,
        policy: DownloadNetworkPolicy.both,
        grouped: '42',
      );
      expect(summary, contains('Wi-Fi & mobile data'));
      expect(summary, isNot(contains('Wi-Fi only')));
    });

    test('the released line follows every policy name', () {
      for (final (policy, label) in const [
        (DownloadNetworkPolicy.wifiOnly, 'Wi-Fi only'),
        (DownloadNetworkPolicy.mobileOnly, 'Mobile data only'),
        (DownloadNetworkPolicy.both, 'Wi-Fi & mobile data'),
      ]) {
        final summary = guardrailSummaryFor(
          1,
          waitingForNetwork: false,
          policy: policy,
        );
        expect(summary, contains(label), reason: '$policy renders its name');
      }
    });
  });
}
