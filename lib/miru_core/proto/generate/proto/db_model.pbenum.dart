// This is a generated file - do not edit.
//
// Generated from proto/db_model.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

/// Tracking services. A new one: a value here and in ent/schema/tracker.go,
/// named alike.
class TrackerProvider extends $pb.ProtobufEnum {
  static const TrackerProvider TRACKER_PROVIDER_UNSPECIFIED = TrackerProvider._(
      0, _omitEnumNames ? '' : 'TRACKER_PROVIDER_UNSPECIFIED');
  static const TrackerProvider TRACKER_PROVIDER_ANILIST =
      TrackerProvider._(1, _omitEnumNames ? '' : 'TRACKER_PROVIDER_ANILIST');
  static const TrackerProvider TRACKER_PROVIDER_TMDB =
      TrackerProvider._(2, _omitEnumNames ? '' : 'TRACKER_PROVIDER_TMDB');

  static const $core.List<TrackerProvider> values = <TrackerProvider>[
    TRACKER_PROVIDER_UNSPECIFIED,
    TRACKER_PROVIDER_ANILIST,
    TRACKER_PROVIDER_TMDB,
  ];

  static final $core.List<TrackerProvider?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static TrackerProvider? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TrackerProvider._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
