import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:path/path.dart' as p;

void main() {
  final originalConfigLoc = Core.configLoc;
  final originalConfigData = Core.configData;

  void writeConfig(Map<String, String> fields) {
    Core.configLoc = p.join('/tmp/miru-core-endpoints', 'config.json');
    Core.configData = fields;
  }

  setUp(() {
    writeConfig({
      'address': '127.0.0.1',
      'port': '3000',
      'gRPCPort': '3001',
      'transport': 'tcp',
    });
  });

  tearDown(() {
    Core.configLoc = originalConfigLoc;
    Core.configData = originalConfigData;
  });

  group('miru core endpoint addresses', () {
    test('the TCP pair resolves from the config ports', () {
      expect(Core.httpAddress, 'http://127.0.0.1:3000');
      expect(Core.grpcAddress, '127.0.0.1:3001');
    });

    test('an empty gRPC port falls back to the HTTP port + 1', () {
      Core.configData = {
        'address': '127.0.0.1',
        'port': '3000',
        'gRPCPort': '',
        'transport': 'tcp',
      };
      expect(Core.grpcAddress, '127.0.0.1:3001');
      Core.configData = {
        'address': '127.0.0.1',
        'port': '3010',
        'gRPCPort': '',
        'transport': 'tcp',
      };
      expect(Core.grpcAddress, '127.0.0.1:3011');
    });

    test('the UDS socket paths land beside the config file', () {
      // The dial path the gRPC client uses and the settings mode label
      // must derive from the same resolver.
      expect(
        Core.udsSocketPath('.grpc'),
        p.join('/tmp/miru-core-endpoints', 'miru.sock.grpc'),
      );
      expect(
        Core.udsSocketPath('.http'),
        p.join('/tmp/miru-core-endpoints', 'miru.sock.http'),
      );
    });
  });
}
