// This is a generated file - do not edit.
//
// Generated from proto/download.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'common.pb.dart' as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Dow
class GetDownloadStatusRequest extends $pb.GeneratedMessage {
  factory GetDownloadStatusRequest() => GetDownloadStatusRequest._();

  GetDownloadStatusRequest._();

  factory GetDownloadStatusRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadStatusRequest()..mergeFromBuffer(data, registry);
  factory GetDownloadStatusRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadStatusRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadStatusRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetDownloadStatusRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadStatusRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadStatusRequest copyWith(
          void Function(GetDownloadStatusRequest) updates) =>
      super.copyWith((message) => updates(message as GetDownloadStatusRequest))
          as GetDownloadStatusRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadStatusRequest() / GetDownloadStatusRequest.new instead')
  static GetDownloadStatusRequest create() => GetDownloadStatusRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetDownloadStatusRequest._();
  @$core.override
  GetDownloadStatusRequest createEmptyInstance() =>
      GetDownloadStatusRequest._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadStatusRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetDownloadStatusRequest>(
          GetDownloadStatusRequest.$_createMessage);
  static GetDownloadStatusRequest? _defaultInstance;
}

class GetDownloadStatusResponse extends $pb.GeneratedMessage {
  factory GetDownloadStatusResponse({
    $core.Iterable<$core.MapEntry<$core.int, $1.DownloadProgress>>?
        downloadStatus,
  }) {
    final result = GetDownloadStatusResponse._();
    if (downloadStatus != null)
      result.downloadStatus.addEntries(downloadStatus);
    return result;
  }

  GetDownloadStatusResponse._();

  factory GetDownloadStatusResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadStatusResponse()..mergeFromBuffer(data, registry);
  factory GetDownloadStatusResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadStatusResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadStatusResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetDownloadStatusResponse.$_createMessage)
    ..m<$core.int, $1.DownloadProgress>(
        1, _omitFieldNames ? '' : 'downloadStatus',
        entryClassName: 'GetDownloadStatusResponse.DownloadStatusEntry',
        keyFieldType: $pb.PbFieldType.O3,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: $1.DownloadProgress.$_createMessage,
        valueDefaultOrMaker: $1.DownloadProgress.getDefault,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadStatusResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadStatusResponse copyWith(
          void Function(GetDownloadStatusResponse) updates) =>
      super.copyWith((message) => updates(message as GetDownloadStatusResponse))
          as GetDownloadStatusResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadStatusResponse() / GetDownloadStatusResponse.new instead')
  static GetDownloadStatusResponse create() => GetDownloadStatusResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetDownloadStatusResponse._();
  @$core.override
  GetDownloadStatusResponse createEmptyInstance() =>
      GetDownloadStatusResponse._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadStatusResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetDownloadStatusResponse>(
          GetDownloadStatusResponse.$_createMessage);
  static GetDownloadStatusResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbMap<$core.int, $1.DownloadProgress> get downloadStatus => $_getMap(0);
}

class CancelDownloadRequest extends $pb.GeneratedMessage {
  factory CancelDownloadRequest({
    $core.int? taskId,
  }) {
    final result = CancelDownloadRequest._();
    if (taskId != null) result.taskId = taskId;
    return result;
  }

  CancelDownloadRequest._();

  factory CancelDownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelDownloadRequest()..mergeFromBuffer(data, registry);
  factory CancelDownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelDownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CancelDownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: CancelDownloadRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelDownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelDownloadRequest copyWith(
          void Function(CancelDownloadRequest) updates) =>
      super.copyWith((message) => updates(message as CancelDownloadRequest))
          as CancelDownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CancelDownloadRequest() / CancelDownloadRequest.new instead')
  static CancelDownloadRequest create() => CancelDownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => CancelDownloadRequest._();
  @$core.override
  CancelDownloadRequest createEmptyInstance() => CancelDownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static CancelDownloadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CancelDownloadRequest>(
          CancelDownloadRequest.$_createMessage);
  static CancelDownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);
}

class CancelDownloadResponse extends $pb.GeneratedMessage {
  factory CancelDownloadResponse({
    $core.String? message,
  }) {
    final result = CancelDownloadResponse._();
    if (message != null) result.message = message;
    return result;
  }

  CancelDownloadResponse._();

  factory CancelDownloadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelDownloadResponse()..mergeFromBuffer(data, registry);
  factory CancelDownloadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelDownloadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CancelDownloadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: CancelDownloadResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelDownloadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelDownloadResponse copyWith(
          void Function(CancelDownloadResponse) updates) =>
      super.copyWith((message) => updates(message as CancelDownloadResponse))
          as CancelDownloadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CancelDownloadResponse() / CancelDownloadResponse.new instead')
  static CancelDownloadResponse create() => CancelDownloadResponse._();
  static $pb.GeneratedMessage $_createMessage() => CancelDownloadResponse._();
  @$core.override
  CancelDownloadResponse createEmptyInstance() => CancelDownloadResponse._();
  @$core.pragma('dart2js:noInline')
  static CancelDownloadResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CancelDownloadResponse>(
          CancelDownloadResponse.$_createMessage);
  static CancelDownloadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class ResumeDownloadRequest extends $pb.GeneratedMessage {
  factory ResumeDownloadRequest({
    $core.int? taskId,
  }) {
    final result = ResumeDownloadRequest._();
    if (taskId != null) result.taskId = taskId;
    return result;
  }

  ResumeDownloadRequest._();

  factory ResumeDownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResumeDownloadRequest()..mergeFromBuffer(data, registry);
  factory ResumeDownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResumeDownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResumeDownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ResumeDownloadRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResumeDownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResumeDownloadRequest copyWith(
          void Function(ResumeDownloadRequest) updates) =>
      super.copyWith((message) => updates(message as ResumeDownloadRequest))
          as ResumeDownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ResumeDownloadRequest() / ResumeDownloadRequest.new instead')
  static ResumeDownloadRequest create() => ResumeDownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => ResumeDownloadRequest._();
  @$core.override
  ResumeDownloadRequest createEmptyInstance() => ResumeDownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static ResumeDownloadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ResumeDownloadRequest>(
          ResumeDownloadRequest.$_createMessage);
  static ResumeDownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);
}

class ResumeDownloadResponse extends $pb.GeneratedMessage {
  factory ResumeDownloadResponse({
    $core.String? message,
  }) {
    final result = ResumeDownloadResponse._();
    if (message != null) result.message = message;
    return result;
  }

  ResumeDownloadResponse._();

  factory ResumeDownloadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResumeDownloadResponse()..mergeFromBuffer(data, registry);
  factory ResumeDownloadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResumeDownloadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResumeDownloadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ResumeDownloadResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResumeDownloadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResumeDownloadResponse copyWith(
          void Function(ResumeDownloadResponse) updates) =>
      super.copyWith((message) => updates(message as ResumeDownloadResponse))
          as ResumeDownloadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ResumeDownloadResponse() / ResumeDownloadResponse.new instead')
  static ResumeDownloadResponse create() => ResumeDownloadResponse._();
  static $pb.GeneratedMessage $_createMessage() => ResumeDownloadResponse._();
  @$core.override
  ResumeDownloadResponse createEmptyInstance() => ResumeDownloadResponse._();
  @$core.pragma('dart2js:noInline')
  static ResumeDownloadResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ResumeDownloadResponse>(
          ResumeDownloadResponse.$_createMessage);
  static ResumeDownloadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class PauseDownloadRequest extends $pb.GeneratedMessage {
  factory PauseDownloadRequest({
    $core.int? taskId,
  }) {
    final result = PauseDownloadRequest._();
    if (taskId != null) result.taskId = taskId;
    return result;
  }

  PauseDownloadRequest._();

  factory PauseDownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PauseDownloadRequest()..mergeFromBuffer(data, registry);
  factory PauseDownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PauseDownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PauseDownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PauseDownloadRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PauseDownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PauseDownloadRequest copyWith(void Function(PauseDownloadRequest) updates) =>
      super.copyWith((message) => updates(message as PauseDownloadRequest))
          as PauseDownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PauseDownloadRequest() / PauseDownloadRequest.new instead')
  static PauseDownloadRequest create() => PauseDownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => PauseDownloadRequest._();
  @$core.override
  PauseDownloadRequest createEmptyInstance() => PauseDownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static PauseDownloadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PauseDownloadRequest>(
          PauseDownloadRequest.$_createMessage);
  static PauseDownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);
}

class PauseDownloadResponse extends $pb.GeneratedMessage {
  factory PauseDownloadResponse({
    $core.String? message,
  }) {
    final result = PauseDownloadResponse._();
    if (message != null) result.message = message;
    return result;
  }

  PauseDownloadResponse._();

  factory PauseDownloadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PauseDownloadResponse()..mergeFromBuffer(data, registry);
  factory PauseDownloadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PauseDownloadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PauseDownloadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PauseDownloadResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PauseDownloadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PauseDownloadResponse copyWith(
          void Function(PauseDownloadResponse) updates) =>
      super.copyWith((message) => updates(message as PauseDownloadResponse))
          as PauseDownloadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PauseDownloadResponse() / PauseDownloadResponse.new instead')
  static PauseDownloadResponse create() => PauseDownloadResponse._();
  static $pb.GeneratedMessage $_createMessage() => PauseDownloadResponse._();
  @$core.override
  PauseDownloadResponse createEmptyInstance() => PauseDownloadResponse._();
  @$core.pragma('dart2js:noInline')
  static PauseDownloadResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PauseDownloadResponse>(
          PauseDownloadResponse.$_createMessage);
  static PauseDownloadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class DownloadRequest extends $pb.GeneratedMessage {
  factory DownloadRequest({
    $core.String? url,
    $core.String? downloadPath,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
    $1.DownloadMediaType? mediaType,
    $core.String? package,
    $core.String? key,
    $core.String? title,
    $core.String? detailUrl,
    $core.String? watchUrl,
    $1.DownloadCategory? category,
  }) {
    final result = DownloadRequest._();
    if (url != null) result.url = url;
    if (downloadPath != null) result.downloadPath = downloadPath;
    if (headers != null) result.headers.addEntries(headers);
    if (mediaType != null) result.mediaType = mediaType;
    if (package != null) result.package = package;
    if (key != null) result.key = key;
    if (title != null) result.title = title;
    if (detailUrl != null) result.detailUrl = detailUrl;
    if (watchUrl != null) result.watchUrl = watchUrl;
    if (category != null) result.category = category;
    return result;
  }

  DownloadRequest._();

  factory DownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromBuffer(data, registry);
  factory DownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DownloadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'downloadPath')
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'headers',
        entryClassName: 'DownloadRequest.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..aE<$1.DownloadMediaType>(4, _omitFieldNames ? '' : 'mediaType',
        enumValues: $1.DownloadMediaType.values)
    ..aOS(5, _omitFieldNames ? '' : 'package')
    ..aOS(6, _omitFieldNames ? '' : 'key')
    ..aOS(7, _omitFieldNames ? '' : 'title')
    ..aOS(8, _omitFieldNames ? '' : 'detailUrl')
    ..aOS(9, _omitFieldNames ? '' : 'watchUrl')
    ..aE<$1.DownloadCategory>(10, _omitFieldNames ? '' : 'category',
        enumValues: $1.DownloadCategory.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest copyWith(void Function(DownloadRequest) updates) =>
      super.copyWith((message) => updates(message as DownloadRequest))
          as DownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DownloadRequest() / DownloadRequest.new instead')
  static DownloadRequest create() => DownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => DownloadRequest._();
  @$core.override
  DownloadRequest createEmptyInstance() => DownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static DownloadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DownloadRequest>(
          DownloadRequest.$_createMessage);
  static DownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get downloadPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set downloadPath($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDownloadPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearDownloadPath() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(2);

  @$pb.TagNumber(4)
  $1.DownloadMediaType get mediaType => $_getN(3);
  @$pb.TagNumber(4)
  set mediaType($1.DownloadMediaType value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasMediaType() => $_has(3);
  @$pb.TagNumber(4)
  void clearMediaType() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get package => $_getSZ(4);
  @$pb.TagNumber(5)
  set package($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPackage() => $_has(4);
  @$pb.TagNumber(5)
  void clearPackage() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get key => $_getSZ(5);
  @$pb.TagNumber(6)
  set key($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasKey() => $_has(5);
  @$pb.TagNumber(6)
  void clearKey() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get title => $_getSZ(6);
  @$pb.TagNumber(7)
  set title($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasTitle() => $_has(6);
  @$pb.TagNumber(7)
  void clearTitle() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get detailUrl => $_getSZ(7);
  @$pb.TagNumber(8)
  set detailUrl($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDetailUrl() => $_has(7);
  @$pb.TagNumber(8)
  void clearDetailUrl() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get watchUrl => $_getSZ(8);
  @$pb.TagNumber(9)
  set watchUrl($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasWatchUrl() => $_has(8);
  @$pb.TagNumber(9)
  void clearWatchUrl() => $_clearField(9);

  /// Content category (video / manga / novel) used for storage grouping.
  @$pb.TagNumber(10)
  $1.DownloadCategory get category => $_getN(9);
  @$pb.TagNumber(10)
  set category($1.DownloadCategory value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasCategory() => $_has(9);
  @$pb.TagNumber(10)
  void clearCategory() => $_clearField(10);
}

class DownloadResponse extends $pb.GeneratedMessage {
  factory DownloadResponse({
    $core.int? taskId,
    $core.Iterable<$1.AvailableHlsVariant>? variantSummary,
    $core.bool? isDownloading,
  }) {
    final result = DownloadResponse._();
    if (taskId != null) result.taskId = taskId;
    if (variantSummary != null) result.variantSummary.addAll(variantSummary);
    if (isDownloading != null) result.isDownloading = isDownloading;
    return result;
  }

  DownloadResponse._();

  factory DownloadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadResponse()..mergeFromBuffer(data, registry);
  factory DownloadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DownloadResponse.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..pPM<$1.AvailableHlsVariant>(2, _omitFieldNames ? '' : 'variantSummary',
        subBuilder: $1.AvailableHlsVariant.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'isDownloading')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadResponse copyWith(void Function(DownloadResponse) updates) =>
      super.copyWith((message) => updates(message as DownloadResponse))
          as DownloadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DownloadResponse() / DownloadResponse.new instead')
  static DownloadResponse create() => DownloadResponse._();
  static $pb.GeneratedMessage $_createMessage() => DownloadResponse._();
  @$core.override
  DownloadResponse createEmptyInstance() => DownloadResponse._();
  @$core.pragma('dart2js:noInline')
  static DownloadResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DownloadResponse>(
          DownloadResponse.$_createMessage);
  static DownloadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$1.AvailableHlsVariant> get variantSummary => $_getList(1);

  @$pb.TagNumber(3)
  $core.bool get isDownloading => $_getBF(2);
  @$pb.TagNumber(3)
  set isDownloading($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIsDownloading() => $_has(2);
  @$pb.TagNumber(3)
  void clearIsDownloading() => $_clearField(3);
}

class GetAllDownloadsRequest extends $pb.GeneratedMessage {
  factory GetAllDownloadsRequest({
    $core.int? page,
    $core.int? pageSize,
  }) {
    final result = GetAllDownloadsRequest._();
    if (page != null) result.page = page;
    if (pageSize != null) result.pageSize = pageSize;
    return result;
  }

  GetAllDownloadsRequest._();

  factory GetAllDownloadsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllDownloadsRequest()..mergeFromBuffer(data, registry);
  factory GetAllDownloadsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllDownloadsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllDownloadsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllDownloadsRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'page')
    ..aI(2, _omitFieldNames ? '' : 'pageSize')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllDownloadsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllDownloadsRequest copyWith(
          void Function(GetAllDownloadsRequest) updates) =>
      super.copyWith((message) => updates(message as GetAllDownloadsRequest))
          as GetAllDownloadsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllDownloadsRequest() / GetAllDownloadsRequest.new instead')
  static GetAllDownloadsRequest create() => GetAllDownloadsRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetAllDownloadsRequest._();
  @$core.override
  GetAllDownloadsRequest createEmptyInstance() => GetAllDownloadsRequest._();
  @$core.pragma('dart2js:noInline')
  static GetAllDownloadsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllDownloadsRequest>(
          GetAllDownloadsRequest.$_createMessage);
  static GetAllDownloadsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get page => $_getIZ(0);
  @$pb.TagNumber(1)
  set page($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get pageSize => $_getIZ(1);
  @$pb.TagNumber(2)
  set pageSize($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPageSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearPageSize() => $_clearField(2);
}

class GetAllDownloadsResponse extends $pb.GeneratedMessage {
  factory GetAllDownloadsResponse({
    $core.Iterable<$1.Download>? downloads,
  }) {
    final result = GetAllDownloadsResponse._();
    if (downloads != null) result.downloads.addAll(downloads);
    return result;
  }

  GetAllDownloadsResponse._();

  factory GetAllDownloadsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllDownloadsResponse()..mergeFromBuffer(data, registry);
  factory GetAllDownloadsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllDownloadsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllDownloadsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllDownloadsResponse.$_createMessage)
    ..pPM<$1.Download>(1, _omitFieldNames ? '' : 'downloads',
        subBuilder: $1.Download.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllDownloadsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllDownloadsResponse copyWith(
          void Function(GetAllDownloadsResponse) updates) =>
      super.copyWith((message) => updates(message as GetAllDownloadsResponse))
          as GetAllDownloadsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllDownloadsResponse() / GetAllDownloadsResponse.new instead')
  static GetAllDownloadsResponse create() => GetAllDownloadsResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetAllDownloadsResponse._();
  @$core.override
  GetAllDownloadsResponse createEmptyInstance() => GetAllDownloadsResponse._();
  @$core.pragma('dart2js:noInline')
  static GetAllDownloadsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllDownloadsResponse>(
          GetAllDownloadsResponse.$_createMessage);
  static GetAllDownloadsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.Download> get downloads => $_getList(0);
}

class DeleteDownloadRequest extends $pb.GeneratedMessage {
  factory DeleteDownloadRequest({
    $core.int? id,
  }) {
    final result = DeleteDownloadRequest._();
    if (id != null) result.id = id;
    return result;
  }

  DeleteDownloadRequest._();

  factory DeleteDownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDownloadRequest()..mergeFromBuffer(data, registry);
  factory DeleteDownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteDownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteDownloadRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDownloadRequest copyWith(
          void Function(DeleteDownloadRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteDownloadRequest))
          as DeleteDownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteDownloadRequest() / DeleteDownloadRequest.new instead')
  static DeleteDownloadRequest create() => DeleteDownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteDownloadRequest._();
  @$core.override
  DeleteDownloadRequest createEmptyInstance() => DeleteDownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteDownloadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteDownloadRequest>(
          DeleteDownloadRequest.$_createMessage);
  static DeleteDownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get id => $_getIZ(0);
  @$pb.TagNumber(1)
  set id($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class DeleteDownloadResponse extends $pb.GeneratedMessage {
  factory DeleteDownloadResponse({
    $core.String? message,
  }) {
    final result = DeleteDownloadResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteDownloadResponse._();

  factory DeleteDownloadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDownloadResponse()..mergeFromBuffer(data, registry);
  factory DeleteDownloadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDownloadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteDownloadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteDownloadResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDownloadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDownloadResponse copyWith(
          void Function(DeleteDownloadResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteDownloadResponse))
          as DeleteDownloadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteDownloadResponse() / DeleteDownloadResponse.new instead')
  static DeleteDownloadResponse create() => DeleteDownloadResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteDownloadResponse._();
  @$core.override
  DeleteDownloadResponse createEmptyInstance() => DeleteDownloadResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteDownloadResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteDownloadResponse>(
          DeleteDownloadResponse.$_createMessage);
  static DeleteDownloadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class GetDownloadsByPackageAndDetailUrlRequest extends $pb.GeneratedMessage {
  factory GetDownloadsByPackageAndDetailUrlRequest({
    $core.String? package,
    $core.String? detailUrl,
  }) {
    final result = GetDownloadsByPackageAndDetailUrlRequest._();
    if (package != null) result.package = package;
    if (detailUrl != null) result.detailUrl = detailUrl;
    return result;
  }

  GetDownloadsByPackageAndDetailUrlRequest._();

  factory GetDownloadsByPackageAndDetailUrlRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadsByPackageAndDetailUrlRequest()
        ..mergeFromBuffer(data, registry);
  factory GetDownloadsByPackageAndDetailUrlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadsByPackageAndDetailUrlRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadsByPackageAndDetailUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetDownloadsByPackageAndDetailUrlRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'detailUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadsByPackageAndDetailUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadsByPackageAndDetailUrlRequest copyWith(
          void Function(GetDownloadsByPackageAndDetailUrlRequest) updates) =>
      super.copyWith((message) =>
              updates(message as GetDownloadsByPackageAndDetailUrlRequest))
          as GetDownloadsByPackageAndDetailUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadsByPackageAndDetailUrlRequest() / GetDownloadsByPackageAndDetailUrlRequest.new instead')
  static GetDownloadsByPackageAndDetailUrlRequest create() =>
      GetDownloadsByPackageAndDetailUrlRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetDownloadsByPackageAndDetailUrlRequest._();
  @$core.override
  GetDownloadsByPackageAndDetailUrlRequest createEmptyInstance() =>
      GetDownloadsByPackageAndDetailUrlRequest._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadsByPackageAndDetailUrlRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetDownloadsByPackageAndDetailUrlRequest>(
          GetDownloadsByPackageAndDetailUrlRequest.$_createMessage);
  static GetDownloadsByPackageAndDetailUrlRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get detailUrl => $_getSZ(1);
  @$pb.TagNumber(2)
  set detailUrl($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDetailUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetailUrl() => $_clearField(2);
}

class GetDownloadsByPackageAndDetailUrlResponse extends $pb.GeneratedMessage {
  factory GetDownloadsByPackageAndDetailUrlResponse({
    $core.Iterable<$1.Download>? downloads,
  }) {
    final result = GetDownloadsByPackageAndDetailUrlResponse._();
    if (downloads != null) result.downloads.addAll(downloads);
    return result;
  }

  GetDownloadsByPackageAndDetailUrlResponse._();

  factory GetDownloadsByPackageAndDetailUrlResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadsByPackageAndDetailUrlResponse()
        ..mergeFromBuffer(data, registry);
  factory GetDownloadsByPackageAndDetailUrlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadsByPackageAndDetailUrlResponse()
        ..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadsByPackageAndDetailUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetDownloadsByPackageAndDetailUrlResponse.$_createMessage)
    ..pPM<$1.Download>(1, _omitFieldNames ? '' : 'downloads',
        subBuilder: $1.Download.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadsByPackageAndDetailUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadsByPackageAndDetailUrlResponse copyWith(
          void Function(GetDownloadsByPackageAndDetailUrlResponse) updates) =>
      super.copyWith((message) =>
              updates(message as GetDownloadsByPackageAndDetailUrlResponse))
          as GetDownloadsByPackageAndDetailUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadsByPackageAndDetailUrlResponse() / GetDownloadsByPackageAndDetailUrlResponse.new instead')
  static GetDownloadsByPackageAndDetailUrlResponse create() =>
      GetDownloadsByPackageAndDetailUrlResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetDownloadsByPackageAndDetailUrlResponse._();
  @$core.override
  GetDownloadsByPackageAndDetailUrlResponse createEmptyInstance() =>
      GetDownloadsByPackageAndDetailUrlResponse._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadsByPackageAndDetailUrlResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetDownloadsByPackageAndDetailUrlResponse>(
          GetDownloadsByPackageAndDetailUrlResponse.$_createMessage);
  static GetDownloadsByPackageAndDetailUrlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.Download> get downloads => $_getList(0);
}

class GetDownloadByPackageWatchUrlDetailUrlRequest
    extends $pb.GeneratedMessage {
  factory GetDownloadByPackageWatchUrlDetailUrlRequest({
    $core.String? package,
    $core.String? watchUrl,
    $core.String? detailUrl,
  }) {
    final result = GetDownloadByPackageWatchUrlDetailUrlRequest._();
    if (package != null) result.package = package;
    if (watchUrl != null) result.watchUrl = watchUrl;
    if (detailUrl != null) result.detailUrl = detailUrl;
    return result;
  }

  GetDownloadByPackageWatchUrlDetailUrlRequest._();

  factory GetDownloadByPackageWatchUrlDetailUrlRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadByPackageWatchUrlDetailUrlRequest()
        ..mergeFromBuffer(data, registry);
  factory GetDownloadByPackageWatchUrlDetailUrlRequest.fromJson(
          $core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadByPackageWatchUrlDetailUrlRequest()
        ..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadByPackageWatchUrlDetailUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetDownloadByPackageWatchUrlDetailUrlRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'watchUrl')
    ..aOS(3, _omitFieldNames ? '' : 'detailUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadByPackageWatchUrlDetailUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadByPackageWatchUrlDetailUrlRequest copyWith(
          void Function(GetDownloadByPackageWatchUrlDetailUrlRequest)
              updates) =>
      super.copyWith((message) =>
              updates(message as GetDownloadByPackageWatchUrlDetailUrlRequest))
          as GetDownloadByPackageWatchUrlDetailUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadByPackageWatchUrlDetailUrlRequest() / GetDownloadByPackageWatchUrlDetailUrlRequest.new instead')
  static GetDownloadByPackageWatchUrlDetailUrlRequest create() =>
      GetDownloadByPackageWatchUrlDetailUrlRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetDownloadByPackageWatchUrlDetailUrlRequest._();
  @$core.override
  GetDownloadByPackageWatchUrlDetailUrlRequest createEmptyInstance() =>
      GetDownloadByPackageWatchUrlDetailUrlRequest._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadByPackageWatchUrlDetailUrlRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetDownloadByPackageWatchUrlDetailUrlRequest>(
          GetDownloadByPackageWatchUrlDetailUrlRequest.$_createMessage);
  static GetDownloadByPackageWatchUrlDetailUrlRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get watchUrl => $_getSZ(1);
  @$pb.TagNumber(2)
  set watchUrl($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWatchUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearWatchUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get detailUrl => $_getSZ(2);
  @$pb.TagNumber(3)
  set detailUrl($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDetailUrl() => $_has(2);
  @$pb.TagNumber(3)
  void clearDetailUrl() => $_clearField(3);
}

class GetDownloadByPackageWatchUrlDetailUrlResponse
    extends $pb.GeneratedMessage {
  factory GetDownloadByPackageWatchUrlDetailUrlResponse({
    $1.Download? download,
  }) {
    final result = GetDownloadByPackageWatchUrlDetailUrlResponse._();
    if (download != null) result.download = download;
    return result;
  }

  GetDownloadByPackageWatchUrlDetailUrlResponse._();

  factory GetDownloadByPackageWatchUrlDetailUrlResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadByPackageWatchUrlDetailUrlResponse()
        ..mergeFromBuffer(data, registry);
  factory GetDownloadByPackageWatchUrlDetailUrlResponse.fromJson(
          $core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDownloadByPackageWatchUrlDetailUrlResponse()
        ..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDownloadByPackageWatchUrlDetailUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetDownloadByPackageWatchUrlDetailUrlResponse.$_createMessage)
    ..aOM<$1.Download>(1, _omitFieldNames ? '' : 'download',
        subBuilder: $1.Download.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadByPackageWatchUrlDetailUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDownloadByPackageWatchUrlDetailUrlResponse copyWith(
          void Function(GetDownloadByPackageWatchUrlDetailUrlResponse)
              updates) =>
      super.copyWith((message) =>
              updates(message as GetDownloadByPackageWatchUrlDetailUrlResponse))
          as GetDownloadByPackageWatchUrlDetailUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetDownloadByPackageWatchUrlDetailUrlResponse() / GetDownloadByPackageWatchUrlDetailUrlResponse.new instead')
  static GetDownloadByPackageWatchUrlDetailUrlResponse create() =>
      GetDownloadByPackageWatchUrlDetailUrlResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetDownloadByPackageWatchUrlDetailUrlResponse._();
  @$core.override
  GetDownloadByPackageWatchUrlDetailUrlResponse createEmptyInstance() =>
      GetDownloadByPackageWatchUrlDetailUrlResponse._();
  @$core.pragma('dart2js:noInline')
  static GetDownloadByPackageWatchUrlDetailUrlResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetDownloadByPackageWatchUrlDetailUrlResponse>(
          GetDownloadByPackageWatchUrlDetailUrlResponse.$_createMessage);
  static GetDownloadByPackageWatchUrlDetailUrlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Download get download => $_getN(0);
  @$pb.TagNumber(1)
  set download($1.Download value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasDownload() => $_has(0);
  @$pb.TagNumber(1)
  void clearDownload() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Download ensureDownload() => $_ensure(0);
}

/// Torrent
class ListTorrentRequest extends $pb.GeneratedMessage {
  factory ListTorrentRequest() => ListTorrentRequest._();

  ListTorrentRequest._();

  factory ListTorrentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTorrentRequest()..mergeFromBuffer(data, registry);
  factory ListTorrentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTorrentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListTorrentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ListTorrentRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTorrentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTorrentRequest copyWith(void Function(ListTorrentRequest) updates) =>
      super.copyWith((message) => updates(message as ListTorrentRequest))
          as ListTorrentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListTorrentRequest() / ListTorrentRequest.new instead')
  static ListTorrentRequest create() => ListTorrentRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListTorrentRequest._();
  @$core.override
  ListTorrentRequest createEmptyInstance() => ListTorrentRequest._();
  @$core.pragma('dart2js:noInline')
  static ListTorrentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListTorrentRequest>(
          ListTorrentRequest.$_createMessage);
  static ListTorrentRequest? _defaultInstance;
}

class ListTorrentResponse extends $pb.GeneratedMessage {
  factory ListTorrentResponse({
    $core.Iterable<$1.TorrentResult>? torrents,
  }) {
    final result = ListTorrentResponse._();
    if (torrents != null) result.torrents.addAll(torrents);
    return result;
  }

  ListTorrentResponse._();

  factory ListTorrentResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTorrentResponse()..mergeFromBuffer(data, registry);
  factory ListTorrentResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTorrentResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListTorrentResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ListTorrentResponse.$_createMessage)
    ..pPM<$1.TorrentResult>(1, _omitFieldNames ? '' : 'torrents',
        subBuilder: $1.TorrentResult.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTorrentResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTorrentResponse copyWith(void Function(ListTorrentResponse) updates) =>
      super.copyWith((message) => updates(message as ListTorrentResponse))
          as ListTorrentResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ListTorrentResponse() / ListTorrentResponse.new instead')
  static ListTorrentResponse create() => ListTorrentResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListTorrentResponse._();
  @$core.override
  ListTorrentResponse createEmptyInstance() => ListTorrentResponse._();
  @$core.pragma('dart2js:noInline')
  static ListTorrentResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListTorrentResponse>(
          ListTorrentResponse.$_createMessage);
  static ListTorrentResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.TorrentResult> get torrents => $_getList(0);
}

class AddTorrentRequest extends $pb.GeneratedMessage {
  factory AddTorrentRequest({
    $core.String? url,
    $core.String? package,
    $core.String? title,
  }) {
    final result = AddTorrentRequest._();
    if (url != null) result.url = url;
    if (package != null) result.package = package;
    if (title != null) result.title = title;
    return result;
  }

  AddTorrentRequest._();

  factory AddTorrentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddTorrentRequest()..mergeFromBuffer(data, registry);
  factory AddTorrentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddTorrentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddTorrentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: AddTorrentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'package')
    ..aOS(3, _omitFieldNames ? '' : 'title')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddTorrentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddTorrentRequest copyWith(void Function(AddTorrentRequest) updates) =>
      super.copyWith((message) => updates(message as AddTorrentRequest))
          as AddTorrentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddTorrentRequest() / AddTorrentRequest.new instead')
  static AddTorrentRequest create() => AddTorrentRequest._();
  static $pb.GeneratedMessage $_createMessage() => AddTorrentRequest._();
  @$core.override
  AddTorrentRequest createEmptyInstance() => AddTorrentRequest._();
  @$core.pragma('dart2js:noInline')
  static AddTorrentRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddTorrentRequest>(
          AddTorrentRequest.$_createMessage);
  static AddTorrentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get package => $_getSZ(1);
  @$pb.TagNumber(2)
  set package($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPackage() => $_has(1);
  @$pb.TagNumber(2)
  void clearPackage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get title => $_getSZ(2);
  @$pb.TagNumber(3)
  set title($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTitle() => $_has(2);
  @$pb.TagNumber(3)
  void clearTitle() => $_clearField(3);
}

class AddTorrentResponse extends $pb.GeneratedMessage {
  factory AddTorrentResponse({
    $core.String? infoHash,
    $core.String? detailJson,
    $core.Iterable<$core.String>? files,
  }) {
    final result = AddTorrentResponse._();
    if (infoHash != null) result.infoHash = infoHash;
    if (detailJson != null) result.detailJson = detailJson;
    if (files != null) result.files.addAll(files);
    return result;
  }

  AddTorrentResponse._();

  factory AddTorrentResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddTorrentResponse()..mergeFromBuffer(data, registry);
  factory AddTorrentResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddTorrentResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddTorrentResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: AddTorrentResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'infoHash')
    ..aOS(2, _omitFieldNames ? '' : 'detailJson')
    ..pPS(3, _omitFieldNames ? '' : 'files')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddTorrentResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddTorrentResponse copyWith(void Function(AddTorrentResponse) updates) =>
      super.copyWith((message) => updates(message as AddTorrentResponse))
          as AddTorrentResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddTorrentResponse() / AddTorrentResponse.new instead')
  static AddTorrentResponse create() => AddTorrentResponse._();
  static $pb.GeneratedMessage $_createMessage() => AddTorrentResponse._();
  @$core.override
  AddTorrentResponse createEmptyInstance() => AddTorrentResponse._();
  @$core.pragma('dart2js:noInline')
  static AddTorrentResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AddTorrentResponse>(
          AddTorrentResponse.$_createMessage);
  static AddTorrentResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get infoHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set infoHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInfoHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfoHash() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get detailJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set detailJson($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDetailJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetailJson() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get files => $_getList(2);
}

class DeleteTorrentRequest extends $pb.GeneratedMessage {
  factory DeleteTorrentRequest({
    $core.String? infoHash,
  }) {
    final result = DeleteTorrentRequest._();
    if (infoHash != null) result.infoHash = infoHash;
    return result;
  }

  DeleteTorrentRequest._();

  factory DeleteTorrentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTorrentRequest()..mergeFromBuffer(data, registry);
  factory DeleteTorrentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTorrentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTorrentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTorrentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'infoHash')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTorrentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTorrentRequest copyWith(void Function(DeleteTorrentRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteTorrentRequest))
          as DeleteTorrentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTorrentRequest() / DeleteTorrentRequest.new instead')
  static DeleteTorrentRequest create() => DeleteTorrentRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteTorrentRequest._();
  @$core.override
  DeleteTorrentRequest createEmptyInstance() => DeleteTorrentRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteTorrentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTorrentRequest>(
          DeleteTorrentRequest.$_createMessage);
  static DeleteTorrentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get infoHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set infoHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInfoHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfoHash() => $_clearField(1);
}

class DeleteTorrentResponse extends $pb.GeneratedMessage {
  factory DeleteTorrentResponse({
    $core.String? message,
  }) {
    final result = DeleteTorrentResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteTorrentResponse._();

  factory DeleteTorrentResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTorrentResponse()..mergeFromBuffer(data, registry);
  factory DeleteTorrentResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTorrentResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTorrentResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTorrentResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTorrentResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTorrentResponse copyWith(
          void Function(DeleteTorrentResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteTorrentResponse))
          as DeleteTorrentResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTorrentResponse() / DeleteTorrentResponse.new instead')
  static DeleteTorrentResponse create() => DeleteTorrentResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteTorrentResponse._();
  @$core.override
  DeleteTorrentResponse createEmptyInstance() => DeleteTorrentResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteTorrentResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTorrentResponse>(
          DeleteTorrentResponse.$_createMessage);
  static DeleteTorrentResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class AddMagnetRequest extends $pb.GeneratedMessage {
  factory AddMagnetRequest({
    $core.String? url,
    $core.String? package,
    $core.String? title,
  }) {
    final result = AddMagnetRequest._();
    if (url != null) result.url = url;
    if (package != null) result.package = package;
    if (title != null) result.title = title;
    return result;
  }

  AddMagnetRequest._();

  factory AddMagnetRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMagnetRequest()..mergeFromBuffer(data, registry);
  factory AddMagnetRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMagnetRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddMagnetRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: AddMagnetRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'package')
    ..aOS(3, _omitFieldNames ? '' : 'title')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMagnetRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMagnetRequest copyWith(void Function(AddMagnetRequest) updates) =>
      super.copyWith((message) => updates(message as AddMagnetRequest))
          as AddMagnetRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddMagnetRequest() / AddMagnetRequest.new instead')
  static AddMagnetRequest create() => AddMagnetRequest._();
  static $pb.GeneratedMessage $_createMessage() => AddMagnetRequest._();
  @$core.override
  AddMagnetRequest createEmptyInstance() => AddMagnetRequest._();
  @$core.pragma('dart2js:noInline')
  static AddMagnetRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddMagnetRequest>(
          AddMagnetRequest.$_createMessage);
  static AddMagnetRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get package => $_getSZ(1);
  @$pb.TagNumber(2)
  set package($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPackage() => $_has(1);
  @$pb.TagNumber(2)
  void clearPackage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get title => $_getSZ(2);
  @$pb.TagNumber(3)
  set title($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTitle() => $_has(2);
  @$pb.TagNumber(3)
  void clearTitle() => $_clearField(3);
}

class AddMagnetResponse extends $pb.GeneratedMessage {
  factory AddMagnetResponse({
    $core.String? infoHash,
    $core.String? detailJson,
    $core.Iterable<$core.String>? files,
  }) {
    final result = AddMagnetResponse._();
    if (infoHash != null) result.infoHash = infoHash;
    if (detailJson != null) result.detailJson = detailJson;
    if (files != null) result.files.addAll(files);
    return result;
  }

  AddMagnetResponse._();

  factory AddMagnetResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMagnetResponse()..mergeFromBuffer(data, registry);
  factory AddMagnetResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMagnetResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddMagnetResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: AddMagnetResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'infoHash')
    ..aOS(2, _omitFieldNames ? '' : 'detailJson')
    ..pPS(3, _omitFieldNames ? '' : 'files')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMagnetResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMagnetResponse copyWith(void Function(AddMagnetResponse) updates) =>
      super.copyWith((message) => updates(message as AddMagnetResponse))
          as AddMagnetResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddMagnetResponse() / AddMagnetResponse.new instead')
  static AddMagnetResponse create() => AddMagnetResponse._();
  static $pb.GeneratedMessage $_createMessage() => AddMagnetResponse._();
  @$core.override
  AddMagnetResponse createEmptyInstance() => AddMagnetResponse._();
  @$core.pragma('dart2js:noInline')
  static AddMagnetResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddMagnetResponse>(
          AddMagnetResponse.$_createMessage);
  static AddMagnetResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get infoHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set infoHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInfoHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfoHash() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get detailJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set detailJson($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDetailJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetailJson() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get files => $_getList(2);
}

/// StorageStats groups occupied bytes by content category plus temp downloads.
class StorageStats extends $pb.GeneratedMessage {
  factory StorageStats({
    $fixnum.Int64? videoBytes,
    $fixnum.Int64? mangaBytes,
    $fixnum.Int64? novelBytes,
    $fixnum.Int64? tempBytes,
    $fixnum.Int64? totalBytes,
  }) {
    final result = StorageStats._();
    if (videoBytes != null) result.videoBytes = videoBytes;
    if (mangaBytes != null) result.mangaBytes = mangaBytes;
    if (novelBytes != null) result.novelBytes = novelBytes;
    if (tempBytes != null) result.tempBytes = tempBytes;
    if (totalBytes != null) result.totalBytes = totalBytes;
    return result;
  }

  StorageStats._();

  factory StorageStats.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StorageStats()..mergeFromBuffer(data, registry);
  factory StorageStats.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StorageStats()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StorageStats',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: StorageStats.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'videoBytes')
    ..aInt64(2, _omitFieldNames ? '' : 'mangaBytes')
    ..aInt64(3, _omitFieldNames ? '' : 'novelBytes')
    ..aInt64(4, _omitFieldNames ? '' : 'tempBytes')
    ..aInt64(5, _omitFieldNames ? '' : 'totalBytes')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StorageStats clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StorageStats copyWith(void Function(StorageStats) updates) =>
      super.copyWith((message) => updates(message as StorageStats))
          as StorageStats;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StorageStats() / StorageStats.new instead')
  static StorageStats create() => StorageStats._();
  static $pb.GeneratedMessage $_createMessage() => StorageStats._();
  @$core.override
  StorageStats createEmptyInstance() => StorageStats._();
  @$core.pragma('dart2js:noInline')
  static StorageStats getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StorageStats>(
          StorageStats.$_createMessage);
  static StorageStats? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get videoBytes => $_getI64(0);
  @$pb.TagNumber(1)
  set videoBytes($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVideoBytes() => $_has(0);
  @$pb.TagNumber(1)
  void clearVideoBytes() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get mangaBytes => $_getI64(1);
  @$pb.TagNumber(2)
  set mangaBytes($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMangaBytes() => $_has(1);
  @$pb.TagNumber(2)
  void clearMangaBytes() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get novelBytes => $_getI64(2);
  @$pb.TagNumber(3)
  set novelBytes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNovelBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearNovelBytes() => $_clearField(3);

  /// Bytes occupied by in-progress downloads (partial files not yet completed).
  @$pb.TagNumber(4)
  $fixnum.Int64 get tempBytes => $_getI64(3);
  @$pb.TagNumber(4)
  set tempBytes($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTempBytes() => $_has(3);
  @$pb.TagNumber(4)
  void clearTempBytes() => $_clearField(4);

  /// Total of video + manga + novel + temp.
  @$pb.TagNumber(5)
  $fixnum.Int64 get totalBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set totalBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTotalBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearTotalBytes() => $_clearField(5);
}

class GetStorageStatsRequest extends $pb.GeneratedMessage {
  factory GetStorageStatsRequest({
    $core.String? downloadPath,
  }) {
    final result = GetStorageStatsRequest._();
    if (downloadPath != null) result.downloadPath = downloadPath;
    return result;
  }

  GetStorageStatsRequest._();

  factory GetStorageStatsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetStorageStatsRequest()..mergeFromBuffer(data, registry);
  factory GetStorageStatsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetStorageStatsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetStorageStatsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetStorageStatsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'downloadPath')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetStorageStatsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetStorageStatsRequest copyWith(
          void Function(GetStorageStatsRequest) updates) =>
      super.copyWith((message) => updates(message as GetStorageStatsRequest))
          as GetStorageStatsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetStorageStatsRequest() / GetStorageStatsRequest.new instead')
  static GetStorageStatsRequest create() => GetStorageStatsRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetStorageStatsRequest._();
  @$core.override
  GetStorageStatsRequest createEmptyInstance() => GetStorageStatsRequest._();
  @$core.pragma('dart2js:noInline')
  static GetStorageStatsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetStorageStatsRequest>(
          GetStorageStatsRequest.$_createMessage);
  static GetStorageStatsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get downloadPath => $_getSZ(0);
  @$pb.TagNumber(1)
  set downloadPath($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDownloadPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearDownloadPath() => $_clearField(1);
}

class GetStorageStatsResponse extends $pb.GeneratedMessage {
  factory GetStorageStatsResponse({
    StorageStats? stats,
  }) {
    final result = GetStorageStatsResponse._();
    if (stats != null) result.stats = stats;
    return result;
  }

  GetStorageStatsResponse._();

  factory GetStorageStatsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetStorageStatsResponse()..mergeFromBuffer(data, registry);
  factory GetStorageStatsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetStorageStatsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetStorageStatsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetStorageStatsResponse.$_createMessage)
    ..aOM<StorageStats>(1, _omitFieldNames ? '' : 'stats',
        subBuilder: StorageStats.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetStorageStatsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetStorageStatsResponse copyWith(
          void Function(GetStorageStatsResponse) updates) =>
      super.copyWith((message) => updates(message as GetStorageStatsResponse))
          as GetStorageStatsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetStorageStatsResponse() / GetStorageStatsResponse.new instead')
  static GetStorageStatsResponse create() => GetStorageStatsResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetStorageStatsResponse._();
  @$core.override
  GetStorageStatsResponse createEmptyInstance() => GetStorageStatsResponse._();
  @$core.pragma('dart2js:noInline')
  static GetStorageStatsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetStorageStatsResponse>(
          GetStorageStatsResponse.$_createMessage);
  static GetStorageStatsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  StorageStats get stats => $_getN(0);
  @$pb.TagNumber(1)
  set stats(StorageStats value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStats() => $_has(0);
  @$pb.TagNumber(1)
  void clearStats() => $_clearField(1);
  @$pb.TagNumber(1)
  StorageStats ensureStats() => $_ensure(0);
}

class SetDownloadPriorityRequest extends $pb.GeneratedMessage {
  factory SetDownloadPriorityRequest({
    $core.int? taskId,
    $core.int? priority,
  }) {
    final result = SetDownloadPriorityRequest._();
    if (taskId != null) result.taskId = taskId;
    if (priority != null) result.priority = priority;
    return result;
  }

  SetDownloadPriorityRequest._();

  factory SetDownloadPriorityRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadPriorityRequest()..mergeFromBuffer(data, registry);
  factory SetDownloadPriorityRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadPriorityRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetDownloadPriorityRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetDownloadPriorityRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..aI(2, _omitFieldNames ? '' : 'priority')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadPriorityRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadPriorityRequest copyWith(
          void Function(SetDownloadPriorityRequest) updates) =>
      super.copyWith(
              (message) => updates(message as SetDownloadPriorityRequest))
          as SetDownloadPriorityRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetDownloadPriorityRequest() / SetDownloadPriorityRequest.new instead')
  static SetDownloadPriorityRequest create() => SetDownloadPriorityRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetDownloadPriorityRequest._();
  @$core.override
  SetDownloadPriorityRequest createEmptyInstance() =>
      SetDownloadPriorityRequest._();
  @$core.pragma('dart2js:noInline')
  static SetDownloadPriorityRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetDownloadPriorityRequest>(
          SetDownloadPriorityRequest.$_createMessage);
  static SetDownloadPriorityRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get priority => $_getIZ(1);
  @$pb.TagNumber(2)
  set priority($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPriority() => $_has(1);
  @$pb.TagNumber(2)
  void clearPriority() => $_clearField(2);
}

class SetDownloadPriorityResponse extends $pb.GeneratedMessage {
  factory SetDownloadPriorityResponse({
    $core.String? message,
  }) {
    final result = SetDownloadPriorityResponse._();
    if (message != null) result.message = message;
    return result;
  }

  SetDownloadPriorityResponse._();

  factory SetDownloadPriorityResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadPriorityResponse()..mergeFromBuffer(data, registry);
  factory SetDownloadPriorityResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadPriorityResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetDownloadPriorityResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetDownloadPriorityResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadPriorityResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadPriorityResponse copyWith(
          void Function(SetDownloadPriorityResponse) updates) =>
      super.copyWith(
              (message) => updates(message as SetDownloadPriorityResponse))
          as SetDownloadPriorityResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetDownloadPriorityResponse() / SetDownloadPriorityResponse.new instead')
  static SetDownloadPriorityResponse create() =>
      SetDownloadPriorityResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetDownloadPriorityResponse._();
  @$core.override
  SetDownloadPriorityResponse createEmptyInstance() =>
      SetDownloadPriorityResponse._();
  @$core.pragma('dart2js:noInline')
  static SetDownloadPriorityResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetDownloadPriorityResponse>(
          SetDownloadPriorityResponse.$_createMessage);
  static SetDownloadPriorityResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class SetDownloadConcurrentRequest extends $pb.GeneratedMessage {
  factory SetDownloadConcurrentRequest({
    $core.int? maxConcurrent,
  }) {
    final result = SetDownloadConcurrentRequest._();
    if (maxConcurrent != null) result.maxConcurrent = maxConcurrent;
    return result;
  }

  SetDownloadConcurrentRequest._();

  factory SetDownloadConcurrentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadConcurrentRequest()..mergeFromBuffer(data, registry);
  factory SetDownloadConcurrentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadConcurrentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetDownloadConcurrentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetDownloadConcurrentRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'maxConcurrent')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadConcurrentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadConcurrentRequest copyWith(
          void Function(SetDownloadConcurrentRequest) updates) =>
      super.copyWith(
              (message) => updates(message as SetDownloadConcurrentRequest))
          as SetDownloadConcurrentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetDownloadConcurrentRequest() / SetDownloadConcurrentRequest.new instead')
  static SetDownloadConcurrentRequest create() =>
      SetDownloadConcurrentRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetDownloadConcurrentRequest._();
  @$core.override
  SetDownloadConcurrentRequest createEmptyInstance() =>
      SetDownloadConcurrentRequest._();
  @$core.pragma('dart2js:noInline')
  static SetDownloadConcurrentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetDownloadConcurrentRequest>(
          SetDownloadConcurrentRequest.$_createMessage);
  static SetDownloadConcurrentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get maxConcurrent => $_getIZ(0);
  @$pb.TagNumber(1)
  set maxConcurrent($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMaxConcurrent() => $_has(0);
  @$pb.TagNumber(1)
  void clearMaxConcurrent() => $_clearField(1);
}

class SetDownloadConcurrentResponse extends $pb.GeneratedMessage {
  factory SetDownloadConcurrentResponse({
    $core.String? message,
  }) {
    final result = SetDownloadConcurrentResponse._();
    if (message != null) result.message = message;
    return result;
  }

  SetDownloadConcurrentResponse._();

  factory SetDownloadConcurrentResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadConcurrentResponse()..mergeFromBuffer(data, registry);
  factory SetDownloadConcurrentResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetDownloadConcurrentResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetDownloadConcurrentResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetDownloadConcurrentResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadConcurrentResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetDownloadConcurrentResponse copyWith(
          void Function(SetDownloadConcurrentResponse) updates) =>
      super.copyWith(
              (message) => updates(message as SetDownloadConcurrentResponse))
          as SetDownloadConcurrentResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetDownloadConcurrentResponse() / SetDownloadConcurrentResponse.new instead')
  static SetDownloadConcurrentResponse create() =>
      SetDownloadConcurrentResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetDownloadConcurrentResponse._();
  @$core.override
  SetDownloadConcurrentResponse createEmptyInstance() =>
      SetDownloadConcurrentResponse._();
  @$core.pragma('dart2js:noInline')
  static SetDownloadConcurrentResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetDownloadConcurrentResponse>(
          SetDownloadConcurrentResponse.$_createMessage);
  static SetDownloadConcurrentResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

/// Reorders active/queued tasks. `ordered_task_ids` is the full desired order
/// (front = highest priority). The backend reassigns priorities accordingly.
class ReorderDownloadsRequest extends $pb.GeneratedMessage {
  factory ReorderDownloadsRequest({
    $core.Iterable<$core.int>? orderedTaskIds,
  }) {
    final result = ReorderDownloadsRequest._();
    if (orderedTaskIds != null) result.orderedTaskIds.addAll(orderedTaskIds);
    return result;
  }

  ReorderDownloadsRequest._();

  factory ReorderDownloadsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReorderDownloadsRequest()..mergeFromBuffer(data, registry);
  factory ReorderDownloadsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReorderDownloadsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReorderDownloadsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ReorderDownloadsRequest.$_createMessage)
    ..p<$core.int>(
        1, _omitFieldNames ? '' : 'orderedTaskIds', $pb.PbFieldType.K3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReorderDownloadsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReorderDownloadsRequest copyWith(
          void Function(ReorderDownloadsRequest) updates) =>
      super.copyWith((message) => updates(message as ReorderDownloadsRequest))
          as ReorderDownloadsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ReorderDownloadsRequest() / ReorderDownloadsRequest.new instead')
  static ReorderDownloadsRequest create() => ReorderDownloadsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ReorderDownloadsRequest._();
  @$core.override
  ReorderDownloadsRequest createEmptyInstance() => ReorderDownloadsRequest._();
  @$core.pragma('dart2js:noInline')
  static ReorderDownloadsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReorderDownloadsRequest>(
          ReorderDownloadsRequest.$_createMessage);
  static ReorderDownloadsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.int> get orderedTaskIds => $_getList(0);
}

class ReorderDownloadsResponse extends $pb.GeneratedMessage {
  factory ReorderDownloadsResponse({
    $core.String? message,
  }) {
    final result = ReorderDownloadsResponse._();
    if (message != null) result.message = message;
    return result;
  }

  ReorderDownloadsResponse._();

  factory ReorderDownloadsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReorderDownloadsResponse()..mergeFromBuffer(data, registry);
  factory ReorderDownloadsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReorderDownloadsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReorderDownloadsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ReorderDownloadsResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReorderDownloadsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReorderDownloadsResponse copyWith(
          void Function(ReorderDownloadsResponse) updates) =>
      super.copyWith((message) => updates(message as ReorderDownloadsResponse))
          as ReorderDownloadsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ReorderDownloadsResponse() / ReorderDownloadsResponse.new instead')
  static ReorderDownloadsResponse create() => ReorderDownloadsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ReorderDownloadsResponse._();
  @$core.override
  ReorderDownloadsResponse createEmptyInstance() =>
      ReorderDownloadsResponse._();
  @$core.pragma('dart2js:noInline')
  static ReorderDownloadsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReorderDownloadsResponse>(
          ReorderDownloadsResponse.$_createMessage);
  static ReorderDownloadsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class UpdateDownloadStatusRequest extends $pb.GeneratedMessage {
  factory UpdateDownloadStatusRequest({
    $core.int? taskId,
    $1.DownloadStatus? status,
    $core.String? savePath,
    $core.String? error,
  }) {
    final result = UpdateDownloadStatusRequest._();
    if (taskId != null) result.taskId = taskId;
    if (status != null) result.status = status;
    if (savePath != null) result.savePath = savePath;
    if (error != null) result.error = error;
    return result;
  }

  UpdateDownloadStatusRequest._();

  factory UpdateDownloadStatusRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateDownloadStatusRequest()..mergeFromBuffer(data, registry);
  factory UpdateDownloadStatusRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateDownloadStatusRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateDownloadStatusRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpdateDownloadStatusRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'taskId')
    ..aE<$1.DownloadStatus>(2, _omitFieldNames ? '' : 'status',
        enumValues: $1.DownloadStatus.values)
    ..aOS(3, _omitFieldNames ? '' : 'savePath')
    ..aOS(4, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateDownloadStatusRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateDownloadStatusRequest copyWith(
          void Function(UpdateDownloadStatusRequest) updates) =>
      super.copyWith(
              (message) => updates(message as UpdateDownloadStatusRequest))
          as UpdateDownloadStatusRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateDownloadStatusRequest() / UpdateDownloadStatusRequest.new instead')
  static UpdateDownloadStatusRequest create() =>
      UpdateDownloadStatusRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateDownloadStatusRequest._();
  @$core.override
  UpdateDownloadStatusRequest createEmptyInstance() =>
      UpdateDownloadStatusRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateDownloadStatusRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateDownloadStatusRequest>(
          UpdateDownloadStatusRequest.$_createMessage);
  static UpdateDownloadStatusRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get taskId => $_getIZ(0);
  @$pb.TagNumber(1)
  set taskId($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);

  @$pb.TagNumber(2)
  $1.DownloadStatus get status => $_getN(1);
  @$pb.TagNumber(2)
  set status($1.DownloadStatus value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get savePath => $_getSZ(2);
  @$pb.TagNumber(3)
  set savePath($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSavePath() => $_has(2);
  @$pb.TagNumber(3)
  void clearSavePath() => $_clearField(3);

  /// Optional failure reason reported by the frontend (e.g. FFmpeg
  /// conversion failed). Only meaningful with status FAILED.
  @$pb.TagNumber(4)
  $core.String get error => $_getSZ(3);
  @$pb.TagNumber(4)
  set error($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => $_clearField(4);
}

class UpdateDownloadStatusResponse extends $pb.GeneratedMessage {
  factory UpdateDownloadStatusResponse({
    $core.String? message,
  }) {
    final result = UpdateDownloadStatusResponse._();
    if (message != null) result.message = message;
    return result;
  }

  UpdateDownloadStatusResponse._();

  factory UpdateDownloadStatusResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateDownloadStatusResponse()..mergeFromBuffer(data, registry);
  factory UpdateDownloadStatusResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateDownloadStatusResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateDownloadStatusResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpdateDownloadStatusResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateDownloadStatusResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateDownloadStatusResponse copyWith(
          void Function(UpdateDownloadStatusResponse) updates) =>
      super.copyWith(
              (message) => updates(message as UpdateDownloadStatusResponse))
          as UpdateDownloadStatusResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateDownloadStatusResponse() / UpdateDownloadStatusResponse.new instead')
  static UpdateDownloadStatusResponse create() =>
      UpdateDownloadStatusResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateDownloadStatusResponse._();
  @$core.override
  UpdateDownloadStatusResponse createEmptyInstance() =>
      UpdateDownloadStatusResponse._();
  @$core.pragma('dart2js:noInline')
  static UpdateDownloadStatusResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateDownloadStatusResponse>(
          UpdateDownloadStatusResponse.$_createMessage);
  static UpdateDownloadStatusResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
