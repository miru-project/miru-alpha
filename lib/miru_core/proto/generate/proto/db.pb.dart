// This is a generated file - do not edit.
//
// Generated from proto/db.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'db_model.pb.dart' as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// DB - Detail
class GetDetailRequest extends $pb.GeneratedMessage {
  factory GetDetailRequest({
    $core.String? package,
    $core.String? detailUrl,
  }) {
    final result = GetDetailRequest._();
    if (package != null) result.package = package;
    if (detailUrl != null) result.detailUrl = detailUrl;
    return result;
  }

  GetDetailRequest._();

  factory GetDetailRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDetailRequest()..mergeFromBuffer(data, registry);
  factory GetDetailRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDetailRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDetailRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetDetailRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'detailUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDetailRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDetailRequest copyWith(void Function(GetDetailRequest) updates) =>
      super.copyWith((message) => updates(message as GetDetailRequest))
          as GetDetailRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetDetailRequest() / GetDetailRequest.new instead')
  static GetDetailRequest create() => GetDetailRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetDetailRequest._();
  @$core.override
  GetDetailRequest createEmptyInstance() => GetDetailRequest._();
  @$core.pragma('dart2js:noInline')
  static GetDetailRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetDetailRequest>(
          GetDetailRequest.$_createMessage);
  static GetDetailRequest? _defaultInstance;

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

class GetDetailResponse extends $pb.GeneratedMessage {
  factory GetDetailResponse({
    $1.Detail? detail,
  }) {
    final result = GetDetailResponse._();
    if (detail != null) result.detail = detail;
    return result;
  }

  GetDetailResponse._();

  factory GetDetailResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDetailResponse()..mergeFromBuffer(data, registry);
  factory GetDetailResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetDetailResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetDetailResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetDetailResponse.$_createMessage)
    ..aOM<$1.Detail>(1, _omitFieldNames ? '' : 'detail',
        subBuilder: $1.Detail.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDetailResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetDetailResponse copyWith(void Function(GetDetailResponse) updates) =>
      super.copyWith((message) => updates(message as GetDetailResponse))
          as GetDetailResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetDetailResponse() / GetDetailResponse.new instead')
  static GetDetailResponse create() => GetDetailResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetDetailResponse._();
  @$core.override
  GetDetailResponse createEmptyInstance() => GetDetailResponse._();
  @$core.pragma('dart2js:noInline')
  static GetDetailResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetDetailResponse>(
          GetDetailResponse.$_createMessage);
  static GetDetailResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Detail get detail => $_getN(0);
  @$pb.TagNumber(1)
  set detail($1.Detail value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasDetail() => $_has(0);
  @$pb.TagNumber(1)
  void clearDetail() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Detail ensureDetail() => $_ensure(0);
}

class UpsertDetailRequest extends $pb.GeneratedMessage {
  factory UpsertDetailRequest({
    $core.String? title,
    $core.String? cover,
    $core.String? desc,
    $core.String? detailUrl,
    $core.String? package,
    $core.Iterable<$core.String>? downloaded,
    $core.String? episodes,
    $core.String? headers,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? trackIds,
    $core.Iterable<$core.String>? tags,
  }) {
    final result = UpsertDetailRequest._();
    if (title != null) result.title = title;
    if (cover != null) result.cover = cover;
    if (desc != null) result.desc = desc;
    if (detailUrl != null) result.detailUrl = detailUrl;
    if (package != null) result.package = package;
    if (downloaded != null) result.downloaded.addAll(downloaded);
    if (episodes != null) result.episodes = episodes;
    if (headers != null) result.headers = headers;
    if (trackIds != null) result.trackIds.addEntries(trackIds);
    if (tags != null) result.tags.addAll(tags);
    return result;
  }

  UpsertDetailRequest._();

  factory UpsertDetailRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertDetailRequest()..mergeFromBuffer(data, registry);
  factory UpsertDetailRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertDetailRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertDetailRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpsertDetailRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'cover')
    ..aOS(3, _omitFieldNames ? '' : 'desc')
    ..aOS(4, _omitFieldNames ? '' : 'detailUrl')
    ..aOS(5, _omitFieldNames ? '' : 'package')
    ..pPS(6, _omitFieldNames ? '' : 'downloaded')
    ..aOS(7, _omitFieldNames ? '' : 'episodes')
    ..aOS(8, _omitFieldNames ? '' : 'headers')
    ..m<$core.String, $core.String>(9, _omitFieldNames ? '' : 'trackIds',
        entryClassName: 'UpsertDetailRequest.TrackIdsEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..pPS(10, _omitFieldNames ? '' : 'tags')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertDetailRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertDetailRequest copyWith(void Function(UpsertDetailRequest) updates) =>
      super.copyWith((message) => updates(message as UpsertDetailRequest))
          as UpsertDetailRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use UpsertDetailRequest() / UpsertDetailRequest.new instead')
  static UpsertDetailRequest create() => UpsertDetailRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpsertDetailRequest._();
  @$core.override
  UpsertDetailRequest createEmptyInstance() => UpsertDetailRequest._();
  @$core.pragma('dart2js:noInline')
  static UpsertDetailRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertDetailRequest>(
          UpsertDetailRequest.$_createMessage);
  static UpsertDetailRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get cover => $_getSZ(1);
  @$pb.TagNumber(2)
  set cover($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCover() => $_has(1);
  @$pb.TagNumber(2)
  void clearCover() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get desc => $_getSZ(2);
  @$pb.TagNumber(3)
  set desc($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDesc() => $_has(2);
  @$pb.TagNumber(3)
  void clearDesc() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get detailUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set detailUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDetailUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearDetailUrl() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get package => $_getSZ(4);
  @$pb.TagNumber(5)
  set package($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPackage() => $_has(4);
  @$pb.TagNumber(5)
  void clearPackage() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get downloaded => $_getList(5);

  @$pb.TagNumber(7)
  $core.String get episodes => $_getSZ(6);
  @$pb.TagNumber(7)
  set episodes($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasEpisodes() => $_has(6);
  @$pb.TagNumber(7)
  void clearEpisodes() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get headers => $_getSZ(7);
  @$pb.TagNumber(8)
  set headers($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasHeaders() => $_has(7);
  @$pb.TagNumber(8)
  void clearHeaders() => $_clearField(8);

  @$pb.TagNumber(9)
  $pb.PbMap<$core.String, $core.String> get trackIds => $_getMap(8);

  @$pb.TagNumber(10)
  $pb.PbList<$core.String> get tags => $_getList(9);
}

class UpsertDetailResponse extends $pb.GeneratedMessage {
  factory UpsertDetailResponse({
    $1.Detail? detail,
  }) {
    final result = UpsertDetailResponse._();
    if (detail != null) result.detail = detail;
    return result;
  }

  UpsertDetailResponse._();

  factory UpsertDetailResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertDetailResponse()..mergeFromBuffer(data, registry);
  factory UpsertDetailResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertDetailResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertDetailResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpsertDetailResponse.$_createMessage)
    ..aOM<$1.Detail>(1, _omitFieldNames ? '' : 'detail',
        subBuilder: $1.Detail.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertDetailResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertDetailResponse copyWith(void Function(UpsertDetailResponse) updates) =>
      super.copyWith((message) => updates(message as UpsertDetailResponse))
          as UpsertDetailResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpsertDetailResponse() / UpsertDetailResponse.new instead')
  static UpsertDetailResponse create() => UpsertDetailResponse._();
  static $pb.GeneratedMessage $_createMessage() => UpsertDetailResponse._();
  @$core.override
  UpsertDetailResponse createEmptyInstance() => UpsertDetailResponse._();
  @$core.pragma('dart2js:noInline')
  static UpsertDetailResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertDetailResponse>(
          UpsertDetailResponse.$_createMessage);
  static UpsertDetailResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Detail get detail => $_getN(0);
  @$pb.TagNumber(1)
  set detail($1.Detail value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasDetail() => $_has(0);
  @$pb.TagNumber(1)
  void clearDetail() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Detail ensureDetail() => $_ensure(0);
}

/// DB - Favorite
class GetAllFavoriteRequest extends $pb.GeneratedMessage {
  factory GetAllFavoriteRequest() => GetAllFavoriteRequest._();

  GetAllFavoriteRequest._();

  factory GetAllFavoriteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteRequest()..mergeFromBuffer(data, registry);
  factory GetAllFavoriteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllFavoriteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllFavoriteRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteRequest copyWith(
          void Function(GetAllFavoriteRequest) updates) =>
      super.copyWith((message) => updates(message as GetAllFavoriteRequest))
          as GetAllFavoriteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllFavoriteRequest() / GetAllFavoriteRequest.new instead')
  static GetAllFavoriteRequest create() => GetAllFavoriteRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetAllFavoriteRequest._();
  @$core.override
  GetAllFavoriteRequest createEmptyInstance() => GetAllFavoriteRequest._();
  @$core.pragma('dart2js:noInline')
  static GetAllFavoriteRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllFavoriteRequest>(
          GetAllFavoriteRequest.$_createMessage);
  static GetAllFavoriteRequest? _defaultInstance;
}

class GetAllFavoriteResponse extends $pb.GeneratedMessage {
  factory GetAllFavoriteResponse({
    $core.Iterable<$1.Favorite>? favorites,
  }) {
    final result = GetAllFavoriteResponse._();
    if (favorites != null) result.favorites.addAll(favorites);
    return result;
  }

  GetAllFavoriteResponse._();

  factory GetAllFavoriteResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteResponse()..mergeFromBuffer(data, registry);
  factory GetAllFavoriteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllFavoriteResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllFavoriteResponse.$_createMessage)
    ..pPM<$1.Favorite>(1, _omitFieldNames ? '' : 'favorites',
        subBuilder: $1.Favorite.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteResponse copyWith(
          void Function(GetAllFavoriteResponse) updates) =>
      super.copyWith((message) => updates(message as GetAllFavoriteResponse))
          as GetAllFavoriteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllFavoriteResponse() / GetAllFavoriteResponse.new instead')
  static GetAllFavoriteResponse create() => GetAllFavoriteResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetAllFavoriteResponse._();
  @$core.override
  GetAllFavoriteResponse createEmptyInstance() => GetAllFavoriteResponse._();
  @$core.pragma('dart2js:noInline')
  static GetAllFavoriteResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllFavoriteResponse>(
          GetAllFavoriteResponse.$_createMessage);
  static GetAllFavoriteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.Favorite> get favorites => $_getList(0);
}

class GetFavoriteByPackageAndUrlRequest extends $pb.GeneratedMessage {
  factory GetFavoriteByPackageAndUrlRequest({
    $core.String? package,
    $core.String? url,
  }) {
    final result = GetFavoriteByPackageAndUrlRequest._();
    if (package != null) result.package = package;
    if (url != null) result.url = url;
    return result;
  }

  GetFavoriteByPackageAndUrlRequest._();

  factory GetFavoriteByPackageAndUrlRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteByPackageAndUrlRequest()..mergeFromBuffer(data, registry);
  factory GetFavoriteByPackageAndUrlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteByPackageAndUrlRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteByPackageAndUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteByPackageAndUrlRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteByPackageAndUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteByPackageAndUrlRequest copyWith(
          void Function(GetFavoriteByPackageAndUrlRequest) updates) =>
      super.copyWith((message) =>
              updates(message as GetFavoriteByPackageAndUrlRequest))
          as GetFavoriteByPackageAndUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteByPackageAndUrlRequest() / GetFavoriteByPackageAndUrlRequest.new instead')
  static GetFavoriteByPackageAndUrlRequest create() =>
      GetFavoriteByPackageAndUrlRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteByPackageAndUrlRequest._();
  @$core.override
  GetFavoriteByPackageAndUrlRequest createEmptyInstance() =>
      GetFavoriteByPackageAndUrlRequest._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteByPackageAndUrlRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetFavoriteByPackageAndUrlRequest>(
          GetFavoriteByPackageAndUrlRequest.$_createMessage);
  static GetFavoriteByPackageAndUrlRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);
}

class GetFavoriteByPackageAndUrlResponse extends $pb.GeneratedMessage {
  factory GetFavoriteByPackageAndUrlResponse({
    $1.Favorite? favorite,
  }) {
    final result = GetFavoriteByPackageAndUrlResponse._();
    if (favorite != null) result.favorite = favorite;
    return result;
  }

  GetFavoriteByPackageAndUrlResponse._();

  factory GetFavoriteByPackageAndUrlResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteByPackageAndUrlResponse()..mergeFromBuffer(data, registry);
  factory GetFavoriteByPackageAndUrlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteByPackageAndUrlResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteByPackageAndUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteByPackageAndUrlResponse.$_createMessage)
    ..aOM<$1.Favorite>(1, _omitFieldNames ? '' : 'favorite',
        subBuilder: $1.Favorite.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteByPackageAndUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteByPackageAndUrlResponse copyWith(
          void Function(GetFavoriteByPackageAndUrlResponse) updates) =>
      super.copyWith((message) =>
              updates(message as GetFavoriteByPackageAndUrlResponse))
          as GetFavoriteByPackageAndUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteByPackageAndUrlResponse() / GetFavoriteByPackageAndUrlResponse.new instead')
  static GetFavoriteByPackageAndUrlResponse create() =>
      GetFavoriteByPackageAndUrlResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteByPackageAndUrlResponse._();
  @$core.override
  GetFavoriteByPackageAndUrlResponse createEmptyInstance() =>
      GetFavoriteByPackageAndUrlResponse._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteByPackageAndUrlResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetFavoriteByPackageAndUrlResponse>(
          GetFavoriteByPackageAndUrlResponse.$_createMessage);
  static GetFavoriteByPackageAndUrlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Favorite get favorite => $_getN(0);
  @$pb.TagNumber(1)
  set favorite($1.Favorite value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasFavorite() => $_has(0);
  @$pb.TagNumber(1)
  void clearFavorite() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Favorite ensureFavorite() => $_ensure(0);
}

class PutFavoriteByIndexRequest extends $pb.GeneratedMessage {
  factory PutFavoriteByIndexRequest({
    $core.Iterable<$1.FavoriteGroup>? groups,
  }) {
    final result = PutFavoriteByIndexRequest._();
    if (groups != null) result.groups.addAll(groups);
    return result;
  }

  PutFavoriteByIndexRequest._();

  factory PutFavoriteByIndexRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteByIndexRequest()..mergeFromBuffer(data, registry);
  factory PutFavoriteByIndexRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteByIndexRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteByIndexRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteByIndexRequest.$_createMessage)
    ..pPM<$1.FavoriteGroup>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: $1.FavoriteGroup.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteByIndexRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteByIndexRequest copyWith(
          void Function(PutFavoriteByIndexRequest) updates) =>
      super.copyWith((message) => updates(message as PutFavoriteByIndexRequest))
          as PutFavoriteByIndexRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PutFavoriteByIndexRequest() / PutFavoriteByIndexRequest.new instead')
  static PutFavoriteByIndexRequest create() => PutFavoriteByIndexRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      PutFavoriteByIndexRequest._();
  @$core.override
  PutFavoriteByIndexRequest createEmptyInstance() =>
      PutFavoriteByIndexRequest._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteByIndexRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteByIndexRequest>(
          PutFavoriteByIndexRequest.$_createMessage);
  static PutFavoriteByIndexRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.FavoriteGroup> get groups => $_getList(0);
}

class PutFavoriteByIndexResponse extends $pb.GeneratedMessage {
  factory PutFavoriteByIndexResponse({
    $core.String? message,
  }) {
    final result = PutFavoriteByIndexResponse._();
    if (message != null) result.message = message;
    return result;
  }

  PutFavoriteByIndexResponse._();

  factory PutFavoriteByIndexResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteByIndexResponse()..mergeFromBuffer(data, registry);
  factory PutFavoriteByIndexResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteByIndexResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteByIndexResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteByIndexResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteByIndexResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteByIndexResponse copyWith(
          void Function(PutFavoriteByIndexResponse) updates) =>
      super.copyWith(
              (message) => updates(message as PutFavoriteByIndexResponse))
          as PutFavoriteByIndexResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PutFavoriteByIndexResponse() / PutFavoriteByIndexResponse.new instead')
  static PutFavoriteByIndexResponse create() => PutFavoriteByIndexResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      PutFavoriteByIndexResponse._();
  @$core.override
  PutFavoriteByIndexResponse createEmptyInstance() =>
      PutFavoriteByIndexResponse._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteByIndexResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteByIndexResponse>(
          PutFavoriteByIndexResponse.$_createMessage);
  static PutFavoriteByIndexResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class PutFavoriteRequest extends $pb.GeneratedMessage {
  factory PutFavoriteRequest({
    $core.String? package,
    $core.String? url,
    $core.String? type,
    $core.String? title,
    $core.String? cover,
  }) {
    final result = PutFavoriteRequest._();
    if (package != null) result.package = package;
    if (url != null) result.url = url;
    if (type != null) result.type = type;
    if (title != null) result.title = title;
    if (cover != null) result.cover = cover;
    return result;
  }

  PutFavoriteRequest._();

  factory PutFavoriteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteRequest()..mergeFromBuffer(data, registry);
  factory PutFavoriteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(3, _omitFieldNames ? '' : 'type')
    ..aOS(4, _omitFieldNames ? '' : 'title')
    ..aOS(5, _omitFieldNames ? '' : 'cover')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteRequest copyWith(void Function(PutFavoriteRequest) updates) =>
      super.copyWith((message) => updates(message as PutFavoriteRequest))
          as PutFavoriteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutFavoriteRequest() / PutFavoriteRequest.new instead')
  static PutFavoriteRequest create() => PutFavoriteRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutFavoriteRequest._();
  @$core.override
  PutFavoriteRequest createEmptyInstance() => PutFavoriteRequest._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteRequest>(
          PutFavoriteRequest.$_createMessage);
  static PutFavoriteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get type => $_getSZ(2);
  @$pb.TagNumber(3)
  set type($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasType() => $_has(2);
  @$pb.TagNumber(3)
  void clearType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get title => $_getSZ(3);
  @$pb.TagNumber(4)
  set title($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTitle() => $_has(3);
  @$pb.TagNumber(4)
  void clearTitle() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get cover => $_getSZ(4);
  @$pb.TagNumber(5)
  set cover($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCover() => $_has(4);
  @$pb.TagNumber(5)
  void clearCover() => $_clearField(5);
}

class PutFavoriteResponse extends $pb.GeneratedMessage {
  factory PutFavoriteResponse({
    $1.Favorite? favorite,
  }) {
    final result = PutFavoriteResponse._();
    if (favorite != null) result.favorite = favorite;
    return result;
  }

  PutFavoriteResponse._();

  factory PutFavoriteResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteResponse()..mergeFromBuffer(data, registry);
  factory PutFavoriteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteResponse.$_createMessage)
    ..aOM<$1.Favorite>(1, _omitFieldNames ? '' : 'favorite',
        subBuilder: $1.Favorite.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteResponse copyWith(void Function(PutFavoriteResponse) updates) =>
      super.copyWith((message) => updates(message as PutFavoriteResponse))
          as PutFavoriteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use PutFavoriteResponse() / PutFavoriteResponse.new instead')
  static PutFavoriteResponse create() => PutFavoriteResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutFavoriteResponse._();
  @$core.override
  PutFavoriteResponse createEmptyInstance() => PutFavoriteResponse._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteResponse>(
          PutFavoriteResponse.$_createMessage);
  static PutFavoriteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Favorite get favorite => $_getN(0);
  @$pb.TagNumber(1)
  set favorite($1.Favorite value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasFavorite() => $_has(0);
  @$pb.TagNumber(1)
  void clearFavorite() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Favorite ensureFavorite() => $_ensure(0);
}

class DeleteFavoriteRequest extends $pb.GeneratedMessage {
  factory DeleteFavoriteRequest({
    $core.String? url,
    $core.String? package,
  }) {
    final result = DeleteFavoriteRequest._();
    if (url != null) result.url = url;
    if (package != null) result.package = package;
    return result;
  }

  DeleteFavoriteRequest._();

  factory DeleteFavoriteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteRequest()..mergeFromBuffer(data, registry);
  factory DeleteFavoriteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteFavoriteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteFavoriteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'package')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteRequest copyWith(
          void Function(DeleteFavoriteRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteFavoriteRequest))
          as DeleteFavoriteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteFavoriteRequest() / DeleteFavoriteRequest.new instead')
  static DeleteFavoriteRequest create() => DeleteFavoriteRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteFavoriteRequest._();
  @$core.override
  DeleteFavoriteRequest createEmptyInstance() => DeleteFavoriteRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteFavoriteRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteFavoriteRequest>(
          DeleteFavoriteRequest.$_createMessage);
  static DeleteFavoriteRequest? _defaultInstance;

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
}

class DeleteFavoriteResponse extends $pb.GeneratedMessage {
  factory DeleteFavoriteResponse({
    $core.String? message,
  }) {
    final result = DeleteFavoriteResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteFavoriteResponse._();

  factory DeleteFavoriteResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteResponse()..mergeFromBuffer(data, registry);
  factory DeleteFavoriteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteFavoriteResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteFavoriteResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteResponse copyWith(
          void Function(DeleteFavoriteResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteFavoriteResponse))
          as DeleteFavoriteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteFavoriteResponse() / DeleteFavoriteResponse.new instead')
  static DeleteFavoriteResponse create() => DeleteFavoriteResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteFavoriteResponse._();
  @$core.override
  DeleteFavoriteResponse createEmptyInstance() => DeleteFavoriteResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteFavoriteResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteFavoriteResponse>(
          DeleteFavoriteResponse.$_createMessage);
  static DeleteFavoriteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

/// Favorite Groups
class GetFavoriteGroupsByIdRequest extends $pb.GeneratedMessage {
  factory GetFavoriteGroupsByIdRequest({
    $core.int? id,
  }) {
    final result = GetFavoriteGroupsByIdRequest._();
    if (id != null) result.id = id;
    return result;
  }

  GetFavoriteGroupsByIdRequest._();

  factory GetFavoriteGroupsByIdRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByIdRequest()..mergeFromBuffer(data, registry);
  factory GetFavoriteGroupsByIdRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByIdRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteGroupsByIdRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteGroupsByIdRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByIdRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByIdRequest copyWith(
          void Function(GetFavoriteGroupsByIdRequest) updates) =>
      super.copyWith(
              (message) => updates(message as GetFavoriteGroupsByIdRequest))
          as GetFavoriteGroupsByIdRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteGroupsByIdRequest() / GetFavoriteGroupsByIdRequest.new instead')
  static GetFavoriteGroupsByIdRequest create() =>
      GetFavoriteGroupsByIdRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteGroupsByIdRequest._();
  @$core.override
  GetFavoriteGroupsByIdRequest createEmptyInstance() =>
      GetFavoriteGroupsByIdRequest._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteGroupsByIdRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetFavoriteGroupsByIdRequest>(
          GetFavoriteGroupsByIdRequest.$_createMessage);
  static GetFavoriteGroupsByIdRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get id => $_getIZ(0);
  @$pb.TagNumber(1)
  set id($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class GetFavoriteGroupsByIdResponse extends $pb.GeneratedMessage {
  factory GetFavoriteGroupsByIdResponse({
    $core.Iterable<$1.FavoriteGroup>? groups,
  }) {
    final result = GetFavoriteGroupsByIdResponse._();
    if (groups != null) result.groups.addAll(groups);
    return result;
  }

  GetFavoriteGroupsByIdResponse._();

  factory GetFavoriteGroupsByIdResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByIdResponse()..mergeFromBuffer(data, registry);
  factory GetFavoriteGroupsByIdResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByIdResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteGroupsByIdResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteGroupsByIdResponse.$_createMessage)
    ..pPM<$1.FavoriteGroup>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: $1.FavoriteGroup.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByIdResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByIdResponse copyWith(
          void Function(GetFavoriteGroupsByIdResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetFavoriteGroupsByIdResponse))
          as GetFavoriteGroupsByIdResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteGroupsByIdResponse() / GetFavoriteGroupsByIdResponse.new instead')
  static GetFavoriteGroupsByIdResponse create() =>
      GetFavoriteGroupsByIdResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteGroupsByIdResponse._();
  @$core.override
  GetFavoriteGroupsByIdResponse createEmptyInstance() =>
      GetFavoriteGroupsByIdResponse._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteGroupsByIdResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetFavoriteGroupsByIdResponse>(
          GetFavoriteGroupsByIdResponse.$_createMessage);
  static GetFavoriteGroupsByIdResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.FavoriteGroup> get groups => $_getList(0);
}

class GetAllFavoriteGroupRequest extends $pb.GeneratedMessage {
  factory GetAllFavoriteGroupRequest() => GetAllFavoriteGroupRequest._();

  GetAllFavoriteGroupRequest._();

  factory GetAllFavoriteGroupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteGroupRequest()..mergeFromBuffer(data, registry);
  factory GetAllFavoriteGroupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteGroupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllFavoriteGroupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllFavoriteGroupRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteGroupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteGroupRequest copyWith(
          void Function(GetAllFavoriteGroupRequest) updates) =>
      super.copyWith(
              (message) => updates(message as GetAllFavoriteGroupRequest))
          as GetAllFavoriteGroupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllFavoriteGroupRequest() / GetAllFavoriteGroupRequest.new instead')
  static GetAllFavoriteGroupRequest create() => GetAllFavoriteGroupRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetAllFavoriteGroupRequest._();
  @$core.override
  GetAllFavoriteGroupRequest createEmptyInstance() =>
      GetAllFavoriteGroupRequest._();
  @$core.pragma('dart2js:noInline')
  static GetAllFavoriteGroupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllFavoriteGroupRequest>(
          GetAllFavoriteGroupRequest.$_createMessage);
  static GetAllFavoriteGroupRequest? _defaultInstance;
}

class GetAllFavoriteGroupResponse extends $pb.GeneratedMessage {
  factory GetAllFavoriteGroupResponse({
    $core.Iterable<$1.FavoriteGroup>? groups,
  }) {
    final result = GetAllFavoriteGroupResponse._();
    if (groups != null) result.groups.addAll(groups);
    return result;
  }

  GetAllFavoriteGroupResponse._();

  factory GetAllFavoriteGroupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteGroupResponse()..mergeFromBuffer(data, registry);
  factory GetAllFavoriteGroupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetAllFavoriteGroupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetAllFavoriteGroupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetAllFavoriteGroupResponse.$_createMessage)
    ..pPM<$1.FavoriteGroup>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: $1.FavoriteGroup.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteGroupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetAllFavoriteGroupResponse copyWith(
          void Function(GetAllFavoriteGroupResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetAllFavoriteGroupResponse))
          as GetAllFavoriteGroupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetAllFavoriteGroupResponse() / GetAllFavoriteGroupResponse.new instead')
  static GetAllFavoriteGroupResponse create() =>
      GetAllFavoriteGroupResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetAllFavoriteGroupResponse._();
  @$core.override
  GetAllFavoriteGroupResponse createEmptyInstance() =>
      GetAllFavoriteGroupResponse._();
  @$core.pragma('dart2js:noInline')
  static GetAllFavoriteGroupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetAllFavoriteGroupResponse>(
          GetAllFavoriteGroupResponse.$_createMessage);
  static GetAllFavoriteGroupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.FavoriteGroup> get groups => $_getList(0);
}

class PutFavoriteGroupRequest extends $pb.GeneratedMessage {
  factory PutFavoriteGroupRequest({
    $core.String? name,
    $core.Iterable<$core.int>? items,
  }) {
    final result = PutFavoriteGroupRequest._();
    if (name != null) result.name = name;
    if (items != null) result.items.addAll(items);
    return result;
  }

  PutFavoriteGroupRequest._();

  factory PutFavoriteGroupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteGroupRequest()..mergeFromBuffer(data, registry);
  factory PutFavoriteGroupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteGroupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteGroupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteGroupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..p<$core.int>(2, _omitFieldNames ? '' : 'items', $pb.PbFieldType.K3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteGroupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteGroupRequest copyWith(
          void Function(PutFavoriteGroupRequest) updates) =>
      super.copyWith((message) => updates(message as PutFavoriteGroupRequest))
          as PutFavoriteGroupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PutFavoriteGroupRequest() / PutFavoriteGroupRequest.new instead')
  static PutFavoriteGroupRequest create() => PutFavoriteGroupRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutFavoriteGroupRequest._();
  @$core.override
  PutFavoriteGroupRequest createEmptyInstance() => PutFavoriteGroupRequest._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteGroupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteGroupRequest>(
          PutFavoriteGroupRequest.$_createMessage);
  static PutFavoriteGroupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.int> get items => $_getList(1);
}

class PutFavoriteGroupResponse extends $pb.GeneratedMessage {
  factory PutFavoriteGroupResponse({
    $1.FavoriteGroup? group,
  }) {
    final result = PutFavoriteGroupResponse._();
    if (group != null) result.group = group;
    return result;
  }

  PutFavoriteGroupResponse._();

  factory PutFavoriteGroupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteGroupResponse()..mergeFromBuffer(data, registry);
  factory PutFavoriteGroupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFavoriteGroupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFavoriteGroupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutFavoriteGroupResponse.$_createMessage)
    ..aOM<$1.FavoriteGroup>(1, _omitFieldNames ? '' : 'group',
        subBuilder: $1.FavoriteGroup.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteGroupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFavoriteGroupResponse copyWith(
          void Function(PutFavoriteGroupResponse) updates) =>
      super.copyWith((message) => updates(message as PutFavoriteGroupResponse))
          as PutFavoriteGroupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PutFavoriteGroupResponse() / PutFavoriteGroupResponse.new instead')
  static PutFavoriteGroupResponse create() => PutFavoriteGroupResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutFavoriteGroupResponse._();
  @$core.override
  PutFavoriteGroupResponse createEmptyInstance() =>
      PutFavoriteGroupResponse._();
  @$core.pragma('dart2js:noInline')
  static PutFavoriteGroupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutFavoriteGroupResponse>(
          PutFavoriteGroupResponse.$_createMessage);
  static PutFavoriteGroupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.FavoriteGroup get group => $_getN(0);
  @$pb.TagNumber(1)
  set group($1.FavoriteGroup value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasGroup() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroup() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.FavoriteGroup ensureGroup() => $_ensure(0);
}

class RenameFavoriteGroupRequest extends $pb.GeneratedMessage {
  factory RenameFavoriteGroupRequest({
    $core.String? oldName,
    $core.String? newName,
  }) {
    final result = RenameFavoriteGroupRequest._();
    if (oldName != null) result.oldName = oldName;
    if (newName != null) result.newName = newName;
    return result;
  }

  RenameFavoriteGroupRequest._();

  factory RenameFavoriteGroupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameFavoriteGroupRequest()..mergeFromBuffer(data, registry);
  factory RenameFavoriteGroupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameFavoriteGroupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RenameFavoriteGroupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RenameFavoriteGroupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'oldName')
    ..aOS(2, _omitFieldNames ? '' : 'newName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameFavoriteGroupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameFavoriteGroupRequest copyWith(
          void Function(RenameFavoriteGroupRequest) updates) =>
      super.copyWith(
              (message) => updates(message as RenameFavoriteGroupRequest))
          as RenameFavoriteGroupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RenameFavoriteGroupRequest() / RenameFavoriteGroupRequest.new instead')
  static RenameFavoriteGroupRequest create() => RenameFavoriteGroupRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      RenameFavoriteGroupRequest._();
  @$core.override
  RenameFavoriteGroupRequest createEmptyInstance() =>
      RenameFavoriteGroupRequest._();
  @$core.pragma('dart2js:noInline')
  static RenameFavoriteGroupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RenameFavoriteGroupRequest>(
          RenameFavoriteGroupRequest.$_createMessage);
  static RenameFavoriteGroupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get oldName => $_getSZ(0);
  @$pb.TagNumber(1)
  set oldName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOldName() => $_has(0);
  @$pb.TagNumber(1)
  void clearOldName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get newName => $_getSZ(1);
  @$pb.TagNumber(2)
  set newName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNewName() => $_has(1);
  @$pb.TagNumber(2)
  void clearNewName() => $_clearField(2);
}

class RenameFavoriteGroupResponse extends $pb.GeneratedMessage {
  factory RenameFavoriteGroupResponse({
    $core.String? message,
  }) {
    final result = RenameFavoriteGroupResponse._();
    if (message != null) result.message = message;
    return result;
  }

  RenameFavoriteGroupResponse._();

  factory RenameFavoriteGroupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameFavoriteGroupResponse()..mergeFromBuffer(data, registry);
  factory RenameFavoriteGroupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameFavoriteGroupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RenameFavoriteGroupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RenameFavoriteGroupResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameFavoriteGroupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameFavoriteGroupResponse copyWith(
          void Function(RenameFavoriteGroupResponse) updates) =>
      super.copyWith(
              (message) => updates(message as RenameFavoriteGroupResponse))
          as RenameFavoriteGroupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RenameFavoriteGroupResponse() / RenameFavoriteGroupResponse.new instead')
  static RenameFavoriteGroupResponse create() =>
      RenameFavoriteGroupResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      RenameFavoriteGroupResponse._();
  @$core.override
  RenameFavoriteGroupResponse createEmptyInstance() =>
      RenameFavoriteGroupResponse._();
  @$core.pragma('dart2js:noInline')
  static RenameFavoriteGroupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RenameFavoriteGroupResponse>(
          RenameFavoriteGroupResponse.$_createMessage);
  static RenameFavoriteGroupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class DeleteFavoriteGroupRequest extends $pb.GeneratedMessage {
  factory DeleteFavoriteGroupRequest({
    $core.Iterable<$core.String>? names,
  }) {
    final result = DeleteFavoriteGroupRequest._();
    if (names != null) result.names.addAll(names);
    return result;
  }

  DeleteFavoriteGroupRequest._();

  factory DeleteFavoriteGroupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteGroupRequest()..mergeFromBuffer(data, registry);
  factory DeleteFavoriteGroupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteGroupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteFavoriteGroupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteFavoriteGroupRequest.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'names')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteGroupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteGroupRequest copyWith(
          void Function(DeleteFavoriteGroupRequest) updates) =>
      super.copyWith(
              (message) => updates(message as DeleteFavoriteGroupRequest))
          as DeleteFavoriteGroupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteFavoriteGroupRequest() / DeleteFavoriteGroupRequest.new instead')
  static DeleteFavoriteGroupRequest create() => DeleteFavoriteGroupRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteFavoriteGroupRequest._();
  @$core.override
  DeleteFavoriteGroupRequest createEmptyInstance() =>
      DeleteFavoriteGroupRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteFavoriteGroupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteFavoriteGroupRequest>(
          DeleteFavoriteGroupRequest.$_createMessage);
  static DeleteFavoriteGroupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get names => $_getList(0);
}

class DeleteFavoriteGroupResponse extends $pb.GeneratedMessage {
  factory DeleteFavoriteGroupResponse({
    $core.String? message,
  }) {
    final result = DeleteFavoriteGroupResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteFavoriteGroupResponse._();

  factory DeleteFavoriteGroupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteGroupResponse()..mergeFromBuffer(data, registry);
  factory DeleteFavoriteGroupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteFavoriteGroupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteFavoriteGroupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteFavoriteGroupResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteGroupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteFavoriteGroupResponse copyWith(
          void Function(DeleteFavoriteGroupResponse) updates) =>
      super.copyWith(
              (message) => updates(message as DeleteFavoriteGroupResponse))
          as DeleteFavoriteGroupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteFavoriteGroupResponse() / DeleteFavoriteGroupResponse.new instead')
  static DeleteFavoriteGroupResponse create() =>
      DeleteFavoriteGroupResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteFavoriteGroupResponse._();
  @$core.override
  DeleteFavoriteGroupResponse createEmptyInstance() =>
      DeleteFavoriteGroupResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteFavoriteGroupResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteFavoriteGroupResponse>(
          DeleteFavoriteGroupResponse.$_createMessage);
  static DeleteFavoriteGroupResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class GetFavoriteGroupsByFavoriteRequest extends $pb.GeneratedMessage {
  factory GetFavoriteGroupsByFavoriteRequest({
    $core.String? package,
    $core.String? url,
  }) {
    final result = GetFavoriteGroupsByFavoriteRequest._();
    if (package != null) result.package = package;
    if (url != null) result.url = url;
    return result;
  }

  GetFavoriteGroupsByFavoriteRequest._();

  factory GetFavoriteGroupsByFavoriteRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByFavoriteRequest()..mergeFromBuffer(data, registry);
  factory GetFavoriteGroupsByFavoriteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByFavoriteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteGroupsByFavoriteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteGroupsByFavoriteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByFavoriteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByFavoriteRequest copyWith(
          void Function(GetFavoriteGroupsByFavoriteRequest) updates) =>
      super.copyWith((message) =>
              updates(message as GetFavoriteGroupsByFavoriteRequest))
          as GetFavoriteGroupsByFavoriteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteGroupsByFavoriteRequest() / GetFavoriteGroupsByFavoriteRequest.new instead')
  static GetFavoriteGroupsByFavoriteRequest create() =>
      GetFavoriteGroupsByFavoriteRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteGroupsByFavoriteRequest._();
  @$core.override
  GetFavoriteGroupsByFavoriteRequest createEmptyInstance() =>
      GetFavoriteGroupsByFavoriteRequest._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteGroupsByFavoriteRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetFavoriteGroupsByFavoriteRequest>(
          GetFavoriteGroupsByFavoriteRequest.$_createMessage);
  static GetFavoriteGroupsByFavoriteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);
}

class GetFavoriteGroupsByFavoriteResponse extends $pb.GeneratedMessage {
  factory GetFavoriteGroupsByFavoriteResponse({
    $core.Iterable<$1.FavoriteGroup>? groups,
  }) {
    final result = GetFavoriteGroupsByFavoriteResponse._();
    if (groups != null) result.groups.addAll(groups);
    return result;
  }

  GetFavoriteGroupsByFavoriteResponse._();

  factory GetFavoriteGroupsByFavoriteResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByFavoriteResponse()..mergeFromBuffer(data, registry);
  factory GetFavoriteGroupsByFavoriteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFavoriteGroupsByFavoriteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFavoriteGroupsByFavoriteResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetFavoriteGroupsByFavoriteResponse.$_createMessage)
    ..pPM<$1.FavoriteGroup>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: $1.FavoriteGroup.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByFavoriteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFavoriteGroupsByFavoriteResponse copyWith(
          void Function(GetFavoriteGroupsByFavoriteResponse) updates) =>
      super.copyWith((message) =>
              updates(message as GetFavoriteGroupsByFavoriteResponse))
          as GetFavoriteGroupsByFavoriteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetFavoriteGroupsByFavoriteResponse() / GetFavoriteGroupsByFavoriteResponse.new instead')
  static GetFavoriteGroupsByFavoriteResponse create() =>
      GetFavoriteGroupsByFavoriteResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetFavoriteGroupsByFavoriteResponse._();
  @$core.override
  GetFavoriteGroupsByFavoriteResponse createEmptyInstance() =>
      GetFavoriteGroupsByFavoriteResponse._();
  @$core.pragma('dart2js:noInline')
  static GetFavoriteGroupsByFavoriteResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetFavoriteGroupsByFavoriteResponse>(
          GetFavoriteGroupsByFavoriteResponse.$_createMessage);
  static GetFavoriteGroupsByFavoriteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.FavoriteGroup> get groups => $_getList(0);
}

/// History
class GetHistoriesByTypeRequest extends $pb.GeneratedMessage {
  factory GetHistoriesByTypeRequest({
    $core.String? type,
    $core.int? page,
    $core.int? pageSize,
  }) {
    final result = GetHistoriesByTypeRequest._();
    if (type != null) result.type = type;
    if (page != null) result.page = page;
    if (pageSize != null) result.pageSize = pageSize;
    return result;
  }

  GetHistoriesByTypeRequest._();

  factory GetHistoriesByTypeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoriesByTypeRequest()..mergeFromBuffer(data, registry);
  factory GetHistoriesByTypeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoriesByTypeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistoriesByTypeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetHistoriesByTypeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'type')
    ..aI(2, _omitFieldNames ? '' : 'page')
    ..aI(3, _omitFieldNames ? '' : 'pageSize')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoriesByTypeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoriesByTypeRequest copyWith(
          void Function(GetHistoriesByTypeRequest) updates) =>
      super.copyWith((message) => updates(message as GetHistoriesByTypeRequest))
          as GetHistoriesByTypeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistoriesByTypeRequest() / GetHistoriesByTypeRequest.new instead')
  static GetHistoriesByTypeRequest create() => GetHistoriesByTypeRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistoriesByTypeRequest._();
  @$core.override
  GetHistoriesByTypeRequest createEmptyInstance() =>
      GetHistoriesByTypeRequest._();
  @$core.pragma('dart2js:noInline')
  static GetHistoriesByTypeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetHistoriesByTypeRequest>(
          GetHistoriesByTypeRequest.$_createMessage);
  static GetHistoriesByTypeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get type => $_getSZ(0);
  @$pb.TagNumber(1)
  set type($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasType() => $_has(0);
  @$pb.TagNumber(1)
  void clearType() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get page => $_getIZ(1);
  @$pb.TagNumber(2)
  set page($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPage() => $_has(1);
  @$pb.TagNumber(2)
  void clearPage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get pageSize => $_getIZ(2);
  @$pb.TagNumber(3)
  set pageSize($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPageSize() => $_has(2);
  @$pb.TagNumber(3)
  void clearPageSize() => $_clearField(3);
}

class GetHistoriesByTypeResponse extends $pb.GeneratedMessage {
  factory GetHistoriesByTypeResponse({
    $core.Iterable<$1.History>? histories,
  }) {
    final result = GetHistoriesByTypeResponse._();
    if (histories != null) result.histories.addAll(histories);
    return result;
  }

  GetHistoriesByTypeResponse._();

  factory GetHistoriesByTypeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoriesByTypeResponse()..mergeFromBuffer(data, registry);
  factory GetHistoriesByTypeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoriesByTypeResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistoriesByTypeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetHistoriesByTypeResponse.$_createMessage)
    ..pPM<$1.History>(1, _omitFieldNames ? '' : 'histories',
        subBuilder: $1.History.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoriesByTypeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoriesByTypeResponse copyWith(
          void Function(GetHistoriesByTypeResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetHistoriesByTypeResponse))
          as GetHistoriesByTypeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistoriesByTypeResponse() / GetHistoriesByTypeResponse.new instead')
  static GetHistoriesByTypeResponse create() => GetHistoriesByTypeResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistoriesByTypeResponse._();
  @$core.override
  GetHistoriesByTypeResponse createEmptyInstance() =>
      GetHistoriesByTypeResponse._();
  @$core.pragma('dart2js:noInline')
  static GetHistoriesByTypeResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetHistoriesByTypeResponse>(
          GetHistoriesByTypeResponse.$_createMessage);
  static GetHistoriesByTypeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.History> get histories => $_getList(0);
}

class PutHistoryRequest extends $pb.GeneratedMessage {
  factory PutHistoryRequest({
    $1.History? history,
  }) {
    final result = PutHistoryRequest._();
    if (history != null) result.history = history;
    return result;
  }

  PutHistoryRequest._();

  factory PutHistoryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutHistoryRequest()..mergeFromBuffer(data, registry);
  factory PutHistoryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutHistoryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutHistoryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutHistoryRequest.$_createMessage)
    ..aOM<$1.History>(1, _omitFieldNames ? '' : 'history',
        subBuilder: $1.History.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutHistoryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutHistoryRequest copyWith(void Function(PutHistoryRequest) updates) =>
      super.copyWith((message) => updates(message as PutHistoryRequest))
          as PutHistoryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutHistoryRequest() / PutHistoryRequest.new instead')
  static PutHistoryRequest create() => PutHistoryRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutHistoryRequest._();
  @$core.override
  PutHistoryRequest createEmptyInstance() => PutHistoryRequest._();
  @$core.pragma('dart2js:noInline')
  static PutHistoryRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutHistoryRequest>(
          PutHistoryRequest.$_createMessage);
  static PutHistoryRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $1.History get history => $_getN(0);
  @$pb.TagNumber(1)
  set history($1.History value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasHistory() => $_has(0);
  @$pb.TagNumber(1)
  void clearHistory() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.History ensureHistory() => $_ensure(0);
}

class PutHistoryResponse extends $pb.GeneratedMessage {
  factory PutHistoryResponse({
    $1.History? history,
  }) {
    final result = PutHistoryResponse._();
    if (history != null) result.history = history;
    return result;
  }

  PutHistoryResponse._();

  factory PutHistoryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutHistoryResponse()..mergeFromBuffer(data, registry);
  factory PutHistoryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutHistoryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutHistoryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutHistoryResponse.$_createMessage)
    ..aOM<$1.History>(1, _omitFieldNames ? '' : 'history',
        subBuilder: $1.History.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutHistoryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutHistoryResponse copyWith(void Function(PutHistoryResponse) updates) =>
      super.copyWith((message) => updates(message as PutHistoryResponse))
          as PutHistoryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutHistoryResponse() / PutHistoryResponse.new instead')
  static PutHistoryResponse create() => PutHistoryResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutHistoryResponse._();
  @$core.override
  PutHistoryResponse createEmptyInstance() => PutHistoryResponse._();
  @$core.pragma('dart2js:noInline')
  static PutHistoryResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutHistoryResponse>(
          PutHistoryResponse.$_createMessage);
  static PutHistoryResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.History get history => $_getN(0);
  @$pb.TagNumber(1)
  set history($1.History value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasHistory() => $_has(0);
  @$pb.TagNumber(1)
  void clearHistory() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.History ensureHistory() => $_ensure(0);
}

class GetHistoryByPackageAndDetailUrlRequest extends $pb.GeneratedMessage {
  factory GetHistoryByPackageAndDetailUrlRequest({
    $core.String? package,
    $core.String? detailUrl,
  }) {
    final result = GetHistoryByPackageAndDetailUrlRequest._();
    if (package != null) result.package = package;
    if (detailUrl != null) result.detailUrl = detailUrl;
    return result;
  }

  GetHistoryByPackageAndDetailUrlRequest._();

  factory GetHistoryByPackageAndDetailUrlRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoryByPackageAndDetailUrlRequest()..mergeFromBuffer(data, registry);
  factory GetHistoryByPackageAndDetailUrlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoryByPackageAndDetailUrlRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistoryByPackageAndDetailUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetHistoryByPackageAndDetailUrlRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'detailUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoryByPackageAndDetailUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoryByPackageAndDetailUrlRequest copyWith(
          void Function(GetHistoryByPackageAndDetailUrlRequest) updates) =>
      super.copyWith((message) =>
              updates(message as GetHistoryByPackageAndDetailUrlRequest))
          as GetHistoryByPackageAndDetailUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistoryByPackageAndDetailUrlRequest() / GetHistoryByPackageAndDetailUrlRequest.new instead')
  static GetHistoryByPackageAndDetailUrlRequest create() =>
      GetHistoryByPackageAndDetailUrlRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistoryByPackageAndDetailUrlRequest._();
  @$core.override
  GetHistoryByPackageAndDetailUrlRequest createEmptyInstance() =>
      GetHistoryByPackageAndDetailUrlRequest._();
  @$core.pragma('dart2js:noInline')
  static GetHistoryByPackageAndDetailUrlRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetHistoryByPackageAndDetailUrlRequest>(
          GetHistoryByPackageAndDetailUrlRequest.$_createMessage);
  static GetHistoryByPackageAndDetailUrlRequest? _defaultInstance;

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

class GetHistoryByPackageAndDetailUrlResponse extends $pb.GeneratedMessage {
  factory GetHistoryByPackageAndDetailUrlResponse({
    $core.Iterable<$1.History>? history,
  }) {
    final result = GetHistoryByPackageAndDetailUrlResponse._();
    if (history != null) result.history.addAll(history);
    return result;
  }

  GetHistoryByPackageAndDetailUrlResponse._();

  factory GetHistoryByPackageAndDetailUrlResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoryByPackageAndDetailUrlResponse()
        ..mergeFromBuffer(data, registry);
  factory GetHistoryByPackageAndDetailUrlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistoryByPackageAndDetailUrlResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistoryByPackageAndDetailUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          GetHistoryByPackageAndDetailUrlResponse.$_createMessage)
    ..pPM<$1.History>(1, _omitFieldNames ? '' : 'history',
        subBuilder: $1.History.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoryByPackageAndDetailUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistoryByPackageAndDetailUrlResponse copyWith(
          void Function(GetHistoryByPackageAndDetailUrlResponse) updates) =>
      super.copyWith((message) =>
              updates(message as GetHistoryByPackageAndDetailUrlResponse))
          as GetHistoryByPackageAndDetailUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistoryByPackageAndDetailUrlResponse() / GetHistoryByPackageAndDetailUrlResponse.new instead')
  static GetHistoryByPackageAndDetailUrlResponse create() =>
      GetHistoryByPackageAndDetailUrlResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistoryByPackageAndDetailUrlResponse._();
  @$core.override
  GetHistoryByPackageAndDetailUrlResponse createEmptyInstance() =>
      GetHistoryByPackageAndDetailUrlResponse._();
  @$core.pragma('dart2js:noInline')
  static GetHistoryByPackageAndDetailUrlResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              GetHistoryByPackageAndDetailUrlResponse>(
          GetHistoryByPackageAndDetailUrlResponse.$_createMessage);
  static GetHistoryByPackageAndDetailUrlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.History> get history => $_getList(0);
}

class DeleteHistoryByPackageAndUrlRequest extends $pb.GeneratedMessage {
  factory DeleteHistoryByPackageAndUrlRequest({
    $core.String? package,
    $core.String? url,
  }) {
    final result = DeleteHistoryByPackageAndUrlRequest._();
    if (package != null) result.package = package;
    if (url != null) result.url = url;
    return result;
  }

  DeleteHistoryByPackageAndUrlRequest._();

  factory DeleteHistoryByPackageAndUrlRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteHistoryByPackageAndUrlRequest()..mergeFromBuffer(data, registry);
  factory DeleteHistoryByPackageAndUrlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteHistoryByPackageAndUrlRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteHistoryByPackageAndUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteHistoryByPackageAndUrlRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteHistoryByPackageAndUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteHistoryByPackageAndUrlRequest copyWith(
          void Function(DeleteHistoryByPackageAndUrlRequest) updates) =>
      super.copyWith((message) =>
              updates(message as DeleteHistoryByPackageAndUrlRequest))
          as DeleteHistoryByPackageAndUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteHistoryByPackageAndUrlRequest() / DeleteHistoryByPackageAndUrlRequest.new instead')
  static DeleteHistoryByPackageAndUrlRequest create() =>
      DeleteHistoryByPackageAndUrlRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteHistoryByPackageAndUrlRequest._();
  @$core.override
  DeleteHistoryByPackageAndUrlRequest createEmptyInstance() =>
      DeleteHistoryByPackageAndUrlRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteHistoryByPackageAndUrlRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              DeleteHistoryByPackageAndUrlRequest>(
          DeleteHistoryByPackageAndUrlRequest.$_createMessage);
  static DeleteHistoryByPackageAndUrlRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get package => $_getSZ(0);
  @$pb.TagNumber(1)
  set package($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPackage() => $_has(0);
  @$pb.TagNumber(1)
  void clearPackage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);
}

class DeleteHistoryByPackageAndUrlResponse extends $pb.GeneratedMessage {
  factory DeleteHistoryByPackageAndUrlResponse({
    $core.String? message,
  }) {
    final result = DeleteHistoryByPackageAndUrlResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteHistoryByPackageAndUrlResponse._();

  factory DeleteHistoryByPackageAndUrlResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteHistoryByPackageAndUrlResponse()..mergeFromBuffer(data, registry);
  factory DeleteHistoryByPackageAndUrlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteHistoryByPackageAndUrlResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteHistoryByPackageAndUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteHistoryByPackageAndUrlResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteHistoryByPackageAndUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteHistoryByPackageAndUrlResponse copyWith(
          void Function(DeleteHistoryByPackageAndUrlResponse) updates) =>
      super.copyWith((message) =>
              updates(message as DeleteHistoryByPackageAndUrlResponse))
          as DeleteHistoryByPackageAndUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteHistoryByPackageAndUrlResponse() / DeleteHistoryByPackageAndUrlResponse.new instead')
  static DeleteHistoryByPackageAndUrlResponse create() =>
      DeleteHistoryByPackageAndUrlResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteHistoryByPackageAndUrlResponse._();
  @$core.override
  DeleteHistoryByPackageAndUrlResponse createEmptyInstance() =>
      DeleteHistoryByPackageAndUrlResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteHistoryByPackageAndUrlResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              DeleteHistoryByPackageAndUrlResponse>(
          DeleteHistoryByPackageAndUrlResponse.$_createMessage);
  static DeleteHistoryByPackageAndUrlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class DeleteAllHistoryRequest extends $pb.GeneratedMessage {
  factory DeleteAllHistoryRequest() => DeleteAllHistoryRequest._();

  DeleteAllHistoryRequest._();

  factory DeleteAllHistoryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAllHistoryRequest()..mergeFromBuffer(data, registry);
  factory DeleteAllHistoryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAllHistoryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteAllHistoryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteAllHistoryRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAllHistoryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAllHistoryRequest copyWith(
          void Function(DeleteAllHistoryRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteAllHistoryRequest))
          as DeleteAllHistoryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteAllHistoryRequest() / DeleteAllHistoryRequest.new instead')
  static DeleteAllHistoryRequest create() => DeleteAllHistoryRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteAllHistoryRequest._();
  @$core.override
  DeleteAllHistoryRequest createEmptyInstance() => DeleteAllHistoryRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteAllHistoryRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteAllHistoryRequest>(
          DeleteAllHistoryRequest.$_createMessage);
  static DeleteAllHistoryRequest? _defaultInstance;
}

class DeleteAllHistoryResponse extends $pb.GeneratedMessage {
  factory DeleteAllHistoryResponse({
    $core.String? message,
  }) {
    final result = DeleteAllHistoryResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteAllHistoryResponse._();

  factory DeleteAllHistoryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAllHistoryResponse()..mergeFromBuffer(data, registry);
  factory DeleteAllHistoryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAllHistoryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteAllHistoryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteAllHistoryResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAllHistoryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAllHistoryResponse copyWith(
          void Function(DeleteAllHistoryResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteAllHistoryResponse))
          as DeleteAllHistoryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteAllHistoryResponse() / DeleteAllHistoryResponse.new instead')
  static DeleteAllHistoryResponse create() => DeleteAllHistoryResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteAllHistoryResponse._();
  @$core.override
  DeleteAllHistoryResponse createEmptyInstance() =>
      DeleteAllHistoryResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteAllHistoryResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteAllHistoryResponse>(
          DeleteAllHistoryResponse.$_createMessage);
  static DeleteAllHistoryResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class GetHistorysFilteredRequest extends $pb.GeneratedMessage {
  factory GetHistorysFilteredRequest({
    $core.String? type,
    $core.String? beforeDate,
    $core.int? page,
    $core.int? pageSize,
  }) {
    final result = GetHistorysFilteredRequest._();
    if (type != null) result.type = type;
    if (beforeDate != null) result.beforeDate = beforeDate;
    if (page != null) result.page = page;
    if (pageSize != null) result.pageSize = pageSize;
    return result;
  }

  GetHistorysFilteredRequest._();

  factory GetHistorysFilteredRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistorysFilteredRequest()..mergeFromBuffer(data, registry);
  factory GetHistorysFilteredRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistorysFilteredRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistorysFilteredRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetHistorysFilteredRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'type')
    ..aOS(2, _omitFieldNames ? '' : 'beforeDate')
    ..aI(3, _omitFieldNames ? '' : 'page')
    ..aI(4, _omitFieldNames ? '' : 'pageSize')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistorysFilteredRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistorysFilteredRequest copyWith(
          void Function(GetHistorysFilteredRequest) updates) =>
      super.copyWith(
              (message) => updates(message as GetHistorysFilteredRequest))
          as GetHistorysFilteredRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistorysFilteredRequest() / GetHistorysFilteredRequest.new instead')
  static GetHistorysFilteredRequest create() => GetHistorysFilteredRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistorysFilteredRequest._();
  @$core.override
  GetHistorysFilteredRequest createEmptyInstance() =>
      GetHistorysFilteredRequest._();
  @$core.pragma('dart2js:noInline')
  static GetHistorysFilteredRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetHistorysFilteredRequest>(
          GetHistorysFilteredRequest.$_createMessage);
  static GetHistorysFilteredRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get type => $_getSZ(0);
  @$pb.TagNumber(1)
  set type($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasType() => $_has(0);
  @$pb.TagNumber(1)
  void clearType() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get beforeDate => $_getSZ(1);
  @$pb.TagNumber(2)
  set beforeDate($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBeforeDate() => $_has(1);
  @$pb.TagNumber(2)
  void clearBeforeDate() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get page => $_getIZ(2);
  @$pb.TagNumber(3)
  set page($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPage() => $_has(2);
  @$pb.TagNumber(3)
  void clearPage() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get pageSize => $_getIZ(3);
  @$pb.TagNumber(4)
  set pageSize($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPageSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearPageSize() => $_clearField(4);
}

class GetHistorysFilteredResponse extends $pb.GeneratedMessage {
  factory GetHistorysFilteredResponse({
    $core.Iterable<$1.History>? histories,
  }) {
    final result = GetHistorysFilteredResponse._();
    if (histories != null) result.histories.addAll(histories);
    return result;
  }

  GetHistorysFilteredResponse._();

  factory GetHistorysFilteredResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistorysFilteredResponse()..mergeFromBuffer(data, registry);
  factory GetHistorysFilteredResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetHistorysFilteredResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetHistorysFilteredResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetHistorysFilteredResponse.$_createMessage)
    ..pPM<$1.History>(1, _omitFieldNames ? '' : 'histories',
        subBuilder: $1.History.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistorysFilteredResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetHistorysFilteredResponse copyWith(
          void Function(GetHistorysFilteredResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetHistorysFilteredResponse))
          as GetHistorysFilteredResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetHistorysFilteredResponse() / GetHistorysFilteredResponse.new instead')
  static GetHistorysFilteredResponse create() =>
      GetHistorysFilteredResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetHistorysFilteredResponse._();
  @$core.override
  GetHistorysFilteredResponse createEmptyInstance() =>
      GetHistorysFilteredResponse._();
  @$core.pragma('dart2js:noInline')
  static GetHistorysFilteredResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetHistorysFilteredResponse>(
          GetHistorysFilteredResponse.$_createMessage);
  static GetHistorysFilteredResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$1.History> get histories => $_getList(0);
}

/// Track
class GetTrackRequest extends $pb.GeneratedMessage {
  factory GetTrackRequest({
    $core.String? trackingId,
    $core.String? provider,
  }) {
    final result = GetTrackRequest._();
    if (trackingId != null) result.trackingId = trackingId;
    if (provider != null) result.provider = provider;
    return result;
  }

  GetTrackRequest._();

  factory GetTrackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetTrackRequest()..mergeFromBuffer(data, registry);
  factory GetTrackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetTrackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetTrackRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetTrackRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackingId')
    ..aOS(2, _omitFieldNames ? '' : 'provider')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetTrackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetTrackRequest copyWith(void Function(GetTrackRequest) updates) =>
      super.copyWith((message) => updates(message as GetTrackRequest))
          as GetTrackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetTrackRequest() / GetTrackRequest.new instead')
  static GetTrackRequest create() => GetTrackRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetTrackRequest._();
  @$core.override
  GetTrackRequest createEmptyInstance() => GetTrackRequest._();
  @$core.pragma('dart2js:noInline')
  static GetTrackRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetTrackRequest>(
          GetTrackRequest.$_createMessage);
  static GetTrackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackingId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackingId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackingId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackingId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get provider => $_getSZ(1);
  @$pb.TagNumber(2)
  set provider($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProvider() => $_has(1);
  @$pb.TagNumber(2)
  void clearProvider() => $_clearField(2);
}

class GetTrackResponse extends $pb.GeneratedMessage {
  factory GetTrackResponse({
    $1.Track? track,
  }) {
    final result = GetTrackResponse._();
    if (track != null) result.track = track;
    return result;
  }

  GetTrackResponse._();

  factory GetTrackResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetTrackResponse()..mergeFromBuffer(data, registry);
  factory GetTrackResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetTrackResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetTrackResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GetTrackResponse.$_createMessage)
    ..aOM<$1.Track>(1, _omitFieldNames ? '' : 'track',
        subBuilder: $1.Track.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetTrackResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetTrackResponse copyWith(void Function(GetTrackResponse) updates) =>
      super.copyWith((message) => updates(message as GetTrackResponse))
          as GetTrackResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetTrackResponse() / GetTrackResponse.new instead')
  static GetTrackResponse create() => GetTrackResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetTrackResponse._();
  @$core.override
  GetTrackResponse createEmptyInstance() => GetTrackResponse._();
  @$core.pragma('dart2js:noInline')
  static GetTrackResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetTrackResponse>(
          GetTrackResponse.$_createMessage);
  static GetTrackResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Track get track => $_getN(0);
  @$pb.TagNumber(1)
  set track($1.Track value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTrack() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrack() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Track ensureTrack() => $_ensure(0);
}

class PutTrackRequest extends $pb.GeneratedMessage {
  factory PutTrackRequest({
    $core.String? trackingId,
    $core.String? data,
    $core.String? mediaType,
    $core.String? provider,
  }) {
    final result = PutTrackRequest._();
    if (trackingId != null) result.trackingId = trackingId;
    if (data != null) result.data = data;
    if (mediaType != null) result.mediaType = mediaType;
    if (provider != null) result.provider = provider;
    return result;
  }

  PutTrackRequest._();

  factory PutTrackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutTrackRequest()..mergeFromBuffer(data, registry);
  factory PutTrackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutTrackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutTrackRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutTrackRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackingId')
    ..aOS(2, _omitFieldNames ? '' : 'data')
    ..aOS(3, _omitFieldNames ? '' : 'mediaType')
    ..aOS(4, _omitFieldNames ? '' : 'provider')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutTrackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutTrackRequest copyWith(void Function(PutTrackRequest) updates) =>
      super.copyWith((message) => updates(message as PutTrackRequest))
          as PutTrackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutTrackRequest() / PutTrackRequest.new instead')
  static PutTrackRequest create() => PutTrackRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutTrackRequest._();
  @$core.override
  PutTrackRequest createEmptyInstance() => PutTrackRequest._();
  @$core.pragma('dart2js:noInline')
  static PutTrackRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutTrackRequest>(
          PutTrackRequest.$_createMessage);
  static PutTrackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackingId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackingId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackingId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackingId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get data => $_getSZ(1);
  @$pb.TagNumber(2)
  set data($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get mediaType => $_getSZ(2);
  @$pb.TagNumber(3)
  set mediaType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMediaType() => $_has(2);
  @$pb.TagNumber(3)
  void clearMediaType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get provider => $_getSZ(3);
  @$pb.TagNumber(4)
  set provider($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasProvider() => $_has(3);
  @$pb.TagNumber(4)
  void clearProvider() => $_clearField(4);
}

class PutTrackResponse extends $pb.GeneratedMessage {
  factory PutTrackResponse({
    $1.Track? track,
  }) {
    final result = PutTrackResponse._();
    if (track != null) result.track = track;
    return result;
  }

  PutTrackResponse._();

  factory PutTrackResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutTrackResponse()..mergeFromBuffer(data, registry);
  factory PutTrackResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutTrackResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutTrackResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: PutTrackResponse.$_createMessage)
    ..aOM<$1.Track>(1, _omitFieldNames ? '' : 'track',
        subBuilder: $1.Track.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutTrackResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutTrackResponse copyWith(void Function(PutTrackResponse) updates) =>
      super.copyWith((message) => updates(message as PutTrackResponse))
          as PutTrackResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutTrackResponse() / PutTrackResponse.new instead')
  static PutTrackResponse create() => PutTrackResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutTrackResponse._();
  @$core.override
  PutTrackResponse createEmptyInstance() => PutTrackResponse._();
  @$core.pragma('dart2js:noInline')
  static PutTrackResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutTrackResponse>(
          PutTrackResponse.$_createMessage);
  static PutTrackResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Track get track => $_getN(0);
  @$pb.TagNumber(1)
  set track($1.Track value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTrack() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrack() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Track ensureTrack() => $_ensure(0);
}

/// Tracker (New)
class UpsertTrackerRequest extends $pb.GeneratedMessage {
  factory UpsertTrackerRequest({
    $core.String? package,
    $core.String? detailUrl,
    $1.Tracker? tracker,
  }) {
    final result = UpsertTrackerRequest._();
    if (package != null) result.package = package;
    if (detailUrl != null) result.detailUrl = detailUrl;
    if (tracker != null) result.tracker = tracker;
    return result;
  }

  UpsertTrackerRequest._();

  factory UpsertTrackerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertTrackerRequest()..mergeFromBuffer(data, registry);
  factory UpsertTrackerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertTrackerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertTrackerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpsertTrackerRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'detailUrl')
    ..aOM<$1.Tracker>(3, _omitFieldNames ? '' : 'tracker',
        subBuilder: $1.Tracker.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertTrackerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertTrackerRequest copyWith(void Function(UpsertTrackerRequest) updates) =>
      super.copyWith((message) => updates(message as UpsertTrackerRequest))
          as UpsertTrackerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpsertTrackerRequest() / UpsertTrackerRequest.new instead')
  static UpsertTrackerRequest create() => UpsertTrackerRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpsertTrackerRequest._();
  @$core.override
  UpsertTrackerRequest createEmptyInstance() => UpsertTrackerRequest._();
  @$core.pragma('dart2js:noInline')
  static UpsertTrackerRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertTrackerRequest>(
          UpsertTrackerRequest.$_createMessage);
  static UpsertTrackerRequest? _defaultInstance;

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

  @$pb.TagNumber(3)
  $1.Tracker get tracker => $_getN(2);
  @$pb.TagNumber(3)
  set tracker($1.Tracker value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasTracker() => $_has(2);
  @$pb.TagNumber(3)
  void clearTracker() => $_clearField(3);
  @$pb.TagNumber(3)
  $1.Tracker ensureTracker() => $_ensure(2);
}

class UpsertTrackerResponse extends $pb.GeneratedMessage {
  factory UpsertTrackerResponse({
    $1.Tracker? tracker,
  }) {
    final result = UpsertTrackerResponse._();
    if (tracker != null) result.tracker = tracker;
    return result;
  }

  UpsertTrackerResponse._();

  factory UpsertTrackerResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertTrackerResponse()..mergeFromBuffer(data, registry);
  factory UpsertTrackerResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertTrackerResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertTrackerResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: UpsertTrackerResponse.$_createMessage)
    ..aOM<$1.Tracker>(1, _omitFieldNames ? '' : 'tracker',
        subBuilder: $1.Tracker.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertTrackerResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertTrackerResponse copyWith(
          void Function(UpsertTrackerResponse) updates) =>
      super.copyWith((message) => updates(message as UpsertTrackerResponse))
          as UpsertTrackerResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpsertTrackerResponse() / UpsertTrackerResponse.new instead')
  static UpsertTrackerResponse create() => UpsertTrackerResponse._();
  static $pb.GeneratedMessage $_createMessage() => UpsertTrackerResponse._();
  @$core.override
  UpsertTrackerResponse createEmptyInstance() => UpsertTrackerResponse._();
  @$core.pragma('dart2js:noInline')
  static UpsertTrackerResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertTrackerResponse>(
          UpsertTrackerResponse.$_createMessage);
  static UpsertTrackerResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Tracker get tracker => $_getN(0);
  @$pb.TagNumber(1)
  set tracker($1.Tracker value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTracker() => $_has(0);
  @$pb.TagNumber(1)
  void clearTracker() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Tracker ensureTracker() => $_ensure(0);
}

class DeleteTrackerRequest extends $pb.GeneratedMessage {
  factory DeleteTrackerRequest({
    $core.String? package,
    $core.String? detailUrl,
    $1.TrackerProvider? provider,
  }) {
    final result = DeleteTrackerRequest._();
    if (package != null) result.package = package;
    if (detailUrl != null) result.detailUrl = detailUrl;
    if (provider != null) result.provider = provider;
    return result;
  }

  DeleteTrackerRequest._();

  factory DeleteTrackerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerRequest()..mergeFromBuffer(data, registry);
  factory DeleteTrackerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTrackerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTrackerRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'package')
    ..aOS(2, _omitFieldNames ? '' : 'detailUrl')
    ..aE<$1.TrackerProvider>(4, _omitFieldNames ? '' : 'provider',
        enumValues: $1.TrackerProvider.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerRequest copyWith(void Function(DeleteTrackerRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteTrackerRequest))
          as DeleteTrackerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTrackerRequest() / DeleteTrackerRequest.new instead')
  static DeleteTrackerRequest create() => DeleteTrackerRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteTrackerRequest._();
  @$core.override
  DeleteTrackerRequest createEmptyInstance() => DeleteTrackerRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteTrackerRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTrackerRequest>(
          DeleteTrackerRequest.$_createMessage);
  static DeleteTrackerRequest? _defaultInstance;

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

  @$pb.TagNumber(4)
  $1.TrackerProvider get provider => $_getN(2);
  @$pb.TagNumber(4)
  set provider($1.TrackerProvider value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasProvider() => $_has(2);
  @$pb.TagNumber(4)
  void clearProvider() => $_clearField(4);
}

class DeleteTrackerResponse extends $pb.GeneratedMessage {
  factory DeleteTrackerResponse({
    $core.String? message,
  }) {
    final result = DeleteTrackerResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteTrackerResponse._();

  factory DeleteTrackerResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerResponse()..mergeFromBuffer(data, registry);
  factory DeleteTrackerResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTrackerResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTrackerResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerResponse copyWith(
          void Function(DeleteTrackerResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteTrackerResponse))
          as DeleteTrackerResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTrackerResponse() / DeleteTrackerResponse.new instead')
  static DeleteTrackerResponse create() => DeleteTrackerResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteTrackerResponse._();
  @$core.override
  DeleteTrackerResponse createEmptyInstance() => DeleteTrackerResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteTrackerResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTrackerResponse>(
          DeleteTrackerResponse.$_createMessage);
  static DeleteTrackerResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get message => $_getSZ(0);
  @$pb.TagNumber(1)
  set message($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
}

class DeleteTrackerByTrackerIdRequest extends $pb.GeneratedMessage {
  factory DeleteTrackerByTrackerIdRequest({
    $core.String? trackerId,
    $1.TrackerProvider? provider,
  }) {
    final result = DeleteTrackerByTrackerIdRequest._();
    if (trackerId != null) result.trackerId = trackerId;
    if (provider != null) result.provider = provider;
    return result;
  }

  DeleteTrackerByTrackerIdRequest._();

  factory DeleteTrackerByTrackerIdRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerByTrackerIdRequest()..mergeFromBuffer(data, registry);
  factory DeleteTrackerByTrackerIdRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerByTrackerIdRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTrackerByTrackerIdRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTrackerByTrackerIdRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackerId')
    ..aE<$1.TrackerProvider>(3, _omitFieldNames ? '' : 'provider',
        enumValues: $1.TrackerProvider.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerByTrackerIdRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerByTrackerIdRequest copyWith(
          void Function(DeleteTrackerByTrackerIdRequest) updates) =>
      super.copyWith(
              (message) => updates(message as DeleteTrackerByTrackerIdRequest))
          as DeleteTrackerByTrackerIdRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTrackerByTrackerIdRequest() / DeleteTrackerByTrackerIdRequest.new instead')
  static DeleteTrackerByTrackerIdRequest create() =>
      DeleteTrackerByTrackerIdRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteTrackerByTrackerIdRequest._();
  @$core.override
  DeleteTrackerByTrackerIdRequest createEmptyInstance() =>
      DeleteTrackerByTrackerIdRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteTrackerByTrackerIdRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTrackerByTrackerIdRequest>(
          DeleteTrackerByTrackerIdRequest.$_createMessage);
  static DeleteTrackerByTrackerIdRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackerId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackerId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackerId() => $_clearField(1);

  @$pb.TagNumber(3)
  $1.TrackerProvider get provider => $_getN(1);
  @$pb.TagNumber(3)
  set provider($1.TrackerProvider value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasProvider() => $_has(1);
  @$pb.TagNumber(3)
  void clearProvider() => $_clearField(3);
}

class DeleteTrackerByTrackerIdResponse extends $pb.GeneratedMessage {
  factory DeleteTrackerByTrackerIdResponse({
    $core.String? message,
  }) {
    final result = DeleteTrackerByTrackerIdResponse._();
    if (message != null) result.message = message;
    return result;
  }

  DeleteTrackerByTrackerIdResponse._();

  factory DeleteTrackerByTrackerIdResponse.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerByTrackerIdResponse()..mergeFromBuffer(data, registry);
  factory DeleteTrackerByTrackerIdResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteTrackerByTrackerIdResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteTrackerByTrackerIdResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DeleteTrackerByTrackerIdResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerByTrackerIdResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteTrackerByTrackerIdResponse copyWith(
          void Function(DeleteTrackerByTrackerIdResponse) updates) =>
      super.copyWith(
              (message) => updates(message as DeleteTrackerByTrackerIdResponse))
          as DeleteTrackerByTrackerIdResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteTrackerByTrackerIdResponse() / DeleteTrackerByTrackerIdResponse.new instead')
  static DeleteTrackerByTrackerIdResponse create() =>
      DeleteTrackerByTrackerIdResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      DeleteTrackerByTrackerIdResponse._();
  @$core.override
  DeleteTrackerByTrackerIdResponse createEmptyInstance() =>
      DeleteTrackerByTrackerIdResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteTrackerByTrackerIdResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteTrackerByTrackerIdResponse>(
          DeleteTrackerByTrackerIdResponse.$_createMessage);
  static DeleteTrackerByTrackerIdResponse? _defaultInstance;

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
