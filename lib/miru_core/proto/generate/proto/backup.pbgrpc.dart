// This is a generated file - do not edit.
//
// Generated from proto/backup.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'backup.pb.dart' as $0;

export 'backup.pb.dart';

@$pb.GrpcServiceName('miru.BackupService')
class BackupServiceClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  BackupServiceClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.CreateBackupResponse> createBackup(
    $0.CreateBackupRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$createBackup, request, options: options);
  }

  $grpc.ResponseFuture<$0.InspectBackupResponse> inspectBackup(
    $0.InspectBackupRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$inspectBackup, request, options: options);
  }

  $grpc.ResponseFuture<$0.RestoreBackupResponse> restoreBackup(
    $0.RestoreBackupRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$restoreBackup, request, options: options);
  }

  // method descriptors

  static final _$createBackup =
      $grpc.ClientMethod<$0.CreateBackupRequest, $0.CreateBackupResponse>(
          '/miru.BackupService/CreateBackup',
          ($0.CreateBackupRequest value) => value.writeToBuffer(),
          $0.CreateBackupResponse.fromBuffer);
  static final _$inspectBackup =
      $grpc.ClientMethod<$0.InspectBackupRequest, $0.InspectBackupResponse>(
          '/miru.BackupService/InspectBackup',
          ($0.InspectBackupRequest value) => value.writeToBuffer(),
          $0.InspectBackupResponse.fromBuffer);
  static final _$restoreBackup =
      $grpc.ClientMethod<$0.RestoreBackupRequest, $0.RestoreBackupResponse>(
          '/miru.BackupService/RestoreBackup',
          ($0.RestoreBackupRequest value) => value.writeToBuffer(),
          $0.RestoreBackupResponse.fromBuffer);
}

@$pb.GrpcServiceName('miru.BackupService')
abstract class BackupServiceBase extends $grpc.Service {
  $core.String get $name => 'miru.BackupService';

  BackupServiceBase() {
    $addMethod(
        $grpc.ServiceMethod<$0.CreateBackupRequest, $0.CreateBackupResponse>(
            'CreateBackup',
            createBackup_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.CreateBackupRequest.fromBuffer(value),
            ($0.CreateBackupResponse value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.InspectBackupRequest, $0.InspectBackupResponse>(
            'InspectBackup',
            inspectBackup_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.InspectBackupRequest.fromBuffer(value),
            ($0.InspectBackupResponse value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.RestoreBackupRequest, $0.RestoreBackupResponse>(
            'RestoreBackup',
            restoreBackup_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.RestoreBackupRequest.fromBuffer(value),
            ($0.RestoreBackupResponse value) => value.writeToBuffer()));
  }

  $async.Future<$0.CreateBackupResponse> createBackup_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.CreateBackupRequest> $request) async {
    return createBackup($call, await $request);
  }

  $async.Future<$0.CreateBackupResponse> createBackup(
      $grpc.ServiceCall call, $0.CreateBackupRequest request);

  $async.Future<$0.InspectBackupResponse> inspectBackup_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.InspectBackupRequest> $request) async {
    return inspectBackup($call, await $request);
  }

  $async.Future<$0.InspectBackupResponse> inspectBackup(
      $grpc.ServiceCall call, $0.InspectBackupRequest request);

  $async.Future<$0.RestoreBackupResponse> restoreBackup_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.RestoreBackupRequest> $request) async {
    return restoreBackup($call, await $request);
  }

  $async.Future<$0.RestoreBackupResponse> restoreBackup(
      $grpc.ServiceCall call, $0.RestoreBackupRequest request);
}
