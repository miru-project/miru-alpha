// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tracking_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TrackingFilter {

 Tracker get tracker;/// Last kind looked at, by tracker id.
 Map<String, TrackingMedia> get picked;/// Null = every list.
 TrackingList? get list; String get query;
/// Create a copy of TrackingFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrackingFilterCopyWith<TrackingFilter> get copyWith => _$TrackingFilterCopyWithImpl<TrackingFilter>(this as TrackingFilter, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TrackingFilter;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TrackingFilter&&(identical(other.tracker, _this.tracker) || other.tracker == _this.tracker)&&const DeepCollectionEquality().equals(other.picked, _this.picked)&&(identical(other.list, _this.list) || other.list == _this.list)&&(identical(other.query, _this.query) || other.query == _this.query));
}


@override
int get hashCode {
  final _this = this as TrackingFilter;
  return Object.hash(runtimeType,_this.tracker,const DeepCollectionEquality().hash(_this.picked),_this.list,_this.query);
}

@override
String toString() {
  final _this = this as TrackingFilter;
  return 'TrackingFilter(tracker: ${_this.tracker}, picked: ${_this.picked}, list: ${_this.list}, query: ${_this.query})';
}


}

/// @nodoc
abstract mixin class $TrackingFilterCopyWith<$Res>  {
  factory $TrackingFilterCopyWith(TrackingFilter value, $Res Function(TrackingFilter) _then) = _$TrackingFilterCopyWithImpl;
@useResult
$Res call({
 Tracker tracker, Map<String, TrackingMedia> picked, TrackingList? list, String query
});




}
/// @nodoc
class _$TrackingFilterCopyWithImpl<$Res>
    implements $TrackingFilterCopyWith<$Res> {
  _$TrackingFilterCopyWithImpl(this._self, this._then);

  final TrackingFilter _self;
  final $Res Function(TrackingFilter) _then;

/// Create a copy of TrackingFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tracker = null,Object? picked = null,Object? list = freezed,Object? query = null,}) {
  return _then(TrackingFilter(
tracker: null == tracker ? _self.tracker : tracker // ignore: cast_nullable_to_non_nullable
as Tracker,picked: null == picked ? _self.picked : picked // ignore: cast_nullable_to_non_nullable
as Map<String, TrackingMedia>,list: freezed == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as TrackingList?,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [TrackingFilter].
extension TrackingFilterPatterns on TrackingFilter {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TrackingFilter value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TrackingFilter() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TrackingFilter value)  $default,){
final _that = this;
switch (_that) {
case _TrackingFilter():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TrackingFilter value)?  $default,){
final _that = this;
switch (_that) {
case _TrackingFilter() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Tracker tracker,  Map<String, TrackingMedia> picked,  TrackingList? list,  String query)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TrackingFilter() when $default != null:
return $default(_that.tracker,_that.picked,_that.list,_that.query);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Tracker tracker,  Map<String, TrackingMedia> picked,  TrackingList? list,  String query)  $default,) {final _that = this;
switch (_that) {
case _TrackingFilter():
return $default(_that.tracker,_that.picked,_that.list,_that.query);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Tracker tracker,  Map<String, TrackingMedia> picked,  TrackingList? list,  String query)?  $default,) {final _that = this;
switch (_that) {
case _TrackingFilter() when $default != null:
return $default(_that.tracker,_that.picked,_that.list,_that.query);case _:
  return null;

}
}

}

/// @nodoc


class _TrackingFilter extends TrackingFilter {
  const _TrackingFilter({required this.tracker,  Map<String, TrackingMedia> picked = const {}, this.list, this.query = ''}): _picked = picked,super._();
  

@override final  Tracker tracker;
/// Last kind looked at, by tracker id.
 final  Map<String, TrackingMedia> _picked;
/// Last kind looked at, by tracker id.
@override@JsonKey() Map<String, TrackingMedia> get picked {
  if (_picked is EqualUnmodifiableMapView) return _picked;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_picked);
}

/// Null = every list.
@override final  TrackingList? list;
@override@JsonKey() final  String query;

/// Create a copy of TrackingFilter
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrackingFilterCopyWith<_TrackingFilter> get copyWith => __$TrackingFilterCopyWithImpl<_TrackingFilter>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TrackingFilter&&(identical(other.tracker, tracker) || other.tracker == tracker)&&const DeepCollectionEquality().equals(other.picked, _picked)&&(identical(other.list, list) || other.list == list)&&(identical(other.query, query) || other.query == query));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tracker,const DeepCollectionEquality().hash(_picked),list,query);
}

@override
String toString() {
    return 'TrackingFilter(tracker: $tracker, picked: $picked, list: $list, query: $query)';
}


}

/// @nodoc
abstract mixin class _$TrackingFilterCopyWith<$Res> implements $TrackingFilterCopyWith<$Res> {
  factory _$TrackingFilterCopyWith(_TrackingFilter value, $Res Function(_TrackingFilter) _then) = __$TrackingFilterCopyWithImpl;
@override @useResult
$Res call({
 Tracker tracker, Map<String, TrackingMedia> picked, TrackingList? list, String query
});




}
/// @nodoc
class __$TrackingFilterCopyWithImpl<$Res>
    implements _$TrackingFilterCopyWith<$Res> {
  __$TrackingFilterCopyWithImpl(this._self, this._then);

  final _TrackingFilter _self;
  final $Res Function(_TrackingFilter) _then;

/// Create a copy of TrackingFilter
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tracker = null,Object? picked = null,Object? list = freezed,Object? query = null,}) {
  return _then(_TrackingFilter(
tracker: null == tracker ? _self.tracker : tracker // ignore: cast_nullable_to_non_nullable
as Tracker,picked: null == picked ? _self._picked : picked // ignore: cast_nullable_to_non_nullable
as Map<String, TrackingMedia>,list: freezed == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as TrackingList?,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
