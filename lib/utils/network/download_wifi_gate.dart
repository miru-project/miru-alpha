import 'package:collection/collection.dart';

import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Reads the stored download network policy. Unknown/stale values fall back
/// to `wifiOnly` — the conservative policy a fresh install gets.
DownloadNetworkPolicy downloadNetworkPolicy() {
  final raw = MiruSettings.getSettingSync<String>(
    SettingKey.downloadNetworkPolicy,
  );
  return DownloadNetworkPolicy.values
          .where((p) => p.name == raw)
          .firstOrNull ??
      DownloadNetworkPolicy.wifiOnly;
}

/// True when a NEW download must not start right now: the device's current
/// interfaces do not satisfy the stored policy. `both` is satisfied by any
/// live interface; `wifiOnly` holds ONLY when the device is mobile-only.
Future<bool> downloadNetworkBlocked() async {
  final policy = downloadNetworkPolicy();
  if (policy == DownloadNetworkPolicy.both) return false;
  final type = await NetworkWatcher.current();
  final blocked = !NetworkWatcher.allowedBy(type, policy);
  if (blocked) {
    logger.info('Download refused: policy is ${policy.name} and the device '
        'is on ${type.name}');
  }
  return blocked;
}
