import 'dart:async';

import 'package:miru_alpha/miru_core/grpc_client.dart';

/// Runs around every test file. By default the gRPC client dials the app's
/// own socket: with Miru open, a test that saves a setting would save it for
/// real. A closed port instead; tests with a fake server set their own.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  MiruGrpcClient.testHost = '127.0.0.1';
  MiruGrpcClient.testPort = 1;
  await testMain();
}
