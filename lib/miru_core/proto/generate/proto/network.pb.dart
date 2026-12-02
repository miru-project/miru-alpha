// This is a generated file - do not edit.
//
// Generated from proto/network.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Network
class SetCookieRequest extends $pb.GeneratedMessage {
  factory SetCookieRequest({
    $core.String? cookie,
    $core.String? url,
  }) {
    final result = SetCookieRequest._();
    if (cookie != null) result.cookie = cookie;
    if (url != null) result.url = url;
    return result;
  }

  SetCookieRequest._();

  factory SetCookieRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetCookieRequest()..mergeFromBuffer(data, registry);
  factory SetCookieRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetCookieRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetCookieRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetCookieRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'cookie')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetCookieRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetCookieRequest copyWith(void Function(SetCookieRequest) updates) =>
      super.copyWith((message) => updates(message as SetCookieRequest))
          as SetCookieRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetCookieRequest() / SetCookieRequest.new instead')
  static SetCookieRequest create() => SetCookieRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetCookieRequest._();
  @$core.override
  SetCookieRequest createEmptyInstance() => SetCookieRequest._();
  @$core.pragma('dart2js:noInline')
  static SetCookieRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetCookieRequest>(
          SetCookieRequest.$_createMessage);
  static SetCookieRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get cookie => $_getSZ(0);
  @$pb.TagNumber(1)
  set cookie($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCookie() => $_has(0);
  @$pb.TagNumber(1)
  void clearCookie() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);
}

class SetCookieResponse extends $pb.GeneratedMessage {
  factory SetCookieResponse({
    $core.String? message,
  }) {
    final result = SetCookieResponse._();
    if (message != null) result.message = message;
    return result;
  }

  SetCookieResponse._();

  factory SetCookieResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetCookieResponse()..mergeFromBuffer(data, registry);
  factory SetCookieResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetCookieResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetCookieResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SetCookieResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetCookieResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetCookieResponse copyWith(void Function(SetCookieResponse) updates) =>
      super.copyWith((message) => updates(message as SetCookieResponse))
          as SetCookieResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetCookieResponse() / SetCookieResponse.new instead')
  static SetCookieResponse create() => SetCookieResponse._();
  static $pb.GeneratedMessage $_createMessage() => SetCookieResponse._();
  @$core.override
  SetCookieResponse createEmptyInstance() => SetCookieResponse._();
  @$core.pragma('dart2js:noInline')
  static SetCookieResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetCookieResponse>(
          SetCookieResponse.$_createMessage);
  static SetCookieResponse? _defaultInstance;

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
