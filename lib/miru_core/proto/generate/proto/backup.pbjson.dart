// This is a generated file - do not edit.
//
// Generated from proto/backup.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use backupInfoDescriptor instead')
const BackupInfo$json = {
  '1': 'BackupInfo',
  '2': [
    {'1': 'created_at', '3': 1, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'favorites', '3': 2, '4': 1, '5': 5, '10': 'favorites'},
    {'1': 'groups', '3': 3, '4': 1, '5': 5, '10': 'groups'},
    {'1': 'history', '3': 4, '4': 1, '5': 5, '10': 'history'},
    {'1': 'trackers', '3': 5, '4': 1, '5': 5, '10': 'trackers'},
    {'1': 'repos', '3': 6, '4': 1, '5': 5, '10': 'repos'},
    {'1': 'settings', '3': 7, '4': 1, '5': 5, '10': 'settings'},
    {'1': 'has_logins', '3': 8, '4': 1, '5': 8, '10': 'hasLogins'},
    {'1': 'packages', '3': 9, '4': 3, '5': 9, '10': 'packages'},
  ],
};

/// Descriptor for `BackupInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List backupInfoDescriptor = $convert.base64Decode(
    'CgpCYWNrdXBJbmZvEh0KCmNyZWF0ZWRfYXQYASABKANSCWNyZWF0ZWRBdBIcCglmYXZvcml0ZX'
    'MYAiABKAVSCWZhdm9yaXRlcxIWCgZncm91cHMYAyABKAVSBmdyb3VwcxIYCgdoaXN0b3J5GAQg'
    'ASgFUgdoaXN0b3J5EhoKCHRyYWNrZXJzGAUgASgFUgh0cmFja2VycxIUCgVyZXBvcxgGIAEoBV'
    'IFcmVwb3MSGgoIc2V0dGluZ3MYByABKAVSCHNldHRpbmdzEh0KCmhhc19sb2dpbnMYCCABKAhS'
    'CWhhc0xvZ2lucxIaCghwYWNrYWdlcxgJIAMoCVIIcGFja2FnZXM=');

@$core.Deprecated('Use createBackupRequestDescriptor instead')
const CreateBackupRequest$json = {
  '1': 'CreateBackupRequest',
  '2': [
    {'1': 'setting_keys', '3': 1, '4': 3, '5': 9, '10': 'settingKeys'},
    {'1': 'include_logins', '3': 2, '4': 1, '5': 8, '10': 'includeLogins'},
  ],
};

/// Descriptor for `CreateBackupRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createBackupRequestDescriptor = $convert.base64Decode(
    'ChNDcmVhdGVCYWNrdXBSZXF1ZXN0EiEKDHNldHRpbmdfa2V5cxgBIAMoCVILc2V0dGluZ0tleX'
    'MSJQoOaW5jbHVkZV9sb2dpbnMYAiABKAhSDWluY2x1ZGVMb2dpbnM=');

@$core.Deprecated('Use createBackupResponseDescriptor instead')
const CreateBackupResponse$json = {
  '1': 'CreateBackupResponse',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {
      '1': 'info',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.miru.BackupInfo',
      '10': 'info'
    },
  ],
};

/// Descriptor for `CreateBackupResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createBackupResponseDescriptor = $convert.base64Decode(
    'ChRDcmVhdGVCYWNrdXBSZXNwb25zZRISCgRwYXRoGAEgASgJUgRwYXRoEiQKBGluZm8YAiABKA'
    'syEC5taXJ1LkJhY2t1cEluZm9SBGluZm8=');

@$core.Deprecated('Use inspectBackupRequestDescriptor instead')
const InspectBackupRequest$json = {
  '1': 'InspectBackupRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
  ],
};

/// Descriptor for `InspectBackupRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inspectBackupRequestDescriptor = $convert
    .base64Decode('ChRJbnNwZWN0QmFja3VwUmVxdWVzdBISCgRwYXRoGAEgASgJUgRwYXRo');

@$core.Deprecated('Use inspectBackupResponseDescriptor instead')
const InspectBackupResponse$json = {
  '1': 'InspectBackupResponse',
  '2': [
    {
      '1': 'info',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.miru.BackupInfo',
      '10': 'info'
    },
  ],
};

/// Descriptor for `InspectBackupResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inspectBackupResponseDescriptor = $convert.base64Decode(
    'ChVJbnNwZWN0QmFja3VwUmVzcG9uc2USJAoEaW5mbxgBIAEoCzIQLm1pcnUuQmFja3VwSW5mb1'
    'IEaW5mbw==');

@$core.Deprecated('Use restoreBackupRequestDescriptor instead')
const RestoreBackupRequest$json = {
  '1': 'RestoreBackupRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'replace', '3': 2, '4': 1, '5': 8, '10': 'replace'},
    {'1': 'library', '3': 3, '4': 1, '5': 8, '10': 'library'},
    {'1': 'history', '3': 4, '4': 1, '5': 8, '10': 'history'},
    {'1': 'sources', '3': 5, '4': 1, '5': 8, '10': 'sources'},
    {'1': 'settings', '3': 6, '4': 1, '5': 8, '10': 'settings'},
    {'1': 'setting_keys', '3': 7, '4': 3, '5': 9, '10': 'settingKeys'},
  ],
};

/// Descriptor for `RestoreBackupRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List restoreBackupRequestDescriptor = $convert.base64Decode(
    'ChRSZXN0b3JlQmFja3VwUmVxdWVzdBISCgRwYXRoGAEgASgJUgRwYXRoEhgKB3JlcGxhY2UYAi'
    'ABKAhSB3JlcGxhY2USGAoHbGlicmFyeRgDIAEoCFIHbGlicmFyeRIYCgdoaXN0b3J5GAQgASgI'
    'UgdoaXN0b3J5EhgKB3NvdXJjZXMYBSABKAhSB3NvdXJjZXMSGgoIc2V0dGluZ3MYBiABKAhSCH'
    'NldHRpbmdzEiEKDHNldHRpbmdfa2V5cxgHIAMoCVILc2V0dGluZ0tleXM=');

@$core.Deprecated('Use restoreBackupResponseDescriptor instead')
const RestoreBackupResponse$json = {
  '1': 'RestoreBackupResponse',
};

/// Descriptor for `RestoreBackupResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List restoreBackupResponseDescriptor =
    $convert.base64Decode('ChVSZXN0b3JlQmFja3VwUmVzcG9uc2U=');
