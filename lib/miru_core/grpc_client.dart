import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart';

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

  static ClientChannel get channel {
    if (_channel == null) {
      _init();
    }
    return _channel!;
  }

  static void _init() {
    _channel = ClientChannel(
      testHost ?? Core.host,
      port: testPort ?? int.parse(Core.port) + 1,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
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
