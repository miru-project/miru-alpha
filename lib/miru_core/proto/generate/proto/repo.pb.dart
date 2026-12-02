// This is a generated file - do not edit.
//
// Generated from proto/repo.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Repo
class GetReposRequest extends $pb.GeneratedMessage {
  factory GetReposRequest() => GetReposRequest._();

  GetReposRequest._();

  factory GetReposRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetReposRequest()..mergeFromBuffer(data, registry);
  factory GetReposRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetReposRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetReposRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetReposRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetReposRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetReposRequest copyWith(void Function(GetReposRequest) updates) =>
      super.copyWith((message) => updates(message as GetReposRequest))
          as GetReposRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetReposRequest() / GetReposRequest.new instead')
  static GetReposRequest create() => GetReposRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetReposRequest._();
  @$core.override
  GetReposRequest createEmptyInstance() => GetReposRequest._();
  @$core.pragma('dart2js:noInline')
  static GetReposRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetReposRequest>(
          GetReposRequest.$_createMessage);
  static GetReposRequest? _defaultInstance;
}

class GetReposResponse extends $pb.GeneratedMessage {
  factory GetReposResponse({
    $core.String? data,
  }) {
    final result = GetReposResponse._();
    if (data != null) result.data = data;
    return result;
  }

  GetReposResponse._();

  factory GetReposResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetReposResponse()..mergeFromBuffer(data, registry);
  factory GetReposResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetReposResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetReposResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetReposResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'data')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetReposResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetReposResponse copyWith(void Function(GetReposResponse) updates) =>
      super.copyWith((message) => updates(message as GetReposResponse))
          as GetReposResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetReposResponse() / GetReposResponse.new instead')
  static GetReposResponse create() => GetReposResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetReposResponse._();
  @$core.override
  GetReposResponse createEmptyInstance() => GetReposResponse._();
  @$core.pragma('dart2js:noInline')
  static GetReposResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetReposResponse>(
          GetReposResponse.$_createMessage);
  static GetReposResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get data => $_getSZ(0);
  @$pb.TagNumber(1)
  set data($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

class SetRepoRequest extends $pb.GeneratedMessage {
  factory SetRepoRequest({
    $core.String? repoUrl,
    $core.String? name,
  }) {
    final result = SetRepoRequest._();
    if (repoUrl != null) result.repoUrl = repoUrl;
    if (name != null) result.name = name;
    return result;
  }

  SetRepoRequest._();

  factory SetRepoRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetRepoRequest()..mergeFromBuffer(data, registry);
  factory SetRepoRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetRepoRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetRepoRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetRepoRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'repoUrl')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetRepoRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetRepoRequest copyWith(void Function(SetRepoRequest) updates) =>
      super.copyWith((message) => updates(message as SetRepoRequest))
          as SetRepoRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetRepoRequest() / SetRepoRequest.new instead')
  static SetRepoRequest create() => SetRepoRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetRepoRequest._();
  @$core.override
  SetRepoRequest createEmptyInstance() => SetRepoRequest._();
  @$core.pragma('dart2js:noInline')
  static SetRepoRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetRepoRequest>(
          SetRepoRequest.$_createMessage);
  static SetRepoRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get repoUrl => $_getSZ(0);
  @$pb.TagNumber(1)
  set repoUrl($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRepoUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearRepoUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class SetRepoResponse extends $pb.GeneratedMessage {
  factory SetRepoResponse({
    $core.String? message,
  }) {
    final result = SetRepoResponse._();
    if (message != null) result.message = message;
    return result;
  }

  SetRepoResponse._();

  factory SetRepoResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetRepoResponse()..mergeFromBuffer(data, registry);
  factory SetRepoResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetRepoResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetRepoResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetRepoResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetRepoResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetRepoResponse copyWith(void Function(SetRepoResponse) updates) =>
      super.copyWith((message) => updates(message as SetRepoResponse))
          as SetRepoResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetRepoResponse() / SetRepoResponse.new instead')
  static SetRepoResponse create() => SetRepoResponse._();
  static $pb.GeneratedMessage $_createMessage() => SetRepoResponse._();
  @$core.override
  SetRepoResponse createEmptyInstance() => SetRepoResponse._();
  @$core.pragma('dart2js:noInline')
  static SetRepoResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetRepoResponse>(
          SetRepoResponse.$_createMessage);
  static SetRepoResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class DeleteRepoRequest extends $pb.GeneratedMessage {
  factory DeleteRepoRequest({
    $core.String? repoUrl,
  }) {
    final result = DeleteRepoRequest._();
    if (repoUrl != null) result.repoUrl = repoUrl;
    return result;
  }

  DeleteRepoRequest._();

  factory DeleteRepoRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteRepoRequest()..mergeFromBuffer(data, registry);
  factory DeleteRepoRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteRepoRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteRepoRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteRepoRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'repoUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteRepoRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteRepoRequest copyWith(void Function(DeleteRepoRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteRepoRequest))
          as DeleteRepoRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeleteRepoRequest() / DeleteRepoRequest.new instead')
  static DeleteRepoRequest create() => DeleteRepoRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteRepoRequest._();
  @$core.override
  DeleteRepoRequest createEmptyInstance() => DeleteRepoRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteRepoRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeleteRepoRequest>(
          DeleteRepoRequest.$_createMessage);
  static DeleteRepoRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get repoUrl => $_getSZ(0);
  @$pb.TagNumber(1)
  set repoUrl($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRepoUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearRepoUrl() => $_clearField(1);
}

class DeleteRepoResponse extends $pb.GeneratedMessage {
  factory DeleteRepoResponse({
    $core.String? message,
  }) {
    final result = DeleteRepoResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteRepoResponse._();

  factory DeleteRepoResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteRepoResponse()..mergeFromBuffer(data, registry);
  factory DeleteRepoResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteRepoResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteRepoResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteRepoResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteRepoResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteRepoResponse copyWith(void Function(DeleteRepoResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteRepoResponse))
          as DeleteRepoResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeleteRepoResponse() / DeleteRepoResponse.new instead')
  static DeleteRepoResponse create() => DeleteRepoResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteRepoResponse._();
  @$core.override
  DeleteRepoResponse createEmptyInstance() => DeleteRepoResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteRepoResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteRepoResponse>(
          DeleteRepoResponse.$_createMessage);
  static DeleteRepoResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class FetchRepoListRequest extends $pb.GeneratedMessage {
  factory FetchRepoListRequest() => FetchRepoListRequest._();

  FetchRepoListRequest._();

  factory FetchRepoListRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FetchRepoListRequest()..mergeFromBuffer(data, registry);
  factory FetchRepoListRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FetchRepoListRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FetchRepoListRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: FetchRepoListRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchRepoListRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchRepoListRequest copyWith(void Function(FetchRepoListRequest) updates) =>
      super.copyWith((message) => updates(message as FetchRepoListRequest))
          as FetchRepoListRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use FetchRepoListRequest() / FetchRepoListRequest.new instead')
  static FetchRepoListRequest create() => FetchRepoListRequest._();
  static $pb.GeneratedMessage $_createMessage() => FetchRepoListRequest._();
  @$core.override
  FetchRepoListRequest createEmptyInstance() => FetchRepoListRequest._();
  @$core.pragma('dart2js:noInline')
  static FetchRepoListRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FetchRepoListRequest>(
          FetchRepoListRequest.$_createMessage);
  static FetchRepoListRequest? _defaultInstance;
}

class FetchRepoListResponse extends $pb.GeneratedMessage {
  factory FetchRepoListResponse({
    $core.String? data,
  }) {
    final result = FetchRepoListResponse._();
    if (data != null) result.data = data;
    return result;
  }

  FetchRepoListResponse._();

  factory FetchRepoListResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FetchRepoListResponse()..mergeFromBuffer(data, registry);
  factory FetchRepoListResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FetchRepoListResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FetchRepoListResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: FetchRepoListResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'data')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchRepoListResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchRepoListResponse copyWith(
          void Function(FetchRepoListResponse) updates) =>
      super.copyWith((message) => updates(message as FetchRepoListResponse))
          as FetchRepoListResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use FetchRepoListResponse() / FetchRepoListResponse.new instead')
  static FetchRepoListResponse create() => FetchRepoListResponse._();
  static $pb.GeneratedMessage $_createMessage() => FetchRepoListResponse._();
  @$core.override
  FetchRepoListResponse createEmptyInstance() => FetchRepoListResponse._();
  @$core.pragma('dart2js:noInline')
  static FetchRepoListResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FetchRepoListResponse>(
          FetchRepoListResponse.$_createMessage);
  static FetchRepoListResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get data => $_getSZ(0);
  @$pb.TagNumber(1)
  set data($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
