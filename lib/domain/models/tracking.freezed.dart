// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tracking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DomainTrackingAccount {

 int get id; String get name; String? get avatar;/// What its requests must carry, for trackers the core doesn't sign.
 String? get session;
/// Create a copy of DomainTrackingAccount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DomainTrackingAccountCopyWith<DomainTrackingAccount> get copyWith => _$DomainTrackingAccountCopyWithImpl<DomainTrackingAccount>(this as DomainTrackingAccount, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DomainTrackingAccount;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DomainTrackingAccount&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.session, _this.session) || other.session == _this.session));
}


@override
int get hashCode {
  final _this = this as DomainTrackingAccount;
  return Object.hash(runtimeType,_this.id,_this.name,_this.avatar,_this.session);
}

@override
String toString() {
  final _this = this as DomainTrackingAccount;
  return 'DomainTrackingAccount(id: ${_this.id}, name: ${_this.name}, avatar: ${_this.avatar}, session: ${_this.session})';
}


}

/// @nodoc
abstract mixin class $DomainTrackingAccountCopyWith<$Res>  {
  factory $DomainTrackingAccountCopyWith(DomainTrackingAccount value, $Res Function(DomainTrackingAccount) _then) = _$DomainTrackingAccountCopyWithImpl;
@useResult
$Res call({
 int id, String name, String? avatar, String? session
});




}
/// @nodoc
class _$DomainTrackingAccountCopyWithImpl<$Res>
    implements $DomainTrackingAccountCopyWith<$Res> {
  _$DomainTrackingAccountCopyWithImpl(this._self, this._then);

  final DomainTrackingAccount _self;
  final $Res Function(DomainTrackingAccount) _then;

/// Create a copy of DomainTrackingAccount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? avatar = freezed,Object? session = freezed,}) {
  return _then(DomainTrackingAccount(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DomainTrackingAccount].
extension DomainTrackingAccountPatterns on DomainTrackingAccount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DomainTrackingAccount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DomainTrackingAccount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DomainTrackingAccount value)  $default,){
final _that = this;
switch (_that) {
case _DomainTrackingAccount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DomainTrackingAccount value)?  $default,){
final _that = this;
switch (_that) {
case _DomainTrackingAccount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String? avatar,  String? session)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DomainTrackingAccount() when $default != null:
return $default(_that.id,_that.name,_that.avatar,_that.session);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String? avatar,  String? session)  $default,) {final _that = this;
switch (_that) {
case _DomainTrackingAccount():
return $default(_that.id,_that.name,_that.avatar,_that.session);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String? avatar,  String? session)?  $default,) {final _that = this;
switch (_that) {
case _DomainTrackingAccount() when $default != null:
return $default(_that.id,_that.name,_that.avatar,_that.session);case _:
  return null;

}
}

}

/// @nodoc


class _DomainTrackingAccount implements DomainTrackingAccount {
  const _DomainTrackingAccount({required this.id, required this.name, this.avatar, this.session});
  

@override final  int id;
@override final  String name;
@override final  String? avatar;
/// What its requests must carry, for trackers the core doesn't sign.
@override final  String? session;

/// Create a copy of DomainTrackingAccount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DomainTrackingAccountCopyWith<_DomainTrackingAccount> get copyWith => __$DomainTrackingAccountCopyWithImpl<_DomainTrackingAccount>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DomainTrackingAccount&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.session, session) || other.session == session));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,avatar,session);
}

@override
String toString() {
    return 'DomainTrackingAccount(id: $id, name: $name, avatar: $avatar, session: $session)';
}


}

/// @nodoc
abstract mixin class _$DomainTrackingAccountCopyWith<$Res> implements $DomainTrackingAccountCopyWith<$Res> {
  factory _$DomainTrackingAccountCopyWith(_DomainTrackingAccount value, $Res Function(_DomainTrackingAccount) _then) = __$DomainTrackingAccountCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String? avatar, String? session
});




}
/// @nodoc
class __$DomainTrackingAccountCopyWithImpl<$Res>
    implements _$DomainTrackingAccountCopyWith<$Res> {
  __$DomainTrackingAccountCopyWithImpl(this._self, this._then);

  final _DomainTrackingAccount _self;
  final $Res Function(_DomainTrackingAccount) _then;

/// Create a copy of DomainTrackingAccount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? avatar = freezed,Object? session = freezed,}) {
  return _then(_DomainTrackingAccount(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$DomainTrackingEntry {

 TrackingMedia get media; int get mediaId; String get title;/// Its names in other languages, for search.
 List<String> get otherTitles; String? get cover;/// Episodes / chapters done; null = the tracker doesn't count.
 int? get progress;/// Null while the series runs.
 int? get total;/// The user's own; null = not scored.
 double? get score;
/// Create a copy of DomainTrackingEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DomainTrackingEntryCopyWith<DomainTrackingEntry> get copyWith => _$DomainTrackingEntryCopyWithImpl<DomainTrackingEntry>(this as DomainTrackingEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DomainTrackingEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DomainTrackingEntry&&(identical(other.media, _this.media) || other.media == _this.media)&&(identical(other.mediaId, _this.mediaId) || other.mediaId == _this.mediaId)&&(identical(other.title, _this.title) || other.title == _this.title)&&const DeepCollectionEquality().equals(other.otherTitles, _this.otherTitles)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.progress, _this.progress) || other.progress == _this.progress)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.score, _this.score) || other.score == _this.score));
}


@override
int get hashCode {
  final _this = this as DomainTrackingEntry;
  return Object.hash(runtimeType,_this.media,_this.mediaId,_this.title,const DeepCollectionEquality().hash(_this.otherTitles),_this.cover,_this.progress,_this.total,_this.score);
}

@override
String toString() {
  final _this = this as DomainTrackingEntry;
  return 'DomainTrackingEntry(media: ${_this.media}, mediaId: ${_this.mediaId}, title: ${_this.title}, otherTitles: ${_this.otherTitles}, cover: ${_this.cover}, progress: ${_this.progress}, total: ${_this.total}, score: ${_this.score})';
}


}

/// @nodoc
abstract mixin class $DomainTrackingEntryCopyWith<$Res>  {
  factory $DomainTrackingEntryCopyWith(DomainTrackingEntry value, $Res Function(DomainTrackingEntry) _then) = _$DomainTrackingEntryCopyWithImpl;
@useResult
$Res call({
 TrackingMedia media, int mediaId, String title, List<String> otherTitles, String? cover, int? progress, int? total, double? score
});




}
/// @nodoc
class _$DomainTrackingEntryCopyWithImpl<$Res>
    implements $DomainTrackingEntryCopyWith<$Res> {
  _$DomainTrackingEntryCopyWithImpl(this._self, this._then);

  final DomainTrackingEntry _self;
  final $Res Function(DomainTrackingEntry) _then;

/// Create a copy of DomainTrackingEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? media = null,Object? mediaId = null,Object? title = null,Object? otherTitles = null,Object? cover = freezed,Object? progress = freezed,Object? total = freezed,Object? score = freezed,}) {
  return _then(DomainTrackingEntry(
media: null == media ? _self.media : media // ignore: cast_nullable_to_non_nullable
as TrackingMedia,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,otherTitles: null == otherTitles ? _self.otherTitles : otherTitles // ignore: cast_nullable_to_non_nullable
as List<String>,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,progress: freezed == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as int?,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [DomainTrackingEntry].
extension DomainTrackingEntryPatterns on DomainTrackingEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DomainTrackingEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DomainTrackingEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DomainTrackingEntry value)  $default,){
final _that = this;
switch (_that) {
case _DomainTrackingEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DomainTrackingEntry value)?  $default,){
final _that = this;
switch (_that) {
case _DomainTrackingEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TrackingMedia media,  int mediaId,  String title,  List<String> otherTitles,  String? cover,  int? progress,  int? total,  double? score)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DomainTrackingEntry() when $default != null:
return $default(_that.media,_that.mediaId,_that.title,_that.otherTitles,_that.cover,_that.progress,_that.total,_that.score);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TrackingMedia media,  int mediaId,  String title,  List<String> otherTitles,  String? cover,  int? progress,  int? total,  double? score)  $default,) {final _that = this;
switch (_that) {
case _DomainTrackingEntry():
return $default(_that.media,_that.mediaId,_that.title,_that.otherTitles,_that.cover,_that.progress,_that.total,_that.score);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TrackingMedia media,  int mediaId,  String title,  List<String> otherTitles,  String? cover,  int? progress,  int? total,  double? score)?  $default,) {final _that = this;
switch (_that) {
case _DomainTrackingEntry() when $default != null:
return $default(_that.media,_that.mediaId,_that.title,_that.otherTitles,_that.cover,_that.progress,_that.total,_that.score);case _:
  return null;

}
}

}

/// @nodoc


class _DomainTrackingEntry implements DomainTrackingEntry {
  const _DomainTrackingEntry({required this.media, required this.mediaId, required this.title,  List<String> otherTitles = const [], this.cover, this.progress, this.total, this.score}): _otherTitles = otherTitles;
  

@override final  TrackingMedia media;
@override final  int mediaId;
@override final  String title;
/// Its names in other languages, for search.
 final  List<String> _otherTitles;
/// Its names in other languages, for search.
@override@JsonKey() List<String> get otherTitles {
  if (_otherTitles is EqualUnmodifiableListView) return _otherTitles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_otherTitles);
}

@override final  String? cover;
/// Episodes / chapters done; null = the tracker doesn't count.
@override final  int? progress;
/// Null while the series runs.
@override final  int? total;
/// The user's own; null = not scored.
@override final  double? score;

/// Create a copy of DomainTrackingEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DomainTrackingEntryCopyWith<_DomainTrackingEntry> get copyWith => __$DomainTrackingEntryCopyWithImpl<_DomainTrackingEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DomainTrackingEntry&&(identical(other.media, media) || other.media == media)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId)&&(identical(other.title, title) || other.title == title)&&const DeepCollectionEquality().equals(other.otherTitles, _otherTitles)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.progress, progress) || other.progress == progress)&&(identical(other.total, total) || other.total == total)&&(identical(other.score, score) || other.score == score));
}


@override
int get hashCode {
    return Object.hash(runtimeType,media,mediaId,title,const DeepCollectionEquality().hash(_otherTitles),cover,progress,total,score);
}

@override
String toString() {
    return 'DomainTrackingEntry(media: $media, mediaId: $mediaId, title: $title, otherTitles: $otherTitles, cover: $cover, progress: $progress, total: $total, score: $score)';
}


}

/// @nodoc
abstract mixin class _$DomainTrackingEntryCopyWith<$Res> implements $DomainTrackingEntryCopyWith<$Res> {
  factory _$DomainTrackingEntryCopyWith(_DomainTrackingEntry value, $Res Function(_DomainTrackingEntry) _then) = __$DomainTrackingEntryCopyWithImpl;
@override @useResult
$Res call({
 TrackingMedia media, int mediaId, String title, List<String> otherTitles, String? cover, int? progress, int? total, double? score
});




}
/// @nodoc
class __$DomainTrackingEntryCopyWithImpl<$Res>
    implements _$DomainTrackingEntryCopyWith<$Res> {
  __$DomainTrackingEntryCopyWithImpl(this._self, this._then);

  final _DomainTrackingEntry _self;
  final $Res Function(_DomainTrackingEntry) _then;

/// Create a copy of DomainTrackingEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? media = null,Object? mediaId = null,Object? title = null,Object? otherTitles = null,Object? cover = freezed,Object? progress = freezed,Object? total = freezed,Object? score = freezed,}) {
  return _then(_DomainTrackingEntry(
media: null == media ? _self.media : media // ignore: cast_nullable_to_non_nullable
as TrackingMedia,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,otherTitles: null == otherTitles ? _self._otherTitles : otherTitles // ignore: cast_nullable_to_non_nullable
as List<String>,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,progress: freezed == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as int?,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

// dart format on
