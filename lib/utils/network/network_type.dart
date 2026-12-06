import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// The network class a download policy cares about: Wi-Fi (unmetered in the
/// common case) vs mobile data (metered).
enum NetworkType { wifi, mobile, none, unknown }

/// The download network POLICY — which interfaces the pipeline may use.
///
/// Three states, not a bool: a device often holds BOTH a wifi and a mobile
/// interface at once, and "wifi only" must then mean the pipeline still runs
/// (over the wifi path) rather than stopping. [NetworkType.mobile] on the
/// device with a `wifiOnly` policy IS a hold; with `both` it is not.
enum DownloadNetworkPolicy { wifiOnly, mobileOnly, both }

/// One-shot + stream access to the device's network class.
///
/// The download pipeline reads [current] before queuing and before each
/// retry; the guardrail UI watches [stream] to flip its readout live.
class NetworkWatcher {
  NetworkWatcher._();

  static final Connectivity _connectivity = Connectivity();

  /// Maps the plugin's result (a LIST since v6 — a device can hold several
  /// live interfaces) to the policy type. Mobile wins over wifi when both
  /// report: the download will be billed on the metered path.
  static NetworkType _fromResult(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.mobile)) {
      return NetworkType.mobile;
    }
    const wifiSet = {
      ConnectivityResult.wifi,
      ConnectivityResult.ethernet,
    };
    if (results.any(wifiSet.contains)) {
      // Ethernet is grouped with wifi: both are the unmetered class.
      return NetworkType.wifi;
    }
    if (results.contains(ConnectivityResult.none)) return NetworkType.none;
    if (results.contains(ConnectivityResult.vpn)) return NetworkType.unknown;
    return NetworkType.unknown;
  }

  static Future<NetworkType> current() async =>
      _fromResult(await _connectivity.checkConnectivity());

  /// Whether a download may START on the device's CURRENT interfaces under
  /// [policy].
  ///
  /// The device reports a SET of live interfaces (wifi + mobile together is
  /// the normal phone state). The policy is satisfied when ANY allowed
  /// interface is live:
  /// - `wifiOnly`: satisfied by wifi/ethernet, even when mobile is also up —
  ///   the OS routes over the unmetered path and the download uses it;
  /// - `mobileOnly`: satisfied by mobile;
  /// - `both`: satisfied by either.
  static bool allowedBy(NetworkType device, DownloadNetworkPolicy policy) =>
      switch (policy) {
        DownloadNetworkPolicy.wifiOnly => device == NetworkType.wifi,
        DownloadNetworkPolicy.mobileOnly => device == NetworkType.mobile,
        DownloadNetworkPolicy.both =>
          device == NetworkType.wifi || device == NetworkType.mobile,
      };

  static Stream<NetworkType> get stream =>
      _connectivity.onConnectivityChanged.map(_fromResult);
}
