// This is a generated file - do not edit.
//
// Generated from proto/backup.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class BackupInfo extends $pb.GeneratedMessage {
  factory BackupInfo({
    $fixnum.Int64? createdAt,
    $core.int? favorites,
    $core.int? groups,
    $core.int? history,
    $core.int? trackers,
    $core.int? repos,
    $core.int? settings,
    $core.bool? hasLogins,
    $core.Iterable<$core.String>? packages,
  }) {
    final result = BackupInfo._();
    if (createdAt != null) result.createdAt = createdAt;
    if (favorites != null) result.favorites = favorites;
    if (groups != null) result.groups = groups;
    if (history != null) result.history = history;
    if (trackers != null) result.trackers = trackers;
    if (repos != null) result.repos = repos;
    if (settings != null) result.settings = settings;
    if (hasLogins != null) result.hasLogins = hasLogins;
    if (packages != null) result.packages.addAll(packages);
    return result;
  }

  BackupInfo._();

  factory BackupInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BackupInfo()..mergeFromBuffer(data, registry);
  factory BackupInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BackupInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BackupInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: BackupInfo.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'createdAt')
    ..aI(2, _omitFieldNames ? '' : 'favorites')
    ..aI(3, _omitFieldNames ? '' : 'groups')
    ..aI(4, _omitFieldNames ? '' : 'history')
    ..aI(5, _omitFieldNames ? '' : 'trackers')
    ..aI(6, _omitFieldNames ? '' : 'repos')
    ..aI(7, _omitFieldNames ? '' : 'settings')
    ..aOB(8, _omitFieldNames ? '' : 'hasLogins')
    ..pPS(9, _omitFieldNames ? '' : 'packages')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BackupInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BackupInfo copyWith(void Function(BackupInfo) updates) =>
      super.copyWith((message) => updates(message as BackupInfo)) as BackupInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BackupInfo() / BackupInfo.new instead')
  static BackupInfo create() => BackupInfo._();
  static $pb.GeneratedMessage $_createMessage() => BackupInfo._();
  @$core.override
  BackupInfo createEmptyInstance() => BackupInfo._();
  @$core.pragma('dart2js:noInline')
  static BackupInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BackupInfo>(BackupInfo.$_createMessage);
  static BackupInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get createdAt => $_getI64(0);
  @$pb.TagNumber(1)
  set createdAt($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCreatedAt() => $_has(0);
  @$pb.TagNumber(1)
  void clearCreatedAt() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get favorites => $_getIZ(1);
  @$pb.TagNumber(2)
  set favorites($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFavorites() => $_has(1);
  @$pb.TagNumber(2)
  void clearFavorites() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get groups => $_getIZ(2);
  @$pb.TagNumber(3)
  set groups($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroups() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroups() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get history => $_getIZ(3);
  @$pb.TagNumber(4)
  set history($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHistory() => $_has(3);
  @$pb.TagNumber(4)
  void clearHistory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get trackers => $_getIZ(4);
  @$pb.TagNumber(5)
  set trackers($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTrackers() => $_has(4);
  @$pb.TagNumber(5)
  void clearTrackers() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get repos => $_getIZ(5);
  @$pb.TagNumber(6)
  set repos($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRepos() => $_has(5);
  @$pb.TagNumber(6)
  void clearRepos() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get settings => $_getIZ(6);
  @$pb.TagNumber(7)
  set settings($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasSettings() => $_has(6);
  @$pb.TagNumber(7)
  void clearSettings() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get hasLogins => $_getBF(7);
  @$pb.TagNumber(8)
  set hasLogins($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasHasLogins() => $_has(7);
  @$pb.TagNumber(8)
  void clearHasLogins() => $_clearField(8);

  @$pb.TagNumber(9)
  $pb.PbList<$core.String> get packages => $_getList(8);
}

class CreateBackupRequest extends $pb.GeneratedMessage {
  factory CreateBackupRequest({
    $core.Iterable<$core.String>? settingKeys,
    $core.bool? includeLogins,
  }) {
    final result = CreateBackupRequest._();
    if (settingKeys != null) result.settingKeys.addAll(settingKeys);
    if (includeLogins != null) result.includeLogins = includeLogins;
    return result;
  }

  CreateBackupRequest._();

  factory CreateBackupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBackupRequest()..mergeFromBuffer(data, registry);
  factory CreateBackupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBackupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateBackupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: CreateBackupRequest.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'settingKeys')
    ..aOB(2, _omitFieldNames ? '' : 'includeLogins')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBackupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBackupRequest copyWith(void Function(CreateBackupRequest) updates) =>
      super.copyWith((message) => updates(message as CreateBackupRequest))
          as CreateBackupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use CreateBackupRequest() / CreateBackupRequest.new instead')
  static CreateBackupRequest create() => CreateBackupRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateBackupRequest._();
  @$core.override
  CreateBackupRequest createEmptyInstance() => CreateBackupRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateBackupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateBackupRequest>(
          CreateBackupRequest.$_createMessage);
  static CreateBackupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get settingKeys => $_getList(0);

  @$pb.TagNumber(2)
  $core.bool get includeLogins => $_getBF(1);
  @$pb.TagNumber(2)
  set includeLogins($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIncludeLogins() => $_has(1);
  @$pb.TagNumber(2)
  void clearIncludeLogins() => $_clearField(2);
}

class CreateBackupResponse extends $pb.GeneratedMessage {
  factory CreateBackupResponse({
    $core.String? path,
    BackupInfo? info,
  }) {
    final result = CreateBackupResponse._();
    if (path != null) result.path = path;
    if (info != null) result.info = info;
    return result;
  }

  CreateBackupResponse._();

  factory CreateBackupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBackupResponse()..mergeFromBuffer(data, registry);
  factory CreateBackupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBackupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateBackupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: CreateBackupResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOM<BackupInfo>(2, _omitFieldNames ? '' : 'info',
        subBuilder: BackupInfo.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBackupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBackupResponse copyWith(void Function(CreateBackupResponse) updates) =>
      super.copyWith((message) => updates(message as CreateBackupResponse))
          as CreateBackupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateBackupResponse() / CreateBackupResponse.new instead')
  static CreateBackupResponse create() => CreateBackupResponse._();
  static $pb.GeneratedMessage $_createMessage() => CreateBackupResponse._();
  @$core.override
  CreateBackupResponse createEmptyInstance() => CreateBackupResponse._();
  @$core.pragma('dart2js:noInline')
  static CreateBackupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateBackupResponse>(
          CreateBackupResponse.$_createMessage);
  static CreateBackupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  BackupInfo get info => $_getN(1);
  @$pb.TagNumber(2)
  set info(BackupInfo value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasInfo() => $_has(1);
  @$pb.TagNumber(2)
  void clearInfo() => $_clearField(2);
  @$pb.TagNumber(2)
  BackupInfo ensureInfo() => $_ensure(1);
}

/// An empty path is the copy made before the last restore.
class InspectBackupRequest extends $pb.GeneratedMessage {
  factory InspectBackupRequest({
    $core.String? path,
  }) {
    final result = InspectBackupRequest._();
    if (path != null) result.path = path;
    return result;
  }

  InspectBackupRequest._();

  factory InspectBackupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectBackupRequest()..mergeFromBuffer(data, registry);
  factory InspectBackupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectBackupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InspectBackupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: InspectBackupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectBackupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectBackupRequest copyWith(void Function(InspectBackupRequest) updates) =>
      super.copyWith((message) => updates(message as InspectBackupRequest))
          as InspectBackupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InspectBackupRequest() / InspectBackupRequest.new instead')
  static InspectBackupRequest create() => InspectBackupRequest._();
  static $pb.GeneratedMessage $_createMessage() => InspectBackupRequest._();
  @$core.override
  InspectBackupRequest createEmptyInstance() => InspectBackupRequest._();
  @$core.pragma('dart2js:noInline')
  static InspectBackupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InspectBackupRequest>(
          InspectBackupRequest.$_createMessage);
  static InspectBackupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);
}

class InspectBackupResponse extends $pb.GeneratedMessage {
  factory InspectBackupResponse({
    BackupInfo? info,
  }) {
    final result = InspectBackupResponse._();
    if (info != null) result.info = info;
    return result;
  }

  InspectBackupResponse._();

  factory InspectBackupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectBackupResponse()..mergeFromBuffer(data, registry);
  factory InspectBackupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectBackupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InspectBackupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: InspectBackupResponse.$_createMessage)
    ..aOM<BackupInfo>(1, _omitFieldNames ? '' : 'info',
        subBuilder: BackupInfo.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectBackupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectBackupResponse copyWith(
          void Function(InspectBackupResponse) updates) =>
      super.copyWith((message) => updates(message as InspectBackupResponse))
          as InspectBackupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InspectBackupResponse() / InspectBackupResponse.new instead')
  static InspectBackupResponse create() => InspectBackupResponse._();
  static $pb.GeneratedMessage $_createMessage() => InspectBackupResponse._();
  @$core.override
  InspectBackupResponse createEmptyInstance() => InspectBackupResponse._();
  @$core.pragma('dart2js:noInline')
  static InspectBackupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InspectBackupResponse>(
          InspectBackupResponse.$_createMessage);
  static InspectBackupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  BackupInfo get info => $_getN(0);
  @$pb.TagNumber(1)
  set info(BackupInfo value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasInfo() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfo() => $_clearField(1);
  @$pb.TagNumber(1)
  BackupInfo ensureInfo() => $_ensure(0);
}

class RestoreBackupRequest extends $pb.GeneratedMessage {
  factory RestoreBackupRequest({
    $core.String? path,
    $core.bool? replace,
    $core.bool? library,
    $core.bool? history,
    $core.bool? sources,
    $core.bool? settings,
    $core.Iterable<$core.String>? settingKeys,
  }) {
    final result = RestoreBackupRequest._();
    if (path != null) result.path = path;
    if (replace != null) result.replace = replace;
    if (library != null) result.library = library;
    if (history != null) result.history = history;
    if (sources != null) result.sources = sources;
    if (settings != null) result.settings = settings;
    if (settingKeys != null) result.settingKeys.addAll(settingKeys);
    return result;
  }

  RestoreBackupRequest._();

  factory RestoreBackupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RestoreBackupRequest()..mergeFromBuffer(data, registry);
  factory RestoreBackupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RestoreBackupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RestoreBackupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RestoreBackupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOB(2, _omitFieldNames ? '' : 'replace')
    ..aOB(3, _omitFieldNames ? '' : 'library')
    ..aOB(4, _omitFieldNames ? '' : 'history')
    ..aOB(5, _omitFieldNames ? '' : 'sources')
    ..aOB(6, _omitFieldNames ? '' : 'settings')
    ..pPS(7, _omitFieldNames ? '' : 'settingKeys')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RestoreBackupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RestoreBackupRequest copyWith(void Function(RestoreBackupRequest) updates) =>
      super.copyWith((message) => updates(message as RestoreBackupRequest))
          as RestoreBackupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RestoreBackupRequest() / RestoreBackupRequest.new instead')
  static RestoreBackupRequest create() => RestoreBackupRequest._();
  static $pb.GeneratedMessage $_createMessage() => RestoreBackupRequest._();
  @$core.override
  RestoreBackupRequest createEmptyInstance() => RestoreBackupRequest._();
  @$core.pragma('dart2js:noInline')
  static RestoreBackupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RestoreBackupRequest>(
          RestoreBackupRequest.$_createMessage);
  static RestoreBackupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get replace => $_getBF(1);
  @$pb.TagNumber(2)
  set replace($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReplace() => $_has(1);
  @$pb.TagNumber(2)
  void clearReplace() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get library => $_getBF(2);
  @$pb.TagNumber(3)
  set library($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLibrary() => $_has(2);
  @$pb.TagNumber(3)
  void clearLibrary() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get history => $_getBF(3);
  @$pb.TagNumber(4)
  set history($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHistory() => $_has(3);
  @$pb.TagNumber(4)
  void clearHistory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get sources => $_getBF(4);
  @$pb.TagNumber(5)
  set sources($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSources() => $_has(4);
  @$pb.TagNumber(5)
  void clearSources() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get settings => $_getBF(5);
  @$pb.TagNumber(6)
  set settings($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSettings() => $_has(5);
  @$pb.TagNumber(6)
  void clearSettings() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<$core.String> get settingKeys => $_getList(6);
}

class RestoreBackupResponse extends $pb.GeneratedMessage {
  factory RestoreBackupResponse() => RestoreBackupResponse._();

  RestoreBackupResponse._();

  factory RestoreBackupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RestoreBackupResponse()..mergeFromBuffer(data, registry);
  factory RestoreBackupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RestoreBackupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RestoreBackupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RestoreBackupResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RestoreBackupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RestoreBackupResponse copyWith(
          void Function(RestoreBackupResponse) updates) =>
      super.copyWith((message) => updates(message as RestoreBackupResponse))
          as RestoreBackupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RestoreBackupResponse() / RestoreBackupResponse.new instead')
  static RestoreBackupResponse create() => RestoreBackupResponse._();
  static $pb.GeneratedMessage $_createMessage() => RestoreBackupResponse._();
  @$core.override
  RestoreBackupResponse createEmptyInstance() => RestoreBackupResponse._();
  @$core.pragma('dart2js:noInline')
  static RestoreBackupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RestoreBackupResponse>(
          RestoreBackupResponse.$_createMessage);
  static RestoreBackupResponse? _defaultInstance;
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
