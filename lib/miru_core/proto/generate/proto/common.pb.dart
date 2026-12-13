// This is a generated file - do not edit.
//
// Generated from proto/common.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'common.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'common.pbenum.dart';

class ExtensionMeta extends $pb.GeneratedMessage {
  factory ExtensionMeta({
    $core.String? name,
    $core.String? version,
    $core.String? author,
    $core.String? license,
    $core.String? lang,
    $core.String? icon,
    $core.String? package,
    $core.String? webSite,
    $core.String? description,
    $core.Iterable<$core.String>? tags,
    $core.String? api,
    $core.String? error,
    $core.String? type,
    $core.bool? nsfw,
  }) {
    final result = ExtensionMeta._();
    if (name != null) result.name = name;
    if (version != null) result.version = version;
    if (author != null) result.author = author;
    if (license != null) result.license = license;
    if (lang != null) result.lang = lang;
    if (icon != null) result.icon = icon;
    if (package != null) result.package = package;
    if (webSite != null) result.webSite = webSite;
    if (description != null) result.description = description;
    if (tags != null) result.tags.addAll(tags);
    if (api != null) result.api = api;
    if (error != null) result.error = error;
    if (type != null) result.type = type;
    if (nsfw != null) result.nsfw = nsfw;
    return result;
  }

  ExtensionMeta._();

  factory ExtensionMeta.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMeta()..mergeFromBuffer(data, registry);
  factory ExtensionMeta.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMeta()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionMeta',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionMeta.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'version')
    ..aOS(3, _omitFieldNames ? '' : 'author')
    ..aOS(4, _omitFieldNames ? '' : 'license')
    ..aOS(5, _omitFieldNames ? '' : 'lang')
    ..aOS(6, _omitFieldNames ? '' : 'icon')
    ..aOS(7, _omitFieldNames ? '' : 'package')
    ..aOS(8, _omitFieldNames ? '' : 'webSite', protoName: 'webSite')
    ..aOS(9, _omitFieldNames ? '' : 'description')
    ..pPS(10, _omitFieldNames ? '' : 'tags')
    ..aOS(11, _omitFieldNames ? '' : 'api')
    ..aOS(12, _omitFieldNames ? '' : 'error')
    ..aOS(13, _omitFieldNames ? '' : 'type')
    ..aOB(14, _omitFieldNames ? '' : 'nsfw')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMeta clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMeta copyWith(void Function(ExtensionMeta) updates) =>
      super.copyWith((message) => updates(message as ExtensionMeta))
          as ExtensionMeta;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionMeta() / ExtensionMeta.new instead')
  static ExtensionMeta create() => ExtensionMeta._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionMeta._();
  @$core.override
  ExtensionMeta createEmptyInstance() => ExtensionMeta._();
  @$core.pragma('dart2js:noInline')
  static ExtensionMeta getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionMeta>(
          ExtensionMeta.$_createMessage);
  static ExtensionMeta? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get version => $_getSZ(1);
  @$pb.TagNumber(2)
  set version($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearVersion() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get author => $_getSZ(2);
  @$pb.TagNumber(3)
  set author($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAuthor() => $_has(2);
  @$pb.TagNumber(3)
  void clearAuthor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get license => $_getSZ(3);
  @$pb.TagNumber(4)
  set license($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLicense() => $_has(3);
  @$pb.TagNumber(4)
  void clearLicense() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get lang => $_getSZ(4);
  @$pb.TagNumber(5)
  set lang($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLang() => $_has(4);
  @$pb.TagNumber(5)
  void clearLang() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get icon => $_getSZ(5);
  @$pb.TagNumber(6)
  set icon($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasIcon() => $_has(5);
  @$pb.TagNumber(6)
  void clearIcon() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get package => $_getSZ(6);
  @$pb.TagNumber(7)
  set package($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPackage() => $_has(6);
  @$pb.TagNumber(7)
  void clearPackage() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get webSite => $_getSZ(7);
  @$pb.TagNumber(8)
  set webSite($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasWebSite() => $_has(7);
  @$pb.TagNumber(8)
  void clearWebSite() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get description => $_getSZ(8);
  @$pb.TagNumber(9)
  set description($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasDescription() => $_has(8);
  @$pb.TagNumber(9)
  void clearDescription() => $_clearField(9);

  @$pb.TagNumber(10)
  $pb.PbList<$core.String> get tags => $_getList(9);

  @$pb.TagNumber(11)
  $core.String get api => $_getSZ(10);
  @$pb.TagNumber(11)
  set api($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasApi() => $_has(10);
  @$pb.TagNumber(11)
  void clearApi() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get error => $_getSZ(11);
  @$pb.TagNumber(12)
  set error($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasError() => $_has(11);
  @$pb.TagNumber(12)
  void clearError() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get type => $_getSZ(12);
  @$pb.TagNumber(13)
  set type($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasType() => $_has(12);
  @$pb.TagNumber(13)
  void clearType() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.bool get nsfw => $_getBF(13);
  @$pb.TagNumber(14)
  set nsfw($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasNsfw() => $_has(13);
  @$pb.TagNumber(14)
  void clearNsfw() => $_clearField(14);
}

class DownloadProgress extends $pb.GeneratedMessage {
  factory DownloadProgress({
    $core.int? progress,
    $core.Iterable<$core.String>? names,
    $core.int? total,
    DownloadStatus? status,
    DownloadMediaType? mediaType,
    $core.String? currentDownloading,
    $core.int? taskId,
    $core.String? title,
    $core.String? package,
    $core.String? key,
    $core.int? priority,
    $core.String? url,
    $core.String? error,
    DownloadCategory? category,
    $core.String? detailUrl,
  }) {
    final result = DownloadProgress._();
    if (progress != null) result.progress = progress;
    if (names != null) result.names.addAll(names);
    if (total != null) result.total = total;
    if (status != null) result.status = status;
    if (mediaType != null) result.mediaType = mediaType;
    if (currentDownloading != null)
      result.currentDownloading = currentDownloading;
    if (taskId != null) result.taskId = taskId;
    if (title != null) result.title = title;
    if (package != null) result.package = package;
    if (key != null) result.key = key;
    if (priority != null) result.priority = priority;
    if (url != null) result.url = url;
    if (error != null) result.error = error;
    if (category != null) result.category = category;
    if (detailUrl != null) result.detailUrl = detailUrl;
    return result;
  }

  DownloadProgress._();

  factory DownloadProgress.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadProgress()..mergeFromBuffer(data, registry);
  factory DownloadProgress.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadProgress()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadProgress',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: DownloadProgress.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'progress')
    ..pPS(2, _omitFieldNames ? '' : 'names')
    ..aI(3, _omitFieldNames ? '' : 'total')
    ..aE<DownloadStatus>(4, _omitFieldNames ? '' : 'status',
        enumValues: DownloadStatus.values)
    ..aE<DownloadMediaType>(5, _omitFieldNames ? '' : 'mediaType',
        enumValues: DownloadMediaType.values)
    ..aOS(6, _omitFieldNames ? '' : 'currentDownloading')
    ..aI(7, _omitFieldNames ? '' : 'taskId')
    ..aOS(8, _omitFieldNames ? '' : 'title')
    ..aOS(9, _omitFieldNames ? '' : 'package')
    ..aOS(10, _omitFieldNames ? '' : 'key')
    ..aI(11, _omitFieldNames ? '' : 'priority')
    ..aOS(12, _omitFieldNames ? '' : 'url')
    ..aOS(13, _omitFieldNames ? '' : 'error')
    ..aE<DownloadCategory>(14, _omitFieldNames ? '' : 'category',
        enumValues: DownloadCategory.values)
    ..aOS(15, _omitFieldNames ? '' : 'detailUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadProgress clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadProgress copyWith(void Function(DownloadProgress) updates) =>
      super.copyWith((message) => updates(message as DownloadProgress))
          as DownloadProgress;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DownloadProgress() / DownloadProgress.new instead')
  static DownloadProgress create() => DownloadProgress._();
  static $pb.GeneratedMessage $_createMessage() => DownloadProgress._();
  @$core.override
  DownloadProgress createEmptyInstance() => DownloadProgress._();
  @$core.pragma('dart2js:noInline')
  static DownloadProgress getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DownloadProgress>(
          DownloadProgress.$_createMessage);
  static DownloadProgress? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get progress => $_getIZ(0);
  @$pb.TagNumber(1)
  set progress($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProgress() => $_has(0);
  @$pb.TagNumber(1)
  void clearProgress() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get names => $_getList(1);

  @$pb.TagNumber(3)
  $core.int get total => $_getIZ(2);
  @$pb.TagNumber(3)
  set total($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTotal() => $_has(2);
  @$pb.TagNumber(3)
  void clearTotal() => $_clearField(3);

  @$pb.TagNumber(4)
  DownloadStatus get status => $_getN(3);
  @$pb.TagNumber(4)
  set status(DownloadStatus value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasStatus() => $_has(3);
  @$pb.TagNumber(4)
  void clearStatus() => $_clearField(4);

  @$pb.TagNumber(5)
  DownloadMediaType get mediaType => $_getN(4);
  @$pb.TagNumber(5)
  set mediaType(DownloadMediaType value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasMediaType() => $_has(4);
  @$pb.TagNumber(5)
  void clearMediaType() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get currentDownloading => $_getSZ(5);
  @$pb.TagNumber(6)
  set currentDownloading($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCurrentDownloading() => $_has(5);
  @$pb.TagNumber(6)
  void clearCurrentDownloading() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get taskId => $_getIZ(6);
  @$pb.TagNumber(7)
  set taskId($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasTaskId() => $_has(6);
  @$pb.TagNumber(7)
  void clearTaskId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get title => $_getSZ(7);
  @$pb.TagNumber(8)
  set title($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasTitle() => $_has(7);
  @$pb.TagNumber(8)
  void clearTitle() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get package => $_getSZ(8);
  @$pb.TagNumber(9)
  set package($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasPackage() => $_has(8);
  @$pb.TagNumber(9)
  void clearPackage() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get key => $_getSZ(9);
  @$pb.TagNumber(10)
  set key($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasKey() => $_has(9);
  @$pb.TagNumber(10)
  void clearKey() => $_clearField(10);

  /// Priority used by the concurrency-limited scheduler. Higher runs first.
  @$pb.TagNumber(11)
  $core.int get priority => $_getIZ(10);
  @$pb.TagNumber(11)
  set priority($core.int value) => $_setSignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasPriority() => $_has(10);
  @$pb.TagNumber(11)
  void clearPriority() => $_clearField(11);

  /// Source URL (torrent file URL, magnet link, video URL, etc.)
  @$pb.TagNumber(12)
  $core.String get url => $_getSZ(11);
  @$pb.TagNumber(12)
  set url($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasUrl() => $_has(11);
  @$pb.TagNumber(12)
  void clearUrl() => $_clearField(12);

  /// Error message when status is FAILED
  @$pb.TagNumber(13)
  $core.String get error => $_getSZ(12);
  @$pb.TagNumber(13)
  set error($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasError() => $_has(12);
  @$pb.TagNumber(13)
  void clearError() => $_clearField(13);

  /// Content category (video / manga / novel) used for storage grouping.
  @$pb.TagNumber(14)
  DownloadCategory get category => $_getN(13);
  @$pb.TagNumber(14)
  set category(DownloadCategory value) => $_setField(14, value);
  @$pb.TagNumber(14)
  $core.bool hasCategory() => $_has(13);
  @$pb.TagNumber(14)
  void clearCategory() => $_clearField(14);

  /// The detail entry this task was queued under; the download queue's
  /// series identity (`package|detail_url` groups one detail's entries).
  @$pb.TagNumber(15)
  $core.String get detailUrl => $_getSZ(14);
  @$pb.TagNumber(15)
  set detailUrl($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasDetailUrl() => $_has(14);
  @$pb.TagNumber(15)
  void clearDetailUrl() => $_clearField(15);
}

class TorrentStats extends $pb.GeneratedMessage {
  factory TorrentStats({
    $fixnum.Int64? totalDown,
    $fixnum.Int64? totalUp,
  }) {
    final result = TorrentStats._();
    if (totalDown != null) result.totalDown = totalDown;
    if (totalUp != null) result.totalUp = totalUp;
    return result;
  }

  TorrentStats._();

  factory TorrentStats.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TorrentStats()..mergeFromBuffer(data, registry);
  factory TorrentStats.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TorrentStats()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TorrentStats',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: TorrentStats.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'totalDown')
    ..aInt64(2, _omitFieldNames ? '' : 'totalUp')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TorrentStats clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TorrentStats copyWith(void Function(TorrentStats) updates) =>
      super.copyWith((message) => updates(message as TorrentStats))
          as TorrentStats;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TorrentStats() / TorrentStats.new instead')
  static TorrentStats create() => TorrentStats._();
  static $pb.GeneratedMessage $_createMessage() => TorrentStats._();
  @$core.override
  TorrentStats createEmptyInstance() => TorrentStats._();
  @$core.pragma('dart2js:noInline')
  static TorrentStats getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TorrentStats>(
          TorrentStats.$_createMessage);
  static TorrentStats? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get totalDown => $_getI64(0);
  @$pb.TagNumber(1)
  set totalDown($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTotalDown() => $_has(0);
  @$pb.TagNumber(1)
  void clearTotalDown() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get totalUp => $_getI64(1);
  @$pb.TagNumber(2)
  set totalUp($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTotalUp() => $_has(1);
  @$pb.TagNumber(2)
  void clearTotalUp() => $_clearField(2);
}

class AvailableHlsVariant extends $pb.GeneratedMessage {
  factory AvailableHlsVariant({
    $core.String? resolution,
    $core.String? url,
    $core.String? codec,
    $fixnum.Int64? estimatedBytes,
    $fixnum.Int64? bandwidth,
  }) {
    final result = AvailableHlsVariant._();
    if (resolution != null) result.resolution = resolution;
    if (url != null) result.url = url;
    if (codec != null) result.codec = codec;
    if (estimatedBytes != null) result.estimatedBytes = estimatedBytes;
    if (bandwidth != null) result.bandwidth = bandwidth;
    return result;
  }

  AvailableHlsVariant._();

  factory AvailableHlsVariant.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AvailableHlsVariant()..mergeFromBuffer(data, registry);
  factory AvailableHlsVariant.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AvailableHlsVariant()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AvailableHlsVariant',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: AvailableHlsVariant.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'resolution')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(3, _omitFieldNames ? '' : 'codec')
    ..aInt64(4, _omitFieldNames ? '' : 'estimatedBytes')
    ..aInt64(5, _omitFieldNames ? '' : 'bandwidth')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AvailableHlsVariant clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AvailableHlsVariant copyWith(void Function(AvailableHlsVariant) updates) =>
      super.copyWith((message) => updates(message as AvailableHlsVariant))
          as AvailableHlsVariant;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use AvailableHlsVariant() / AvailableHlsVariant.new instead')
  static AvailableHlsVariant create() => AvailableHlsVariant._();
  static $pb.GeneratedMessage $_createMessage() => AvailableHlsVariant._();
  @$core.override
  AvailableHlsVariant createEmptyInstance() => AvailableHlsVariant._();
  @$core.pragma('dart2js:noInline')
  static AvailableHlsVariant getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AvailableHlsVariant>(
          AvailableHlsVariant.$_createMessage);
  static AvailableHlsVariant? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get resolution => $_getSZ(0);
  @$pb.TagNumber(1)
  set resolution($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResolution() => $_has(0);
  @$pb.TagNumber(1)
  void clearResolution() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get codec => $_getSZ(2);
  @$pb.TagNumber(3)
  set codec($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCodec() => $_has(2);
  @$pb.TagNumber(3)
  void clearCodec() => $_clearField(3);

  /// Estimated size of the variant, when it can be derived. Estimated from the
  /// declared bitrate (HLS) or the Content-Length (single file) — never exact
  /// for HLS, because segment lengths are only known after fetching.
  @$pb.TagNumber(4)
  $fixnum.Int64 get estimatedBytes => $_getI64(3);
  @$pb.TagNumber(4)
  set estimatedBytes($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEstimatedBytes() => $_has(3);
  @$pb.TagNumber(4)
  void clearEstimatedBytes() => $_clearField(4);

  /// Declared bitrate in bits per second (HLS EXT-X-STREAM-INF BANDWIDTH), 0
  /// when the playlist did not declare one.
  @$pb.TagNumber(5)
  $fixnum.Int64 get bandwidth => $_getI64(4);
  @$pb.TagNumber(5)
  set bandwidth($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBandwidth() => $_has(4);
  @$pb.TagNumber(5)
  void clearBandwidth() => $_clearField(5);
}

/// MediaProbe reports what one stream URL is and how big it will probably be,
/// WITHOUT queueing a download. It is the read-only counterpart of Download for
/// UI that needs a size/quality estimate before the user commits.
class ProbeMediaRequest extends $pb.GeneratedMessage {
  factory ProbeMediaRequest({
    $core.String? url,
    $core.String? mediaType,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = ProbeMediaRequest._();
    if (url != null) result.url = url;
    if (mediaType != null) result.mediaType = mediaType;
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  ProbeMediaRequest._();

  factory ProbeMediaRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeMediaRequest()..mergeFromBuffer(data, registry);
  factory ProbeMediaRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeMediaRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProbeMediaRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ProbeMediaRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'mediaType')
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ProbeMediaRequest.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeMediaRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeMediaRequest copyWith(void Function(ProbeMediaRequest) updates) =>
      super.copyWith((message) => updates(message as ProbeMediaRequest))
          as ProbeMediaRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProbeMediaRequest() / ProbeMediaRequest.new instead')
  static ProbeMediaRequest create() => ProbeMediaRequest._();
  static $pb.GeneratedMessage $_createMessage() => ProbeMediaRequest._();
  @$core.override
  ProbeMediaRequest createEmptyInstance() => ProbeMediaRequest._();
  @$core.pragma('dart2js:noInline')
  static ProbeMediaRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProbeMediaRequest>(
          ProbeMediaRequest.$_createMessage);
  static ProbeMediaRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  /// Content type hint: hls | mp4 | torrent | magnet. Empty = infer from URL.
  @$pb.TagNumber(2)
  $core.String get mediaType => $_getSZ(1);
  @$pb.TagNumber(2)
  set mediaType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMediaType() => $_has(1);
  @$pb.TagNumber(2)
  void clearMediaType() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(2);
}

class ProbeMediaResponse extends $pb.GeneratedMessage {
  factory ProbeMediaResponse({
    $core.String? mediaType,
    $core.Iterable<AvailableHlsVariant>? variants,
    $fixnum.Int64? estimatedBytes,
    $core.double? durationSeconds,
    $core.bool? estimated,
  }) {
    final result = ProbeMediaResponse._();
    if (mediaType != null) result.mediaType = mediaType;
    if (variants != null) result.variants.addAll(variants);
    if (estimatedBytes != null) result.estimatedBytes = estimatedBytes;
    if (durationSeconds != null) result.durationSeconds = durationSeconds;
    if (estimated != null) result.estimated = estimated;
    return result;
  }

  ProbeMediaResponse._();

  factory ProbeMediaResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeMediaResponse()..mergeFromBuffer(data, registry);
  factory ProbeMediaResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeMediaResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProbeMediaResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ProbeMediaResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'mediaType')
    ..pPM<AvailableHlsVariant>(2, _omitFieldNames ? '' : 'variants',
        subBuilder: AvailableHlsVariant.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'estimatedBytes')
    ..aD(4, _omitFieldNames ? '' : 'durationSeconds')
    ..aOB(5, _omitFieldNames ? '' : 'estimated')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeMediaResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeMediaResponse copyWith(void Function(ProbeMediaResponse) updates) =>
      super.copyWith((message) => updates(message as ProbeMediaResponse))
          as ProbeMediaResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProbeMediaResponse() / ProbeMediaResponse.new instead')
  static ProbeMediaResponse create() => ProbeMediaResponse._();
  static $pb.GeneratedMessage $_createMessage() => ProbeMediaResponse._();
  @$core.override
  ProbeMediaResponse createEmptyInstance() => ProbeMediaResponse._();
  @$core.pragma('dart2js:noInline')
  static ProbeMediaResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ProbeMediaResponse>(
          ProbeMediaResponse.$_createMessage);
  static ProbeMediaResponse? _defaultInstance;

  /// hls | mp4 | torrent | magnet | ""
  @$pb.TagNumber(1)
  $core.String get mediaType => $_getSZ(0);
  @$pb.TagNumber(1)
  set mediaType($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMediaType() => $_has(0);
  @$pb.TagNumber(1)
  void clearMediaType() => $_clearField(1);

  /// For an HLS master: one entry per variant. For a single file: one entry
  /// carrying the Content-Length.
  @$pb.TagNumber(2)
  $pb.PbList<AvailableHlsVariant> get variants => $_getList(1);

  /// Size of the whole asset when it is a single file (Content-Length), or the
  /// largest rung's estimate when a ladder was reported. 0 when unknown.
  @$pb.TagNumber(3)
  $fixnum.Int64 get estimatedBytes => $_getI64(2);
  @$pb.TagNumber(3)
  set estimatedBytes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEstimatedBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearEstimatedBytes() => $_clearField(3);

  /// Container duration in seconds, when known.
  @$pb.TagNumber(4)
  $core.double get durationSeconds => $_getN(3);
  @$pb.TagNumber(4)
  set durationSeconds($core.double value) => $_setDouble(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDurationSeconds() => $_has(3);
  @$pb.TagNumber(4)
  void clearDurationSeconds() => $_clearField(4);

  /// True when estimated_bytes came from a declared bitrate rather than a
  /// measured Content-Length, so the UI can label it "~".
  @$pb.TagNumber(5)
  $core.bool get estimated => $_getBF(4);
  @$pb.TagNumber(5)
  set estimated($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEstimated() => $_has(4);
  @$pb.TagNumber(5)
  void clearEstimated() => $_clearField(5);
}

/// Download
class Download extends $pb.GeneratedMessage {
  factory Download({
    $core.int? id,
    $core.Iterable<$core.String>? url,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
    $core.String? package,
    $core.Iterable<$core.int>? progress,
    $core.String? key,
    $core.String? title,
    DownloadMediaType? mediaType,
    DownloadStatus? status,
    $core.String? savePath,
    $core.String? date,
    $core.String? downloadUrl,
    $core.String? detailUrl,
    $core.int? priority,
    DownloadCategory? category,
  }) {
    final result = Download._();
    if (id != null) result.id = id;
    if (url != null) result.url.addAll(url);
    if (headers != null) result.headers.addEntries(headers);
    if (package != null) result.package = package;
    if (progress != null) result.progress.addAll(progress);
    if (key != null) result.key = key;
    if (title != null) result.title = title;
    if (mediaType != null) result.mediaType = mediaType;
    if (status != null) result.status = status;
    if (savePath != null) result.savePath = savePath;
    if (date != null) result.date = date;
    if (downloadUrl != null) result.downloadUrl = downloadUrl;
    if (detailUrl != null) result.detailUrl = detailUrl;
    if (priority != null) result.priority = priority;
    if (category != null) result.category = category;
    return result;
  }

  Download._();

  factory Download.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Download()..mergeFromBuffer(data, registry);
  factory Download.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Download()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Download',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: Download.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'id')
    ..pPS(2, _omitFieldNames ? '' : 'url')
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'headers',
        entryClassName: 'Download.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..aOS(4, _omitFieldNames ? '' : 'package')
    ..p<$core.int>(5, _omitFieldNames ? '' : 'progress', $pb.PbFieldType.K3)
    ..aOS(6, _omitFieldNames ? '' : 'key')
    ..aOS(7, _omitFieldNames ? '' : 'title')
    ..aE<DownloadMediaType>(8, _omitFieldNames ? '' : 'mediaType',
        enumValues: DownloadMediaType.values)
    ..aE<DownloadStatus>(9, _omitFieldNames ? '' : 'status',
        enumValues: DownloadStatus.values)
    ..aOS(10, _omitFieldNames ? '' : 'savePath')
    ..aOS(11, _omitFieldNames ? '' : 'date')
    ..aOS(12, _omitFieldNames ? '' : 'downloadUrl')
    ..aOS(13, _omitFieldNames ? '' : 'detailUrl')
    ..aI(14, _omitFieldNames ? '' : 'priority')
    ..aE<DownloadCategory>(15, _omitFieldNames ? '' : 'category',
        enumValues: DownloadCategory.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Download clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Download copyWith(void Function(Download) updates) =>
      super.copyWith((message) => updates(message as Download)) as Download;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Download() / Download.new instead')
  static Download create() => Download._();
  static $pb.GeneratedMessage $_createMessage() => Download._();
  @$core.override
  Download createEmptyInstance() => Download._();
  @$core.pragma('dart2js:noInline')
  static Download getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Download>(Download.$_createMessage);
  static Download? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get id => $_getIZ(0);
  @$pb.TagNumber(1)
  set id($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get url => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(2);

  @$pb.TagNumber(4)
  $core.String get package => $_getSZ(3);
  @$pb.TagNumber(4)
  set package($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPackage() => $_has(3);
  @$pb.TagNumber(4)
  void clearPackage() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$core.int> get progress => $_getList(4);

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
  DownloadMediaType get mediaType => $_getN(7);
  @$pb.TagNumber(8)
  set mediaType(DownloadMediaType value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasMediaType() => $_has(7);
  @$pb.TagNumber(8)
  void clearMediaType() => $_clearField(8);

  @$pb.TagNumber(9)
  DownloadStatus get status => $_getN(8);
  @$pb.TagNumber(9)
  set status(DownloadStatus value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasStatus() => $_has(8);
  @$pb.TagNumber(9)
  void clearStatus() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get savePath => $_getSZ(9);
  @$pb.TagNumber(10)
  set savePath($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasSavePath() => $_has(9);
  @$pb.TagNumber(10)
  void clearSavePath() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get date => $_getSZ(10);
  @$pb.TagNumber(11)
  set date($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasDate() => $_has(10);
  @$pb.TagNumber(11)
  void clearDate() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get downloadUrl => $_getSZ(11);
  @$pb.TagNumber(12)
  set downloadUrl($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasDownloadUrl() => $_has(11);
  @$pb.TagNumber(12)
  void clearDownloadUrl() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get detailUrl => $_getSZ(12);
  @$pb.TagNumber(13)
  set detailUrl($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasDetailUrl() => $_has(12);
  @$pb.TagNumber(13)
  void clearDetailUrl() => $_clearField(13);

  /// Priority used by the concurrency-limited scheduler. Higher runs first.
  @$pb.TagNumber(14)
  $core.int get priority => $_getIZ(13);
  @$pb.TagNumber(14)
  set priority($core.int value) => $_setSignedInt32(13, value);
  @$pb.TagNumber(14)
  $core.bool hasPriority() => $_has(13);
  @$pb.TagNumber(14)
  void clearPriority() => $_clearField(14);

  /// Content category (video / manga / novel) used for storage grouping.
  @$pb.TagNumber(15)
  DownloadCategory get category => $_getN(14);
  @$pb.TagNumber(15)
  set category(DownloadCategory value) => $_setField(15, value);
  @$pb.TagNumber(15)
  $core.bool hasCategory() => $_has(14);
  @$pb.TagNumber(15)
  void clearCategory() => $_clearField(15);
}

/// Torrent
class TorrentResult extends $pb.GeneratedMessage {
  factory TorrentResult({
    $core.String? infoHash,
    $core.String? name,
    $core.Iterable<$core.String>? files,
  }) {
    final result = TorrentResult._();
    if (infoHash != null) result.infoHash = infoHash;
    if (name != null) result.name = name;
    if (files != null) result.files.addAll(files);
    return result;
  }

  TorrentResult._();

  factory TorrentResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TorrentResult()..mergeFromBuffer(data, registry);
  factory TorrentResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TorrentResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TorrentResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: TorrentResult.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'infoHash')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..pPS(3, _omitFieldNames ? '' : 'files')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TorrentResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TorrentResult copyWith(void Function(TorrentResult) updates) =>
      super.copyWith((message) => updates(message as TorrentResult))
          as TorrentResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TorrentResult() / TorrentResult.new instead')
  static TorrentResult create() => TorrentResult._();
  static $pb.GeneratedMessage $_createMessage() => TorrentResult._();
  @$core.override
  TorrentResult createEmptyInstance() => TorrentResult._();
  @$core.pragma('dart2js:noInline')
  static TorrentResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TorrentResult>(
          TorrentResult.$_createMessage);
  static TorrentResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get infoHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set infoHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInfoHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfoHash() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get files => $_getList(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
