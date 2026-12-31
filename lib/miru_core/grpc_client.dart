import 'dart:async';
import 'dart:io';

import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart';
import 'package:miru_alpha/utils/core/log.dart';

/// One connectable endpoint candidate for the gRPC channel.
class GrpcEndpoint {
  const GrpcEndpoint(this.target, this.via);

  /// The channel host: a UDS InternetAddress or the TCP host string.
  final Object target;

  /// 'abstract', 'unix' or 'tcp' — what [target] rides on.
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
  static BackupServiceClient? _backupClient;

  /// What the current channel rides on: "abstract", "unix" (socket file) or
  /// "tcp". Logged once connected; shown in the network settings.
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

  /// DIAGNOSTIC (temporary): dials the UDS candidates directly with
  /// dart:io and logs the raw errno. grpc swallows the precise error, so a
  /// refused abstract socket is indistinguishable from "not booted yet"
  /// through the channel alone. Call from the connection gate's first
  /// failure; remove once the Android UDS question is settled.
  static Future<void> probeRawUds() async {
    if (!(Platform.isLinux || Platform.isAndroid)) return;
    for (final name in [Core.abstractGrpcName, Core.udsSocketPath('.grpc')]) {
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
    _open(endpointCandidates(ownOnly: true).first);
  }

  /// The endpoints in the order they are tried: abstract socket, file socket,
  /// TCP, starting at the configured transport. `transportPriority: tcp`
  /// moves TCP to the front. The socket file is listed only when it exists.
  ///
  /// [ownOnly] leaves TCP out when there are sockets: a socket belongs to this
  /// process or data dir, but any Miru app on the device can hold the port.
  static List<GrpcEndpoint> endpointCandidates({bool ownOnly = false}) {
    if (testHost != null) return [GrpcEndpoint(testHost!, 'tcp')];
    final transport = Core.transport;
    GrpcEndpoint socket(String address, String via) => GrpcEndpoint(
      InternetAddress(address, type: InternetAddressType.unix),
      via,
    );
    final file = Core.udsSocketPath('.grpc');
    final sockets = [
      if (transport == 'abstract') socket(Core.abstractGrpcName, 'abstract'),
      if (transport != 'tcp' &&
          FileSystemEntity.typeSync(file) != FileSystemEntityType.notFound)
        socket(file, 'unix'),
    ];
    if (ownOnly && sockets.isNotEmpty) return sockets;
    final tcp = GrpcEndpoint(Core.host, 'tcp');
    return Core.transportPriority == 'tcp'
        ? [tcp, ...sockets]
        : [...sockets, tcp];
  }

  static void _open(GrpcEndpoint endpoint) {
    connectedVia = endpoint.via;
    _channel = ClientChannel(
      endpoint.target,
      port: testPort ?? _grpcPort(),
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
  }

  /// Points the channel at candidate [index]. Returns false when there is no
  /// such candidate.
  static bool useEndpoint(int index, {bool ownOnly = false}) {
    final candidates = endpointCandidates(ownOnly: ownOnly);
    if (index >= candidates.length) return false;
    final previous = _channel;
    _open(candidates[index]);
    if (previous != null) unawaited(previous.shutdown());
    // The cached per-service clients hold the old channel; force a rebuild.
    _coreClient = null;
    _appSettingClient = null;
    _extensionClient = null;
    _repoClient = null;
    _downloadClient = null;
    _dbClient = null;
    _networkClient = null;
    _eventClient = null;
    _backupClient = null;
    return true;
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
    _backupClient = null;
    connectedVia = '';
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
  static BackupServiceClient get backupClient =>
      _backupClient ??= BackupServiceClient(channel);

  // For backward compatibility during refactoring
  static MiruCoreServiceClient get client => coreClient;
}
