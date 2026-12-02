// This is a generated file - do not edit.
//
// Generated from proto/extension_model.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'extension_model.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'extension_model.pbenum.dart';

class ExtensionListItem extends $pb.GeneratedMessage {
  factory ExtensionListItem({
    $core.String? title,
    $core.String? url,
    $core.String? cover,
    $core.String? update,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = ExtensionListItem._();
    if (title != null) result.title = title;
    if (url != null) result.url = url;
    if (cover != null) result.cover = cover;
    if (update != null) result.update = update;
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  ExtensionListItem._();

  factory ExtensionListItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionListItem()..mergeFromBuffer(data, registry);
  factory ExtensionListItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionListItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionListItem',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionListItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(3, _omitFieldNames ? '' : 'cover')
    ..aOS(4, _omitFieldNames ? '' : 'update')
    ..m<$core.String, $core.String>(5, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ExtensionListItem.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionListItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionListItem copyWith(void Function(ExtensionListItem) updates) =>
      super.copyWith((message) => updates(message as ExtensionListItem))
          as ExtensionListItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionListItem() / ExtensionListItem.new instead')
  static ExtensionListItem create() => ExtensionListItem._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionListItem._();
  @$core.override
  ExtensionListItem createEmptyInstance() => ExtensionListItem._();
  @$core.pragma('dart2js:noInline')
  static ExtensionListItem getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionListItem>(
          ExtensionListItem.$_createMessage);
  static ExtensionListItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get cover => $_getSZ(2);
  @$pb.TagNumber(3)
  set cover($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCover() => $_has(2);
  @$pb.TagNumber(3)
  void clearCover() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get update => $_getSZ(3);
  @$pb.TagNumber(4)
  set update($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUpdate() => $_has(3);
  @$pb.TagNumber(4)
  void clearUpdate() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(4);
}

/// FilterOption pairs a stable option key with a display label.
class FilterOption extends $pb.GeneratedMessage {
  factory FilterOption({
    $core.String? label,
  }) {
    final result = FilterOption._();
    if (label != null) result.label = label;
    return result;
  }

  FilterOption._();

  factory FilterOption.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FilterOption()..mergeFromBuffer(data, registry);
  factory FilterOption.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FilterOption()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FilterOption',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: FilterOption.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'label')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilterOption clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilterOption copyWith(void Function(FilterOption) updates) =>
      super.copyWith((message) => updates(message as FilterOption))
          as FilterOption;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FilterOption() / FilterOption.new instead')
  static FilterOption create() => FilterOption._();
  static $pb.GeneratedMessage $_createMessage() => FilterOption._();
  @$core.override
  FilterOption createEmptyInstance() => FilterOption._();
  @$core.pragma('dart2js:noInline')
  static FilterOption getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FilterOption>(
          FilterOption.$_createMessage);
  static FilterOption? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get label => $_getSZ(0);
  @$pb.TagNumber(1)
  set label($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLabel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLabel() => $_clearField(1);
}

/// SelectFilter is a single-value filter: the user picks exactly one option
/// (max == 1). Default is the key of the pre-selected option.
class SelectFilter extends $pb.GeneratedMessage {
  factory SelectFilter({
    $core.String? title,
    $core.String? default_2,
    $core.Iterable<$core.MapEntry<$core.String, FilterOption>>? options,
  }) {
    final result = SelectFilter._();
    if (title != null) result.title = title;
    if (default_2 != null) result.default_2 = default_2;
    if (options != null) result.options.addEntries(options);
    return result;
  }

  SelectFilter._();

  factory SelectFilter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SelectFilter()..mergeFromBuffer(data, registry);
  factory SelectFilter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SelectFilter()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SelectFilter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: SelectFilter.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'default')
    ..m<$core.String, FilterOption>(3, _omitFieldNames ? '' : 'options',
        entryClassName: 'SelectFilter.OptionsEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: FilterOption.$_createMessage,
        valueDefaultOrMaker: FilterOption.getDefault,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SelectFilter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SelectFilter copyWith(void Function(SelectFilter) updates) =>
      super.copyWith((message) => updates(message as SelectFilter))
          as SelectFilter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SelectFilter() / SelectFilter.new instead')
  static SelectFilter create() => SelectFilter._();
  static $pb.GeneratedMessage $_createMessage() => SelectFilter._();
  @$core.override
  SelectFilter createEmptyInstance() => SelectFilter._();
  @$core.pragma('dart2js:noInline')
  static SelectFilter getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SelectFilter>(
          SelectFilter.$_createMessage);
  static SelectFilter? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get default_2 => $_getSZ(1);
  @$pb.TagNumber(2)
  set default_2($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDefault_2() => $_has(1);
  @$pb.TagNumber(2)
  void clearDefault_2() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, FilterOption> get options => $_getMap(2);
}

/// MultiSelectFilter is a multi-value filter: the user picks between min and
/// max options. Default is the list of pre-selected option keys.
class MultiSelectFilter extends $pb.GeneratedMessage {
  factory MultiSelectFilter({
    $core.String? title,
    $core.int? min,
    $core.int? max,
    $core.Iterable<$core.String>? default_4,
    $core.Iterable<$core.MapEntry<$core.String, FilterOption>>? options,
  }) {
    final result = MultiSelectFilter._();
    if (title != null) result.title = title;
    if (min != null) result.min = min;
    if (max != null) result.max = max;
    if (default_4 != null) result.default_4.addAll(default_4);
    if (options != null) result.options.addEntries(options);
    return result;
  }

  MultiSelectFilter._();

  factory MultiSelectFilter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MultiSelectFilter()..mergeFromBuffer(data, registry);
  factory MultiSelectFilter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MultiSelectFilter()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultiSelectFilter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: MultiSelectFilter.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aI(2, _omitFieldNames ? '' : 'min')
    ..aI(3, _omitFieldNames ? '' : 'max')
    ..pPS(4, _omitFieldNames ? '' : 'default')
    ..m<$core.String, FilterOption>(5, _omitFieldNames ? '' : 'options',
        entryClassName: 'MultiSelectFilter.OptionsEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: FilterOption.$_createMessage,
        valueDefaultOrMaker: FilterOption.getDefault,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSelectFilter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSelectFilter copyWith(void Function(MultiSelectFilter) updates) =>
      super.copyWith((message) => updates(message as MultiSelectFilter))
          as MultiSelectFilter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MultiSelectFilter() / MultiSelectFilter.new instead')
  static MultiSelectFilter create() => MultiSelectFilter._();
  static $pb.GeneratedMessage $_createMessage() => MultiSelectFilter._();
  @$core.override
  MultiSelectFilter createEmptyInstance() => MultiSelectFilter._();
  @$core.pragma('dart2js:noInline')
  static MultiSelectFilter getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MultiSelectFilter>(
          MultiSelectFilter.$_createMessage);
  static MultiSelectFilter? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get min => $_getIZ(1);
  @$pb.TagNumber(2)
  set min($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMin() => $_has(1);
  @$pb.TagNumber(2)
  void clearMin() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get max => $_getIZ(2);
  @$pb.TagNumber(3)
  set max($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMax() => $_has(2);
  @$pb.TagNumber(3)
  void clearMax() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get default_4 => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbMap<$core.String, FilterOption> get options => $_getMap(4);
}

/// RangeFilter is a numeric range filter with inclusive min/max bounds and
/// separate default values. No options map; the UI typically renders a
/// slider or two number inputs.
class RangeFilter extends $pb.GeneratedMessage {
  factory RangeFilter({
    $core.String? title,
    $core.int? min,
    $core.int? max,
    $core.int? defaultMin,
    $core.int? defaultMax,
  }) {
    final result = RangeFilter._();
    if (title != null) result.title = title;
    if (min != null) result.min = min;
    if (max != null) result.max = max;
    if (defaultMin != null) result.defaultMin = defaultMin;
    if (defaultMax != null) result.defaultMax = defaultMax;
    return result;
  }

  RangeFilter._();

  factory RangeFilter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RangeFilter()..mergeFromBuffer(data, registry);
  factory RangeFilter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RangeFilter()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RangeFilter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RangeFilter.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aI(2, _omitFieldNames ? '' : 'min')
    ..aI(3, _omitFieldNames ? '' : 'max')
    ..aI(4, _omitFieldNames ? '' : 'defaultMin')
    ..aI(5, _omitFieldNames ? '' : 'defaultMax')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RangeFilter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RangeFilter copyWith(void Function(RangeFilter) updates) =>
      super.copyWith((message) => updates(message as RangeFilter))
          as RangeFilter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RangeFilter() / RangeFilter.new instead')
  static RangeFilter create() => RangeFilter._();
  static $pb.GeneratedMessage $_createMessage() => RangeFilter._();
  @$core.override
  RangeFilter createEmptyInstance() => RangeFilter._();
  @$core.pragma('dart2js:noInline')
  static RangeFilter getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RangeFilter>(
          RangeFilter.$_createMessage);
  static RangeFilter? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get min => $_getIZ(1);
  @$pb.TagNumber(2)
  set min($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMin() => $_has(1);
  @$pb.TagNumber(2)
  void clearMin() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get max => $_getIZ(2);
  @$pb.TagNumber(3)
  set max($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMax() => $_has(2);
  @$pb.TagNumber(3)
  void clearMax() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get defaultMin => $_getIZ(3);
  @$pb.TagNumber(4)
  set defaultMin($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDefaultMin() => $_has(3);
  @$pb.TagNumber(4)
  void clearDefaultMin() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get defaultMax => $_getIZ(4);
  @$pb.TagNumber(5)
  set defaultMax($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDefaultMax() => $_has(4);
  @$pb.TagNumber(5)
  void clearDefaultMax() => $_clearField(5);
}

/// TextFilter is a free-form text filter: the user types an arbitrary string
/// and the host sends it back verbatim. There is no options map and no
/// min/max, so the selection carries exactly one value (the typed string).
///
/// Named after its value shape (like SelectFilter = one of many,
/// RangeFilter = numeric bounds) rather than its control, because the control
/// differs per platform: a tile that opens a text-input popup on touch, and
/// the same tile + popover on desktop. Hint is optional placeholder text.
class TextFilter extends $pb.GeneratedMessage {
  factory TextFilter({
    $core.String? title,
    $core.String? default_2,
    $core.String? hint,
  }) {
    final result = TextFilter._();
    if (title != null) result.title = title;
    if (default_2 != null) result.default_2 = default_2;
    if (hint != null) result.hint = hint;
    return result;
  }

  TextFilter._();

  factory TextFilter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TextFilter()..mergeFromBuffer(data, registry);
  factory TextFilter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TextFilter()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TextFilter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: TextFilter.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'default')
    ..aOS(3, _omitFieldNames ? '' : 'hint')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TextFilter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TextFilter copyWith(void Function(TextFilter) updates) =>
      super.copyWith((message) => updates(message as TextFilter)) as TextFilter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TextFilter() / TextFilter.new instead')
  static TextFilter create() => TextFilter._();
  static $pb.GeneratedMessage $_createMessage() => TextFilter._();
  @$core.override
  TextFilter createEmptyInstance() => TextFilter._();
  @$core.pragma('dart2js:noInline')
  static TextFilter getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TextFilter>(TextFilter.$_createMessage);
  static TextFilter? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get default_2 => $_getSZ(1);
  @$pb.TagNumber(2)
  set default_2($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDefault_2() => $_has(1);
  @$pb.TagNumber(2)
  void clearDefault_2() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get hint => $_getSZ(2);
  @$pb.TagNumber(3)
  set hint($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHint() => $_has(2);
  @$pb.TagNumber(3)
  void clearHint() => $_clearField(3);
}

enum ExtensionFilter_Kind { select, multiSelect, range, text, notSet }

/// ExtensionFilter is the typed filter definition returned by CreateFilter.
/// Exactly one of its variants is set; consumers switch on the oneof.
class ExtensionFilter extends $pb.GeneratedMessage {
  factory ExtensionFilter({
    SelectFilter? select,
    MultiSelectFilter? multiSelect,
    RangeFilter? range,
    TextFilter? text,
  }) {
    final result = ExtensionFilter._();
    if (select != null) result.select = select;
    if (multiSelect != null) result.multiSelect = multiSelect;
    if (range != null) result.range = range;
    if (text != null) result.text = text;
    return result;
  }

  ExtensionFilter._();

  factory ExtensionFilter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionFilter()..mergeFromBuffer(data, registry);
  factory ExtensionFilter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionFilter()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, ExtensionFilter_Kind>
      _ExtensionFilter_KindByTag = {
    1: ExtensionFilter_Kind.select,
    2: ExtensionFilter_Kind.multiSelect,
    3: ExtensionFilter_Kind.range,
    4: ExtensionFilter_Kind.text,
    0: ExtensionFilter_Kind.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionFilter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionFilter.$_createMessage)
    ..oo(0, [1, 2, 3, 4])
    ..aOM<SelectFilter>(1, _omitFieldNames ? '' : 'select',
        subBuilder: SelectFilter.$_createMessage)
    ..aOM<MultiSelectFilter>(2, _omitFieldNames ? '' : 'multiSelect',
        subBuilder: MultiSelectFilter.$_createMessage)
    ..aOM<RangeFilter>(3, _omitFieldNames ? '' : 'range',
        subBuilder: RangeFilter.$_createMessage)
    ..aOM<TextFilter>(4, _omitFieldNames ? '' : 'text',
        subBuilder: TextFilter.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionFilter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionFilter copyWith(void Function(ExtensionFilter) updates) =>
      super.copyWith((message) => updates(message as ExtensionFilter))
          as ExtensionFilter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionFilter() / ExtensionFilter.new instead')
  static ExtensionFilter create() => ExtensionFilter._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionFilter._();
  @$core.override
  ExtensionFilter createEmptyInstance() => ExtensionFilter._();
  @$core.pragma('dart2js:noInline')
  static ExtensionFilter getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionFilter>(
          ExtensionFilter.$_createMessage);
  static ExtensionFilter? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  ExtensionFilter_Kind whichKind() =>
      _ExtensionFilter_KindByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearKind() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  SelectFilter get select => $_getN(0);
  @$pb.TagNumber(1)
  set select(SelectFilter value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSelect() => $_has(0);
  @$pb.TagNumber(1)
  void clearSelect() => $_clearField(1);
  @$pb.TagNumber(1)
  SelectFilter ensureSelect() => $_ensure(0);

  @$pb.TagNumber(2)
  MultiSelectFilter get multiSelect => $_getN(1);
  @$pb.TagNumber(2)
  set multiSelect(MultiSelectFilter value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMultiSelect() => $_has(1);
  @$pb.TagNumber(2)
  void clearMultiSelect() => $_clearField(2);
  @$pb.TagNumber(2)
  MultiSelectFilter ensureMultiSelect() => $_ensure(1);

  @$pb.TagNumber(3)
  RangeFilter get range => $_getN(2);
  @$pb.TagNumber(3)
  set range(RangeFilter value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasRange() => $_has(2);
  @$pb.TagNumber(3)
  void clearRange() => $_clearField(3);
  @$pb.TagNumber(3)
  RangeFilter ensureRange() => $_ensure(2);

  @$pb.TagNumber(4)
  TextFilter get text => $_getN(3);
  @$pb.TagNumber(4)
  set text(TextFilter value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasText() => $_has(3);
  @$pb.TagNumber(4)
  void clearText() => $_clearField(4);
  @$pb.TagNumber(4)
  TextFilter ensureText() => $_ensure(3);
}

class ExtensionDetail extends $pb.GeneratedMessage {
  factory ExtensionDetail({
    $core.String? title,
    $core.String? cover,
    $core.String? desc,
    $core.Iterable<ExtensionEpisodeGroup>? episodes,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
    $core.Iterable<$core.String>? tags,
  }) {
    final result = ExtensionDetail._();
    if (title != null) result.title = title;
    if (cover != null) result.cover = cover;
    if (desc != null) result.desc = desc;
    if (episodes != null) result.episodes.addAll(episodes);
    if (headers != null) result.headers.addEntries(headers);
    if (tags != null) result.tags.addAll(tags);
    return result;
  }

  ExtensionDetail._();

  factory ExtensionDetail.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionDetail()..mergeFromBuffer(data, registry);
  factory ExtensionDetail.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionDetail()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionDetail',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionDetail.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'cover')
    ..aOS(3, _omitFieldNames ? '' : 'desc')
    ..pPM<ExtensionEpisodeGroup>(4, _omitFieldNames ? '' : 'episodes',
        subBuilder: ExtensionEpisodeGroup.$_createMessage)
    ..m<$core.String, $core.String>(5, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ExtensionDetail.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..pPS(6, _omitFieldNames ? '' : 'tags')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionDetail clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionDetail copyWith(void Function(ExtensionDetail) updates) =>
      super.copyWith((message) => updates(message as ExtensionDetail))
          as ExtensionDetail;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionDetail() / ExtensionDetail.new instead')
  static ExtensionDetail create() => ExtensionDetail._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionDetail._();
  @$core.override
  ExtensionDetail createEmptyInstance() => ExtensionDetail._();
  @$core.pragma('dart2js:noInline')
  static ExtensionDetail getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionDetail>(
          ExtensionDetail.$_createMessage);
  static ExtensionDetail? _defaultInstance;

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
  $pb.PbList<ExtensionEpisodeGroup> get episodes => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(4);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get tags => $_getList(5);
}

class ExtensionEpisodeGroup extends $pb.GeneratedMessage {
  factory ExtensionEpisodeGroup({
    $core.String? title,
    $core.Iterable<ExtensionEpisode>? urls,
  }) {
    final result = ExtensionEpisodeGroup._();
    if (title != null) result.title = title;
    if (urls != null) result.urls.addAll(urls);
    return result;
  }

  ExtensionEpisodeGroup._();

  factory ExtensionEpisodeGroup.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionEpisodeGroup()..mergeFromBuffer(data, registry);
  factory ExtensionEpisodeGroup.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionEpisodeGroup()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionEpisodeGroup',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionEpisodeGroup.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..pPM<ExtensionEpisode>(2, _omitFieldNames ? '' : 'urls',
        subBuilder: ExtensionEpisode.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionEpisodeGroup clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionEpisodeGroup copyWith(
          void Function(ExtensionEpisodeGroup) updates) =>
      super.copyWith((message) => updates(message as ExtensionEpisodeGroup))
          as ExtensionEpisodeGroup;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionEpisodeGroup() / ExtensionEpisodeGroup.new instead')
  static ExtensionEpisodeGroup create() => ExtensionEpisodeGroup._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionEpisodeGroup._();
  @$core.override
  ExtensionEpisodeGroup createEmptyInstance() => ExtensionEpisodeGroup._();
  @$core.pragma('dart2js:noInline')
  static ExtensionEpisodeGroup getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionEpisodeGroup>(
          ExtensionEpisodeGroup.$_createMessage);
  static ExtensionEpisodeGroup? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<ExtensionEpisode> get urls => $_getList(1);
}

class ExtensionEpisode extends $pb.GeneratedMessage {
  factory ExtensionEpisode({
    $core.String? name,
    $core.String? url,
    $core.String? update,
    $core.String? description,
  }) {
    final result = ExtensionEpisode._();
    if (name != null) result.name = name;
    if (url != null) result.url = url;
    if (update != null) result.update = update;
    if (description != null) result.description = description;
    return result;
  }

  ExtensionEpisode._();

  factory ExtensionEpisode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionEpisode()..mergeFromBuffer(data, registry);
  factory ExtensionEpisode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionEpisode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionEpisode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionEpisode.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(3, _omitFieldNames ? '' : 'update')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionEpisode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionEpisode copyWith(void Function(ExtensionEpisode) updates) =>
      super.copyWith((message) => updates(message as ExtensionEpisode))
          as ExtensionEpisode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionEpisode() / ExtensionEpisode.new instead')
  static ExtensionEpisode create() => ExtensionEpisode._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionEpisode._();
  @$core.override
  ExtensionEpisode createEmptyInstance() => ExtensionEpisode._();
  @$core.pragma('dart2js:noInline')
  static ExtensionEpisode getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionEpisode>(
          ExtensionEpisode.$_createMessage);
  static ExtensionEpisode? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get update => $_getSZ(2);
  @$pb.TagNumber(3)
  set update($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUpdate() => $_has(2);
  @$pb.TagNumber(3)
  void clearUpdate() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);
}

class ExtensionMirror extends $pb.GeneratedMessage {
  factory ExtensionMirror({
    $core.String? name,
    $core.String? url,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = ExtensionMirror._();
    if (name != null) result.name = name;
    if (url != null) result.url = url;
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  ExtensionMirror._();

  factory ExtensionMirror.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMirror()..mergeFromBuffer(data, registry);
  factory ExtensionMirror.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMirror()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionMirror',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionMirror.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ExtensionMirror.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMirror clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMirror copyWith(void Function(ExtensionMirror) updates) =>
      super.copyWith((message) => updates(message as ExtensionMirror))
          as ExtensionMirror;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionMirror() / ExtensionMirror.new instead')
  static ExtensionMirror create() => ExtensionMirror._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionMirror._();
  @$core.override
  ExtensionMirror createEmptyInstance() => ExtensionMirror._();
  @$core.pragma('dart2js:noInline')
  static ExtensionMirror getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionMirror>(
          ExtensionMirror.$_createMessage);
  static ExtensionMirror? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  /// Headers the client must send when fetching the mirror stream (e.g.
  /// Referer/User-Agent required by the source CDN). Populated by the golang
  /// (V2) runtime from the resolved stream's referer and the browser UA.
  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(2);
}

class ExtensionMirrorGroup extends $pb.GeneratedMessage {
  factory ExtensionMirrorGroup({
    $core.String? title,
    $core.Iterable<ExtensionMirror>? mirrors,
  }) {
    final result = ExtensionMirrorGroup._();
    if (title != null) result.title = title;
    if (mirrors != null) result.mirrors.addAll(mirrors);
    return result;
  }

  ExtensionMirrorGroup._();

  factory ExtensionMirrorGroup.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMirrorGroup()..mergeFromBuffer(data, registry);
  factory ExtensionMirrorGroup.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMirrorGroup()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionMirrorGroup',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionMirrorGroup.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..pPM<ExtensionMirror>(2, _omitFieldNames ? '' : 'mirrors',
        subBuilder: ExtensionMirror.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMirrorGroup clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMirrorGroup copyWith(void Function(ExtensionMirrorGroup) updates) =>
      super.copyWith((message) => updates(message as ExtensionMirrorGroup))
          as ExtensionMirrorGroup;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionMirrorGroup() / ExtensionMirrorGroup.new instead')
  static ExtensionMirrorGroup create() => ExtensionMirrorGroup._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionMirrorGroup._();
  @$core.override
  ExtensionMirrorGroup createEmptyInstance() => ExtensionMirrorGroup._();
  @$core.pragma('dart2js:noInline')
  static ExtensionMirrorGroup getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionMirrorGroup>(
          ExtensionMirrorGroup.$_createMessage);
  static ExtensionMirrorGroup? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<ExtensionMirror> get mirrors => $_getList(1);
}

class ExtensionBangumiWatchSubtitle extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatchSubtitle({
    $core.String? language,
    $core.String? title,
    $core.String? url,
  }) {
    final result = ExtensionBangumiWatchSubtitle._();
    if (language != null) result.language = language;
    if (title != null) result.title = title;
    if (url != null) result.url = url;
    return result;
  }

  ExtensionBangumiWatchSubtitle._();

  factory ExtensionBangumiWatchSubtitle.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchSubtitle()..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatchSubtitle.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchSubtitle()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatchSubtitle',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionBangumiWatchSubtitle.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'language')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchSubtitle clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchSubtitle copyWith(
          void Function(ExtensionBangumiWatchSubtitle) updates) =>
      super.copyWith(
              (message) => updates(message as ExtensionBangumiWatchSubtitle))
          as ExtensionBangumiWatchSubtitle;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatchSubtitle() / ExtensionBangumiWatchSubtitle.new instead')
  static ExtensionBangumiWatchSubtitle create() =>
      ExtensionBangumiWatchSubtitle._();
  static $pb.GeneratedMessage $_createMessage() =>
      ExtensionBangumiWatchSubtitle._();
  @$core.override
  ExtensionBangumiWatchSubtitle createEmptyInstance() =>
      ExtensionBangumiWatchSubtitle._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatchSubtitle getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionBangumiWatchSubtitle>(
          ExtensionBangumiWatchSubtitle.$_createMessage);
  static ExtensionBangumiWatchSubtitle? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get language => $_getSZ(0);
  @$pb.TagNumber(1)
  set language($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLanguage() => $_has(0);
  @$pb.TagNumber(1)
  void clearLanguage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get url => $_getSZ(2);
  @$pb.TagNumber(3)
  set url($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUrl() => $_has(2);
  @$pb.TagNumber(3)
  void clearUrl() => $_clearField(3);
}

/// Torrent resolution is handled on the frontend, not by the extension. These
/// messages describe the resolved torrent's metainfo and file tree so the
/// frontend can read the tree and decide which files to download.
class ExtensionBangumiWatchTorrentFileTreeFile extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatchTorrentFileTreeFile({
    $fixnum.Int64? length,
    $core.String? piecesRoot,
  }) {
    final result = ExtensionBangumiWatchTorrentFileTreeFile._();
    if (length != null) result.length = length;
    if (piecesRoot != null) result.piecesRoot = piecesRoot;
    return result;
  }

  ExtensionBangumiWatchTorrentFileTreeFile._();

  factory ExtensionBangumiWatchTorrentFileTreeFile.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentFileTreeFile()
        ..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatchTorrentFileTreeFile.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentFileTreeFile()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatchTorrentFileTreeFile',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance:
          ExtensionBangumiWatchTorrentFileTreeFile.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'length')
    ..aOS(2, _omitFieldNames ? '' : 'piecesRoot', protoName: 'piecesRoot')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentFileTreeFile clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentFileTreeFile copyWith(
          void Function(ExtensionBangumiWatchTorrentFileTreeFile) updates) =>
      super.copyWith((message) =>
              updates(message as ExtensionBangumiWatchTorrentFileTreeFile))
          as ExtensionBangumiWatchTorrentFileTreeFile;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatchTorrentFileTreeFile() / ExtensionBangumiWatchTorrentFileTreeFile.new instead')
  static ExtensionBangumiWatchTorrentFileTreeFile create() =>
      ExtensionBangumiWatchTorrentFileTreeFile._();
  static $pb.GeneratedMessage $_createMessage() =>
      ExtensionBangumiWatchTorrentFileTreeFile._();
  @$core.override
  ExtensionBangumiWatchTorrentFileTreeFile createEmptyInstance() =>
      ExtensionBangumiWatchTorrentFileTreeFile._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatchTorrentFileTreeFile getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              ExtensionBangumiWatchTorrentFileTreeFile>(
          ExtensionBangumiWatchTorrentFileTreeFile.$_createMessage);
  static ExtensionBangumiWatchTorrentFileTreeFile? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get length => $_getI64(0);
  @$pb.TagNumber(1)
  set length($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLength() => $_has(0);
  @$pb.TagNumber(1)
  void clearLength() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get piecesRoot => $_getSZ(1);
  @$pb.TagNumber(2)
  set piecesRoot($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPiecesRoot() => $_has(1);
  @$pb.TagNumber(2)
  void clearPiecesRoot() => $_clearField(2);
}

class ExtensionBangumiWatchTorrentFileTree extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatchTorrentFileTree({
    ExtensionBangumiWatchTorrentFileTreeFile? file,
    $core.Iterable<
            $core.MapEntry<$core.String, ExtensionBangumiWatchTorrentFileTree>>?
        dir,
  }) {
    final result = ExtensionBangumiWatchTorrentFileTree._();
    if (file != null) result.file = file;
    if (dir != null) result.dir.addEntries(dir);
    return result;
  }

  ExtensionBangumiWatchTorrentFileTree._();

  factory ExtensionBangumiWatchTorrentFileTree.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentFileTree()..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatchTorrentFileTree.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentFileTree()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatchTorrentFileTree',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionBangumiWatchTorrentFileTree.$_createMessage)
    ..aOM<ExtensionBangumiWatchTorrentFileTreeFile>(
        1, _omitFieldNames ? '' : 'file',
        subBuilder: ExtensionBangumiWatchTorrentFileTreeFile.$_createMessage)
    ..m<$core.String, ExtensionBangumiWatchTorrentFileTree>(
        2, _omitFieldNames ? '' : 'dir',
        entryClassName: 'ExtensionBangumiWatchTorrentFileTree.DirEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: ExtensionBangumiWatchTorrentFileTree.$_createMessage,
        valueDefaultOrMaker: ExtensionBangumiWatchTorrentFileTree.getDefault,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentFileTree clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentFileTree copyWith(
          void Function(ExtensionBangumiWatchTorrentFileTree) updates) =>
      super.copyWith((message) =>
              updates(message as ExtensionBangumiWatchTorrentFileTree))
          as ExtensionBangumiWatchTorrentFileTree;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatchTorrentFileTree() / ExtensionBangumiWatchTorrentFileTree.new instead')
  static ExtensionBangumiWatchTorrentFileTree create() =>
      ExtensionBangumiWatchTorrentFileTree._();
  static $pb.GeneratedMessage $_createMessage() =>
      ExtensionBangumiWatchTorrentFileTree._();
  @$core.override
  ExtensionBangumiWatchTorrentFileTree createEmptyInstance() =>
      ExtensionBangumiWatchTorrentFileTree._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatchTorrentFileTree getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              ExtensionBangumiWatchTorrentFileTree>(
          ExtensionBangumiWatchTorrentFileTree.$_createMessage);
  static ExtensionBangumiWatchTorrentFileTree? _defaultInstance;

  @$pb.TagNumber(1)
  ExtensionBangumiWatchTorrentFileTreeFile get file => $_getN(0);
  @$pb.TagNumber(1)
  set file(ExtensionBangumiWatchTorrentFileTreeFile value) =>
      $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasFile() => $_has(0);
  @$pb.TagNumber(1)
  void clearFile() => $_clearField(1);
  @$pb.TagNumber(1)
  ExtensionBangumiWatchTorrentFileTreeFile ensureFile() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbMap<$core.String, ExtensionBangumiWatchTorrentFileTree> get dir =>
      $_getMap(1);
}

class ExtensionBangumiWatchTorrentDetail extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatchTorrentDetail({
    $core.int? pieceLength,
    $core.String? pieces,
    $core.String? name,
    $core.String? nameUtf8,
    $fixnum.Int64? length,
    $core.String? source,
    $core.int? metaVersion,
    ExtensionBangumiWatchTorrentFileTree? fileTree,
  }) {
    final result = ExtensionBangumiWatchTorrentDetail._();
    if (pieceLength != null) result.pieceLength = pieceLength;
    if (pieces != null) result.pieces = pieces;
    if (name != null) result.name = name;
    if (nameUtf8 != null) result.nameUtf8 = nameUtf8;
    if (length != null) result.length = length;
    if (source != null) result.source = source;
    if (metaVersion != null) result.metaVersion = metaVersion;
    if (fileTree != null) result.fileTree = fileTree;
    return result;
  }

  ExtensionBangumiWatchTorrentDetail._();

  factory ExtensionBangumiWatchTorrentDetail.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentDetail()..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatchTorrentDetail.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrentDetail()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatchTorrentDetail',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionBangumiWatchTorrentDetail.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'pieceLength', protoName: 'pieceLength')
    ..aOS(2, _omitFieldNames ? '' : 'pieces')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'nameUtf8', protoName: 'nameUtf8')
    ..aInt64(5, _omitFieldNames ? '' : 'length')
    ..aOS(6, _omitFieldNames ? '' : 'source')
    ..aI(7, _omitFieldNames ? '' : 'metaVersion', protoName: 'metaVersion')
    ..aOM<ExtensionBangumiWatchTorrentFileTree>(
        8, _omitFieldNames ? '' : 'fileTree',
        protoName: 'fileTree',
        subBuilder: ExtensionBangumiWatchTorrentFileTree.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentDetail clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrentDetail copyWith(
          void Function(ExtensionBangumiWatchTorrentDetail) updates) =>
      super.copyWith((message) =>
              updates(message as ExtensionBangumiWatchTorrentDetail))
          as ExtensionBangumiWatchTorrentDetail;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatchTorrentDetail() / ExtensionBangumiWatchTorrentDetail.new instead')
  static ExtensionBangumiWatchTorrentDetail create() =>
      ExtensionBangumiWatchTorrentDetail._();
  static $pb.GeneratedMessage $_createMessage() =>
      ExtensionBangumiWatchTorrentDetail._();
  @$core.override
  ExtensionBangumiWatchTorrentDetail createEmptyInstance() =>
      ExtensionBangumiWatchTorrentDetail._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatchTorrentDetail getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionBangumiWatchTorrentDetail>(
          ExtensionBangumiWatchTorrentDetail.$_createMessage);
  static ExtensionBangumiWatchTorrentDetail? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get pieceLength => $_getIZ(0);
  @$pb.TagNumber(1)
  set pieceLength($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPieceLength() => $_has(0);
  @$pb.TagNumber(1)
  void clearPieceLength() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get pieces => $_getSZ(1);
  @$pb.TagNumber(2)
  set pieces($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPieces() => $_has(1);
  @$pb.TagNumber(2)
  void clearPieces() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get nameUtf8 => $_getSZ(3);
  @$pb.TagNumber(4)
  set nameUtf8($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasNameUtf8() => $_has(3);
  @$pb.TagNumber(4)
  void clearNameUtf8() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get length => $_getI64(4);
  @$pb.TagNumber(5)
  set length($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLength() => $_has(4);
  @$pb.TagNumber(5)
  void clearLength() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get source => $_getSZ(5);
  @$pb.TagNumber(6)
  set source($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSource() => $_has(5);
  @$pb.TagNumber(6)
  void clearSource() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get metaVersion => $_getIZ(6);
  @$pb.TagNumber(7)
  set metaVersion($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMetaVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearMetaVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  ExtensionBangumiWatchTorrentFileTree get fileTree => $_getN(7);
  @$pb.TagNumber(8)
  set fileTree(ExtensionBangumiWatchTorrentFileTree value) =>
      $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasFileTree() => $_has(7);
  @$pb.TagNumber(8)
  void clearFileTree() => $_clearField(8);
  @$pb.TagNumber(8)
  ExtensionBangumiWatchTorrentFileTree ensureFileTree() => $_ensure(7);
}

class ExtensionBangumiWatchTorrent extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatchTorrent({
    $core.String? infoHash,
    ExtensionBangumiWatchTorrentDetail? detail,
    $core.Iterable<$core.String>? files,
  }) {
    final result = ExtensionBangumiWatchTorrent._();
    if (infoHash != null) result.infoHash = infoHash;
    if (detail != null) result.detail = detail;
    if (files != null) result.files.addAll(files);
    return result;
  }

  ExtensionBangumiWatchTorrent._();

  factory ExtensionBangumiWatchTorrent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrent()..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatchTorrent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatchTorrent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatchTorrent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionBangumiWatchTorrent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'infoHash', protoName: 'infoHash')
    ..aOM<ExtensionBangumiWatchTorrentDetail>(
        2, _omitFieldNames ? '' : 'detail',
        subBuilder: ExtensionBangumiWatchTorrentDetail.$_createMessage)
    ..pPS(3, _omitFieldNames ? '' : 'files')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatchTorrent copyWith(
          void Function(ExtensionBangumiWatchTorrent) updates) =>
      super.copyWith(
              (message) => updates(message as ExtensionBangumiWatchTorrent))
          as ExtensionBangumiWatchTorrent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatchTorrent() / ExtensionBangumiWatchTorrent.new instead')
  static ExtensionBangumiWatchTorrent create() =>
      ExtensionBangumiWatchTorrent._();
  static $pb.GeneratedMessage $_createMessage() =>
      ExtensionBangumiWatchTorrent._();
  @$core.override
  ExtensionBangumiWatchTorrent createEmptyInstance() =>
      ExtensionBangumiWatchTorrent._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatchTorrent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionBangumiWatchTorrent>(
          ExtensionBangumiWatchTorrent.$_createMessage);
  static ExtensionBangumiWatchTorrent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get infoHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set infoHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInfoHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearInfoHash() => $_clearField(1);

  @$pb.TagNumber(2)
  ExtensionBangumiWatchTorrentDetail get detail => $_getN(1);
  @$pb.TagNumber(2)
  set detail(ExtensionBangumiWatchTorrentDetail value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasDetail() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetail() => $_clearField(2);
  @$pb.TagNumber(2)
  ExtensionBangumiWatchTorrentDetail ensureDetail() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get files => $_getList(2);
}

class ExtensionBangumiWatch extends $pb.GeneratedMessage {
  factory ExtensionBangumiWatch({
    $core.String? type,
    $core.String? url,
    $core.Iterable<ExtensionBangumiWatchSubtitle>? subtitles,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
    $core.String? audioTrack,
    ExtensionBangumiWatchTorrent? torrent,
  }) {
    final result = ExtensionBangumiWatch._();
    if (type != null) result.type = type;
    if (url != null) result.url = url;
    if (subtitles != null) result.subtitles.addAll(subtitles);
    if (headers != null) result.headers.addEntries(headers);
    if (audioTrack != null) result.audioTrack = audioTrack;
    if (torrent != null) result.torrent = torrent;
    return result;
  }

  ExtensionBangumiWatch._();

  factory ExtensionBangumiWatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatch()..mergeFromBuffer(data, registry);
  factory ExtensionBangumiWatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionBangumiWatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionBangumiWatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionBangumiWatch.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'type')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..pPM<ExtensionBangumiWatchSubtitle>(3, _omitFieldNames ? '' : 'subtitles',
        subBuilder: ExtensionBangumiWatchSubtitle.$_createMessage)
    ..m<$core.String, $core.String>(4, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ExtensionBangumiWatch.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..aOS(5, _omitFieldNames ? '' : 'audioTrack', protoName: 'audioTrack')
    ..aOM<ExtensionBangumiWatchTorrent>(6, _omitFieldNames ? '' : 'torrent',
        subBuilder: ExtensionBangumiWatchTorrent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionBangumiWatch copyWith(
          void Function(ExtensionBangumiWatch) updates) =>
      super.copyWith((message) => updates(message as ExtensionBangumiWatch))
          as ExtensionBangumiWatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionBangumiWatch() / ExtensionBangumiWatch.new instead')
  static ExtensionBangumiWatch create() => ExtensionBangumiWatch._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionBangumiWatch._();
  @$core.override
  ExtensionBangumiWatch createEmptyInstance() => ExtensionBangumiWatch._();
  @$core.pragma('dart2js:noInline')
  static ExtensionBangumiWatch getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionBangumiWatch>(
          ExtensionBangumiWatch.$_createMessage);
  static ExtensionBangumiWatch? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get type => $_getSZ(0);
  @$pb.TagNumber(1)
  set type($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasType() => $_has(0);
  @$pb.TagNumber(1)
  void clearType() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<ExtensionBangumiWatchSubtitle> get subtitles => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(3);

  @$pb.TagNumber(5)
  $core.String get audioTrack => $_getSZ(4);
  @$pb.TagNumber(5)
  set audioTrack($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAudioTrack() => $_has(4);
  @$pb.TagNumber(5)
  void clearAudioTrack() => $_clearField(5);

  /// Resolved torrent handle. Populated when the extension's Watch returns a
  /// magnet:/torrent URL (or resolves one explicitly); the frontend reads it to
  /// render the file tree and pick files to download. Absent for plain streams.
  @$pb.TagNumber(6)
  ExtensionBangumiWatchTorrent get torrent => $_getN(5);
  @$pb.TagNumber(6)
  set torrent(ExtensionBangumiWatchTorrent value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasTorrent() => $_has(5);
  @$pb.TagNumber(6)
  void clearTorrent() => $_clearField(6);
  @$pb.TagNumber(6)
  ExtensionBangumiWatchTorrent ensureTorrent() => $_ensure(5);
}

class ExtensionMangaWatch extends $pb.GeneratedMessage {
  factory ExtensionMangaWatch({
    $core.Iterable<$core.String>? urls,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = ExtensionMangaWatch._();
    if (urls != null) result.urls.addAll(urls);
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  ExtensionMangaWatch._();

  factory ExtensionMangaWatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMangaWatch()..mergeFromBuffer(data, registry);
  factory ExtensionMangaWatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionMangaWatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionMangaWatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionMangaWatch.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'urls')
    ..m<$core.String, $core.String>(2, _omitFieldNames ? '' : 'headers',
        entryClassName: 'ExtensionMangaWatch.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('miru'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMangaWatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionMangaWatch copyWith(void Function(ExtensionMangaWatch) updates) =>
      super.copyWith((message) => updates(message as ExtensionMangaWatch))
          as ExtensionMangaWatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ExtensionMangaWatch() / ExtensionMangaWatch.new instead')
  static ExtensionMangaWatch create() => ExtensionMangaWatch._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionMangaWatch._();
  @$core.override
  ExtensionMangaWatch createEmptyInstance() => ExtensionMangaWatch._();
  @$core.pragma('dart2js:noInline')
  static ExtensionMangaWatch getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionMangaWatch>(
          ExtensionMangaWatch.$_createMessage);
  static ExtensionMangaWatch? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get urls => $_getList(0);

  @$pb.TagNumber(2)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(1);
}

class ExtensionFikushonWatch extends $pb.GeneratedMessage {
  factory ExtensionFikushonWatch({
    $core.Iterable<$core.String>? content,
    $core.String? title,
    $core.String? subtitle,
  }) {
    final result = ExtensionFikushonWatch._();
    if (content != null) result.content.addAll(content);
    if (title != null) result.title = title;
    if (subtitle != null) result.subtitle = subtitle;
    return result;
  }

  ExtensionFikushonWatch._();

  factory ExtensionFikushonWatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionFikushonWatch()..mergeFromBuffer(data, registry);
  factory ExtensionFikushonWatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionFikushonWatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionFikushonWatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionFikushonWatch.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'content')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'subtitle')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionFikushonWatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionFikushonWatch copyWith(
          void Function(ExtensionFikushonWatch) updates) =>
      super.copyWith((message) => updates(message as ExtensionFikushonWatch))
          as ExtensionFikushonWatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ExtensionFikushonWatch() / ExtensionFikushonWatch.new instead')
  static ExtensionFikushonWatch create() => ExtensionFikushonWatch._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionFikushonWatch._();
  @$core.override
  ExtensionFikushonWatch createEmptyInstance() => ExtensionFikushonWatch._();
  @$core.pragma('dart2js:noInline')
  static ExtensionFikushonWatch getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExtensionFikushonWatch>(
          ExtensionFikushonWatch.$_createMessage);
  static ExtensionFikushonWatch? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get content => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get subtitle => $_getSZ(2);
  @$pb.TagNumber(3)
  set subtitle($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSubtitle() => $_has(2);
  @$pb.TagNumber(3)
  void clearSubtitle() => $_clearField(3);
}

/// ExtensionAllWatch bundles the three per-type watch shapes (manga, fikushon and
/// bangumi) behind a single "all" extension type. An extension that declares
/// @type all returns this message so the client can render any of the three
/// media kinds from one watch call.
class ExtensionAllWatch extends $pb.GeneratedMessage {
  factory ExtensionAllWatch({
    ExtensionMangaWatch? manga,
    ExtensionFikushonWatch? fikushon,
    ExtensionBangumiWatch? bangumi,
  }) {
    final result = ExtensionAllWatch._();
    if (manga != null) result.manga = manga;
    if (fikushon != null) result.fikushon = fikushon;
    if (bangumi != null) result.bangumi = bangumi;
    return result;
  }

  ExtensionAllWatch._();

  factory ExtensionAllWatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionAllWatch()..mergeFromBuffer(data, registry);
  factory ExtensionAllWatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionAllWatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionAllWatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionAllWatch.$_createMessage)
    ..aOM<ExtensionMangaWatch>(1, _omitFieldNames ? '' : 'manga',
        subBuilder: ExtensionMangaWatch.$_createMessage)
    ..aOM<ExtensionFikushonWatch>(2, _omitFieldNames ? '' : 'fikushon',
        subBuilder: ExtensionFikushonWatch.$_createMessage)
    ..aOM<ExtensionBangumiWatch>(3, _omitFieldNames ? '' : 'bangumi',
        subBuilder: ExtensionBangumiWatch.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionAllWatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionAllWatch copyWith(void Function(ExtensionAllWatch) updates) =>
      super.copyWith((message) => updates(message as ExtensionAllWatch))
          as ExtensionAllWatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionAllWatch() / ExtensionAllWatch.new instead')
  static ExtensionAllWatch create() => ExtensionAllWatch._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionAllWatch._();
  @$core.override
  ExtensionAllWatch createEmptyInstance() => ExtensionAllWatch._();
  @$core.pragma('dart2js:noInline')
  static ExtensionAllWatch getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionAllWatch>(
          ExtensionAllWatch.$_createMessage);
  static ExtensionAllWatch? _defaultInstance;

  @$pb.TagNumber(1)
  ExtensionMangaWatch get manga => $_getN(0);
  @$pb.TagNumber(1)
  set manga(ExtensionMangaWatch value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasManga() => $_has(0);
  @$pb.TagNumber(1)
  void clearManga() => $_clearField(1);
  @$pb.TagNumber(1)
  ExtensionMangaWatch ensureManga() => $_ensure(0);

  @$pb.TagNumber(2)
  ExtensionFikushonWatch get fikushon => $_getN(1);
  @$pb.TagNumber(2)
  set fikushon(ExtensionFikushonWatch value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasFikushon() => $_has(1);
  @$pb.TagNumber(2)
  void clearFikushon() => $_clearField(2);
  @$pb.TagNumber(2)
  ExtensionFikushonWatch ensureFikushon() => $_ensure(1);

  @$pb.TagNumber(3)
  ExtensionBangumiWatch get bangumi => $_getN(2);
  @$pb.TagNumber(3)
  set bangumi(ExtensionBangumiWatch value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasBangumi() => $_has(2);
  @$pb.TagNumber(3)
  void clearBangumi() => $_clearField(3);
  @$pb.TagNumber(3)
  ExtensionBangumiWatch ensureBangumi() => $_ensure(2);
}

/// V2
class ExtensionWatch extends $pb.GeneratedMessage {
  factory ExtensionWatch({
    $core.Iterable<ExtensionMirrorGroup>? groups,
    $core.String? defaultGroup,
    $core.int? defaultIndex,
  }) {
    final result = ExtensionWatch._();
    if (groups != null) result.groups.addAll(groups);
    if (defaultGroup != null) result.defaultGroup = defaultGroup;
    if (defaultIndex != null) result.defaultIndex = defaultIndex;
    return result;
  }

  ExtensionWatch._();

  factory ExtensionWatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionWatch()..mergeFromBuffer(data, registry);
  factory ExtensionWatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionWatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionWatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionWatch.$_createMessage)
    ..pPM<ExtensionMirrorGroup>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: ExtensionMirrorGroup.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'defaultGroup')
    ..aI(3, _omitFieldNames ? '' : 'defaultIndex')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionWatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionWatch copyWith(void Function(ExtensionWatch) updates) =>
      super.copyWith((message) => updates(message as ExtensionWatch))
          as ExtensionWatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionWatch() / ExtensionWatch.new instead')
  static ExtensionWatch create() => ExtensionWatch._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionWatch._();
  @$core.override
  ExtensionWatch createEmptyInstance() => ExtensionWatch._();
  @$core.pragma('dart2js:noInline')
  static ExtensionWatch getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionWatch>(
          ExtensionWatch.$_createMessage);
  static ExtensionWatch? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<ExtensionMirrorGroup> get groups => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get defaultGroup => $_getSZ(1);
  @$pb.TagNumber(2)
  set defaultGroup($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDefaultGroup() => $_has(1);
  @$pb.TagNumber(2)
  void clearDefaultGroup() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get defaultIndex => $_getIZ(2);
  @$pb.TagNumber(3)
  set defaultIndex($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDefaultIndex() => $_has(2);
  @$pb.TagNumber(3)
  void clearDefaultIndex() => $_clearField(3);
}

class GithubExtension extends $pb.GeneratedMessage {
  factory GithubExtension({
    $core.String? name,
    $core.String? description,
    $core.String? license,
    $core.String? version,
    $core.String? author,
    $core.String? icon,
    $core.String? type,
    $core.String? lang,
    $core.String? webSite,
    $core.bool? nsfw,
    $core.String? package,
    $core.Iterable<$core.String>? tags,
  }) {
    final result = GithubExtension._();
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (license != null) result.license = license;
    if (version != null) result.version = version;
    if (author != null) result.author = author;
    if (icon != null) result.icon = icon;
    if (type != null) result.type = type;
    if (lang != null) result.lang = lang;
    if (webSite != null) result.webSite = webSite;
    if (nsfw != null) result.nsfw = nsfw;
    if (package != null) result.package = package;
    if (tags != null) result.tags.addAll(tags);
    return result;
  }

  GithubExtension._();

  factory GithubExtension.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GithubExtension()..mergeFromBuffer(data, registry);
  factory GithubExtension.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GithubExtension()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GithubExtension',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: GithubExtension.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'description')
    ..aOS(3, _omitFieldNames ? '' : 'license')
    ..aOS(4, _omitFieldNames ? '' : 'version')
    ..aOS(5, _omitFieldNames ? '' : 'author')
    ..aOS(6, _omitFieldNames ? '' : 'icon')
    ..aOS(7, _omitFieldNames ? '' : 'type')
    ..aOS(8, _omitFieldNames ? '' : 'lang')
    ..aOS(9, _omitFieldNames ? '' : 'webSite', protoName: 'webSite')
    ..aOB(10, _omitFieldNames ? '' : 'nsfw')
    ..aOS(11, _omitFieldNames ? '' : 'package')
    ..pPS(12, _omitFieldNames ? '' : 'tags')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GithubExtension clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GithubExtension copyWith(void Function(GithubExtension) updates) =>
      super.copyWith((message) => updates(message as GithubExtension))
          as GithubExtension;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GithubExtension() / GithubExtension.new instead')
  static GithubExtension create() => GithubExtension._();
  static $pb.GeneratedMessage $_createMessage() => GithubExtension._();
  @$core.override
  GithubExtension createEmptyInstance() => GithubExtension._();
  @$core.pragma('dart2js:noInline')
  static GithubExtension getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GithubExtension>(
          GithubExtension.$_createMessage);
  static GithubExtension? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get description => $_getSZ(1);
  @$pb.TagNumber(2)
  set description($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDescription() => $_has(1);
  @$pb.TagNumber(2)
  void clearDescription() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get license => $_getSZ(2);
  @$pb.TagNumber(3)
  set license($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLicense() => $_has(2);
  @$pb.TagNumber(3)
  void clearLicense() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get version => $_getSZ(3);
  @$pb.TagNumber(4)
  set version($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get author => $_getSZ(4);
  @$pb.TagNumber(5)
  set author($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAuthor() => $_has(4);
  @$pb.TagNumber(5)
  void clearAuthor() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get icon => $_getSZ(5);
  @$pb.TagNumber(6)
  set icon($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasIcon() => $_has(5);
  @$pb.TagNumber(6)
  void clearIcon() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get type => $_getSZ(6);
  @$pb.TagNumber(7)
  set type($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasType() => $_has(6);
  @$pb.TagNumber(7)
  void clearType() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get lang => $_getSZ(7);
  @$pb.TagNumber(8)
  set lang($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLang() => $_has(7);
  @$pb.TagNumber(8)
  void clearLang() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get webSite => $_getSZ(8);
  @$pb.TagNumber(9)
  set webSite($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasWebSite() => $_has(8);
  @$pb.TagNumber(9)
  void clearWebSite() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get nsfw => $_getBF(9);
  @$pb.TagNumber(10)
  set nsfw($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasNsfw() => $_has(9);
  @$pb.TagNumber(10)
  void clearNsfw() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get package => $_getSZ(10);
  @$pb.TagNumber(11)
  set package($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasPackage() => $_has(10);
  @$pb.TagNumber(11)
  void clearPackage() => $_clearField(11);

  @$pb.TagNumber(12)
  $pb.PbList<$core.String> get tags => $_getList(11);
}

class ExtensionRepo extends $pb.GeneratedMessage {
  factory ExtensionRepo({
    $core.Iterable<GithubExtension>? extensions,
    $core.String? name,
    $core.String? url,
  }) {
    final result = ExtensionRepo._();
    if (extensions != null) result.extensions.addAll(extensions);
    if (name != null) result.name = name;
    if (url != null) result.url = url;
    return result;
  }

  ExtensionRepo._();

  factory ExtensionRepo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionRepo()..mergeFromBuffer(data, registry);
  factory ExtensionRepo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionRepo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionRepo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionRepo.$_createMessage)
    ..pPM<GithubExtension>(1, _omitFieldNames ? '' : 'extensions',
        subBuilder: GithubExtension.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionRepo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionRepo copyWith(void Function(ExtensionRepo) updates) =>
      super.copyWith((message) => updates(message as ExtensionRepo))
          as ExtensionRepo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionRepo() / ExtensionRepo.new instead')
  static ExtensionRepo create() => ExtensionRepo._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionRepo._();
  @$core.override
  ExtensionRepo createEmptyInstance() => ExtensionRepo._();
  @$core.pragma('dart2js:noInline')
  static ExtensionRepo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionRepo>(
          ExtensionRepo.$_createMessage);
  static ExtensionRepo? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<GithubExtension> get extensions => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get url => $_getSZ(2);
  @$pb.TagNumber(3)
  set url($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUrl() => $_has(2);
  @$pb.TagNumber(3)
  void clearUrl() => $_clearField(3);
}

class RepoConfig extends $pb.GeneratedMessage {
  factory RepoConfig({
    $core.String? link,
    $core.String? name,
    $core.int? id,
  }) {
    final result = RepoConfig._();
    if (link != null) result.link = link;
    if (name != null) result.name = name;
    if (id != null) result.id = id;
    return result;
  }

  RepoConfig._();

  factory RepoConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RepoConfig()..mergeFromBuffer(data, registry);
  factory RepoConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RepoConfig()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RepoConfig',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: RepoConfig.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'link')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aI(3, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RepoConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RepoConfig copyWith(void Function(RepoConfig) updates) =>
      super.copyWith((message) => updates(message as RepoConfig)) as RepoConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RepoConfig() / RepoConfig.new instead')
  static RepoConfig create() => RepoConfig._();
  static $pb.GeneratedMessage $_createMessage() => RepoConfig._();
  @$core.override
  RepoConfig createEmptyInstance() => RepoConfig._();
  @$core.pragma('dart2js:noInline')
  static RepoConfig getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RepoConfig>(RepoConfig.$_createMessage);
  static RepoConfig? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get link => $_getSZ(0);
  @$pb.TagNumber(1)
  set link($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLink() => $_has(0);
  @$pb.TagNumber(1)
  void clearLink() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get id => $_getIZ(2);
  @$pb.TagNumber(3)
  set id($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasId() => $_has(2);
  @$pb.TagNumber(3)
  void clearId() => $_clearField(3);
}

class ExtensionSetting extends $pb.GeneratedMessage {
  factory ExtensionSetting({
    $core.int? id,
    $core.String? package,
    $core.String? title,
    $core.String? key,
    $core.String? value,
    $core.String? defaultValue,
    ExtensionSettingType? type,
    $core.String? description,
    $core.String? options,
  }) {
    final result = ExtensionSetting._();
    if (id != null) result.id = id;
    if (package != null) result.package = package;
    if (title != null) result.title = title;
    if (key != null) result.key = key;
    if (value != null) result.value = value;
    if (defaultValue != null) result.defaultValue = defaultValue;
    if (type != null) result.type = type;
    if (description != null) result.description = description;
    if (options != null) result.options = options;
    return result;
  }

  ExtensionSetting._();

  factory ExtensionSetting.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionSetting()..mergeFromBuffer(data, registry);
  factory ExtensionSetting.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExtensionSetting()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExtensionSetting',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'miru'),
      createEmptyInstance: ExtensionSetting.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'package')
    ..aOS(3, _omitFieldNames ? '' : 'title')
    ..aOS(4, _omitFieldNames ? '' : 'key')
    ..aOS(5, _omitFieldNames ? '' : 'value')
    ..aOS(6, _omitFieldNames ? '' : 'defaultValue', protoName: 'defaultValue')
    ..aE<ExtensionSettingType>(7, _omitFieldNames ? '' : 'type',
        enumValues: ExtensionSettingType.values)
    ..aOS(8, _omitFieldNames ? '' : 'description')
    ..aOS(9, _omitFieldNames ? '' : 'options')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionSetting clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExtensionSetting copyWith(void Function(ExtensionSetting) updates) =>
      super.copyWith((message) => updates(message as ExtensionSetting))
          as ExtensionSetting;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExtensionSetting() / ExtensionSetting.new instead')
  static ExtensionSetting create() => ExtensionSetting._();
  static $pb.GeneratedMessage $_createMessage() => ExtensionSetting._();
  @$core.override
  ExtensionSetting createEmptyInstance() => ExtensionSetting._();
  @$core.pragma('dart2js:noInline')
  static ExtensionSetting getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExtensionSetting>(
          ExtensionSetting.$_createMessage);
  static ExtensionSetting? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get id => $_getIZ(0);
  @$pb.TagNumber(1)
  set id($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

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

  @$pb.TagNumber(4)
  $core.String get key => $_getSZ(3);
  @$pb.TagNumber(4)
  set key($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get value => $_getSZ(4);
  @$pb.TagNumber(5)
  set value($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasValue() => $_has(4);
  @$pb.TagNumber(5)
  void clearValue() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get defaultValue => $_getSZ(5);
  @$pb.TagNumber(6)
  set defaultValue($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDefaultValue() => $_has(5);
  @$pb.TagNumber(6)
  void clearDefaultValue() => $_clearField(6);

  @$pb.TagNumber(7)
  ExtensionSettingType get type => $_getN(6);
  @$pb.TagNumber(7)
  set type(ExtensionSettingType value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasType() => $_has(6);
  @$pb.TagNumber(7)
  void clearType() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get description => $_getSZ(7);
  @$pb.TagNumber(8)
  set description($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDescription() => $_has(7);
  @$pb.TagNumber(8)
  void clearDescription() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get options => $_getSZ(8);
  @$pb.TagNumber(9)
  set options($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasOptions() => $_has(8);
  @$pb.TagNumber(9)
  void clearOptions() => $_clearField(9);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
