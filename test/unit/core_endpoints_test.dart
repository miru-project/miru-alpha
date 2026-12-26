import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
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

    test('the Android debug app shares no endpoint with the release app', () {
      const dir = '/data/user/0/miru.alpha.debug/app_flutter/miru';
      Core.configLoc = '$dir/config.json';
      final config = <String, dynamic>{
        'address': '127.0.0.1',
        'port': '3000',
        'gRPCPort': '3001',
      };
      expect(Core.separateDebugEndpoints(config), isTrue);
      Core.configData = config;
      expect(Core.httpAddress, 'http://127.0.0.1:3100');
      expect(Core.grpcAddress, '127.0.0.1:3101');
      expect(Core.udsSocketPath('.grpc'), '$dir/miru.sock.grpc');
      expect(Core.separateDebugEndpoints(config), isFalse);
      expect(
        Core.isDebugApp('/data/user/0/miru.alpha/app_flutter/miru/config.json'),
        isFalse,
      );
    });

    test('the abstract socket name carries this process id', () {
      expect(Core.abstractGrpcName, '@miru.sock-$pid-grpc');
    });

    test('the default order is abstract socket, socket file, TCP', () {
      // flutter_test_config points the client at a fake server.
      final testHost = MiruGrpcClient.testHost;
      MiruGrpcClient.testHost = null;
      addTearDown(() => MiruGrpcClient.testHost = testHost);
      final dir = Directory.systemTemp.createTempSync('miru-order');
      addTearDown(() => dir.deleteSync(recursive: true));
      Core.configLoc = p.join(dir.path, 'config.json');
      File(p.join(dir.path, 'miru.sock.grpc')).createSync();
      List<String> order(Map<String, dynamic> config) {
        Core.configData = config;
        return [for (final c in MiruGrpcClient.endpointCandidates()) c.via];
      }

      expect(order({}), ['abstract', 'unix', 'tcp']);
      expect(order({'transport': 'unix'}), ['unix', 'tcp']);

      // Before its own core runs, the app must not take another app's on TCP.
      List<String> own(Map<String, dynamic> config) {
        Core.configData = config;
        return [
          for (final c in MiruGrpcClient.endpointCandidates(ownOnly: true))
            c.via,
        ];
      }

      expect(own({}), ['abstract', 'unix']);
      expect(own({'transportPriority': 'tcp'}), ['abstract', 'unix']);
      expect(own({'transport': 'tcp'}), ['tcp']);
      expect(order({'transport': 'tcp'}), ['tcp']);
      expect(order({'transportPriority': 'tcp'}), ['tcp', 'abstract', 'unix']);
    }, skip: !Platform.isLinux);

    test('an old default transport is upgraded once', () {
      final config = <String, dynamic>{
        'transport': 'unix',
        'transportPriority': 'uds',
      };
      expect(Core.upgradeDefaultTransport(config), isTrue);
      expect(config['transport'], 'abstract');

      config['transport'] = 'unix'; // picked in settings afterwards
      expect(Core.upgradeDefaultTransport(config), isFalse);
      expect(config['transport'], 'unix');
    });

    test('ports the user picked for the debug app are kept', () {
      final config = <String, dynamic>{'port': '4000', 'gRPCPort': '4001'};
      Core.separateDebugEndpoints(config);
      expect(config['port'], '4000');
      expect(config['gRPCPort'], '4001');
    });
  });
}
