import 'dart:io';

import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:path/path.dart' as p;

/// One connectable endpoint candidate for the gRPC channel.
class GrpcEndpoint {
  const GrpcEndpoint(this.target, this.via);
  /// The channel host: a UDS InternetAddress or the TCP host string.
  final Object target;
  /// 'uds' or 'tcp' — what [target] rides on.
  final String via;

  @override
  String toString() => target is InternetAddress
      ? (target as InternetAddress).address
      : '$target';
}

class MiruGrpcClient {
  static ClientChannel? _channel;

  static MiruCoreServiceClient? _coreClient;
  static AppSettingServiceClient? _appSettingClient;
  static ExtensionServiceClient? _extensionClient;
  static RepoServiceClient? _repoClient;
  static DownloadServiceClient? _downloadClient;
  static DbServiceClient? _dbClient;
  static NetworkServiceClient? _networkClient;
  static EventServiceClient? _eventClient;

  /// How the current channel actually reached the backend: "uds" (a
  /// filesystem or abstract socket) or "tcp" (localhost fallback), plus
  /// "-fallback" when the first-priority candidate failed and the other
  /// transport answered. Logged when the connection gate confirms; surfaced
  /// in the network settings pane.
  static String connectedVia = '';

  /// The gRPC port: gRPCPort when set, else HTTP port + 1 (the historical
  /// convention the Go side still applies defensively). Port is ignored on
  /// UDS transports — the address carries everything.
  static int _grpcPort() {
    final configured = int.tryParse(Core.grpcPort ?? '');
    if (configured != null && configured > 0) return configured;
    return int.parse(Core.port) + 1;
  }

  static ClientChannel get channel {
    if (_channel == null) {
      _init();
    }
    return _channel!;
  }

  /// The filesystem-socket path for [base], mirroring the Go backend's
  /// resolution: an absolute base is used as-is; a relative one lands in
  /// the app-support dir (where config.json lives — the same directory the
  /// Go side derives from the extension path's parent). Without this the
  /// relative check ran against the process CWD (on Android '/') and never
  /// found the socket, silently degrading to TCP.
  static String _unixSocketPath(String base, {required String suffix}) {
    final name = base.endsWith(suffix) ? base : '$base$suffix';
    if (name.startsWith('/')) return name;
    final configDir = Directory(p.dirname(Core.configLoc));
    return p.join(configDir.path, name);
  }

  /// DIAGNOSTIC (temporary): dials the UDS candidates directly with
  /// dart:io and logs the raw errno. grpc swallows the precise error, so a
  /// refused abstract socket is indistinguishable from "not booted yet"
  /// through the channel alone. Call from the connection gate's first
  /// failure; remove once the Android UDS question is settled.
  static Future<void> probeRawUds() async {
    if (!(Platform.isLinux || Platform.isAndroid)) return;
    final base = Core.udsBase;
    for (final name in [
      '@$base-grpc',
      _unixSocketPath(base, suffix: '.grpc'),
    ]) {
      try {
        final s = await Socket.connect(
          InternetAddress(name, type: InternetAddressType.unix),
          0,
          timeout: const Duration(seconds: 2),
        );
        logger.info('UDSPROBE $name -> CONNECTED');
        s.destroy();
      } catch (e) {
        logger.warning('UDSPROBE $name -> $e');
      }
    }
  }

  static void _init() {
    if (testHost != null || testPort != null) {
      _channel = ClientChannel(
        testHost!,
        port: testPort!,
        options: const ChannelOptions(
          credentials: ChannelCredentials.insecure(),
        ),
      );
      connectedVia = 'tcp';
      return;
    }
    // Ordered candidates, first = preferred (config transportPriority, UDS
    // by default). The backend binds BOTH endpoint shapes, so a failed
    // first choice is re-tried against the other transport by
    // [rebuildOnTcpFallback] through the connection gate — no config edit
    // involved. grpc-dart accepts an InternetAddress of type unix as the
    // channel host — UDS support shipped in grpc 2.8.
    final candidates = _endpointCandidates();
    final first = candidates.first;
    connectedVia = first.via;
    logger.info(
      'miruCore gRPC target: ${first.via} $first '
      '(candidates: ${candidates.map((c) => '${c.via}:$c').join(', ')})',
    );
    _channel = ClientChannel(
      first.target,
      port: _grpcPort(),
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
  }

  /// The endpoint candidates in priority order. The config's
  /// `transportPriority` ("uds" default | "tcp") sets the order; a candidate
  /// is included only when its endpoint could exist: UDS shapes are
  /// Linux/Android only (matching the backend's `udsSupported` gate), and a
  /// filesystem socket additionally requires the socket file (the abstract
  /// namespace has no file to check).
  static List<GrpcEndpoint> _endpointCandidates() {
    final udsPlatform = Platform.isLinux || Platform.isAndroid;
    final base = Core.udsBase;

    final uds = <GrpcEndpoint>[];
    if (udsPlatform) {
      switch (Core.transport) {
        case 'abstract':
          uds.add(
            GrpcEndpoint(
              InternetAddress('@$base-grpc', type: InternetAddressType.unix),
              'uds',
            ),
          );
        case 'unix':
          final path = _unixSocketPath(base, suffix: '.grpc');
          if (File(path).existsSync()) {
            uds.add(
              GrpcEndpoint(
                InternetAddress(path, type: InternetAddressType.unix),
                'uds',
              ),
            );
          }
      }
    }

    final tcp = GrpcEndpoint(Core.host, 'tcp');
    final udsFirst = Core.transportPriority != 'tcp';
    return udsFirst ? [if (uds.isNotEmpty) uds.first, tcp] : [tcp, ...uds];
  }

  /// Drops the channel after a failed connect on the first-priority
  /// candidate so the next access targets the OTHER transport (the backend
  /// binds both). Called by the connection gate when an RPC errors while
  /// still on the first choice.
  ///
  /// NOT sticky on "the server isn't up yet": the gate calls this from the
  /// very first helloMiru failure, which is almost always the core isolate
  /// still booting (loadMiruCore starts AFTER the first probe). A sticky
  /// fallback would lock the client to TCP for the whole session even when
  /// the UDS endpoint is fine — the exact "why is it always tcp" report.
  /// Instead the alternate transport is attempted for a bounded window;
  /// once the server has answered ANY transport (or the window lapses with
  /// still nothing), the next gate cycle re-resolves from the config
  /// priority, giving UDS another chance every time the backend returns.
  static int _fallbackRoundsLeft = 0;
  static const _fallbackMaxRounds = 30; // 30 * ~1s gate retry ≈ 30s

  /// Which candidate the fallback channel currently targets; toggled each
  /// round so BOTH transports get re-tried while the server is down. The
  /// first version always rebuilt to candidates.last — i.e. TCP every
  /// round — so UDS was tried once and the session was stuck on TCP even
  /// after the server bound the socket.
  static int _fallbackIndex = 0;

  static void rebuildOnTcpFallback() {
    if (_fallbackRoundsLeft > 0) {
      _fallbackRoundsLeft--;
    } else if (connectedVia.isEmpty || !connectedVia.contains('fallback')) {
      _fallbackRoundsLeft = _fallbackMaxRounds;
    }
    final candidates = _endpointCandidates();
    if (candidates.length < 2) return;
    _fallbackIndex = (_fallbackIndex + 1) % candidates.length;
    final next = candidates[_fallbackIndex];
    if (connectedVia != '${next.via}-fallback') {
      logger.warning(
        'miruCore gRPC $connectedVia connect failed — '
        'trying ${next.via} ($_fallbackRoundsLeft rounds left; '
        'the server may simply not be up yet)',
      );
    }
    connectedVia = '${next.via}-fallback';
    _channel = ClientChannel(
      next.target,
      port: _grpcPort(),
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    // The cached per-service clients hold the old channel; force a rebuild.
    _coreClient = null;
    _appSettingClient = null;
    _extensionClient = null;
    _repoClient = null;
    _downloadClient = null;
    _dbClient = null;
    _networkClient = null;
    _eventClient = null;
  }

  /// Test seam: when set, the channel connects to this host/port instead of
  /// the miru-core process. Tests point it at an in-process fake gRPC server.
  ///
  /// Used only by tests — production code never touches it.
  static String? testHost;
  static int? testPort;

  /// Test seam: swaps the extension and download clients for fakes. The
  /// getters above read these fields, so a swap affects every caller until
  /// [restoreClientsForTest] clears it.
  ///
  /// Used only by tests — production code never touches it.
  static void overrideClientsForTest({
    ExtensionServiceClient? extension,
    DownloadServiceClient? download,
  }) {
    _extensionClient = extension;
    _downloadClient = download;
  }

  /// Restores the real clients (clears any [overrideClientsForTest] swap).
  static void restoreClientsForTest() {
    _extensionClient = null;
    _downloadClient = null;
  }

  /// Test seam: drops the cached channel and clients so a later access
  /// rebuilds them against the current [testHost]/[testPort].
  static void resetForTest() {
    _channel = null;
    _coreClient = null;
    _appSettingClient = null;
    _extensionClient = null;
    _repoClient = null;
    _downloadClient = null;
    _dbClient = null;
    _networkClient = null;
    _eventClient = null;
    connectedVia = '';
    _fallbackRoundsLeft = 0;
  }

  static MiruCoreServiceClient get coreClient =>
      _coreClient ??= MiruCoreServiceClient(channel);
  static AppSettingServiceClient get appSettingClient =>
      _appSettingClient ??= AppSettingServiceClient(channel);
  static ExtensionServiceClient get extensionClient =>
      _extensionClient ??= ExtensionServiceClient(channel);
  static DownloadServiceClient get downloadClient =>
      _downloadClient ??= DownloadServiceClient(channel);
  static RepoServiceClient get repoClient =>
      _repoClient ??= RepoServiceClient(channel);
  static DbServiceClient get dbClient => _dbClient ??= DbServiceClient(channel);
  static NetworkServiceClient get networkClient =>
      _networkClient ??= NetworkServiceClient(channel);
  static EventServiceClient get eventClient =>
      _eventClient ??= EventServiceClient(channel);

  // For backward compatibility during refactoring
  static MiruCoreServiceClient get client => coreClient;
}
