// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mirror_sync_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MirrorSyncResult {

 String get calendarId; int get created; int get updated; int get deleted; int get unchanged;
/// Create a copy of MirrorSyncResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MirrorSyncResultCopyWith<MirrorSyncResult> get copyWith => _$MirrorSyncResultCopyWithImpl<MirrorSyncResult>(this as MirrorSyncResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MirrorSyncResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MirrorSyncResult&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.created, _this.created) || other.created == _this.created)&&(identical(other.updated, _this.updated) || other.updated == _this.updated)&&(identical(other.deleted, _this.deleted) || other.deleted == _this.deleted)&&(identical(other.unchanged, _this.unchanged) || other.unchanged == _this.unchanged));
}


@override
int get hashCode {
  final _this = this as MirrorSyncResult;
  return Object.hash(runtimeType,_this.calendarId,_this.created,_this.updated,_this.deleted,_this.unchanged);
}

@override
String toString() {
  final _this = this as MirrorSyncResult;
  return 'MirrorSyncResult(calendarId: ${_this.calendarId}, created: ${_this.created}, updated: ${_this.updated}, deleted: ${_this.deleted}, unchanged: ${_this.unchanged})';
}


}

/// @nodoc
abstract mixin class $MirrorSyncResultCopyWith<$Res>  {
  factory $MirrorSyncResultCopyWith(MirrorSyncResult value, $Res Function(MirrorSyncResult) _then) = _$MirrorSyncResultCopyWithImpl;
@useResult
$Res call({
 String calendarId, int created, int updated, int deleted, int unchanged
});




}
/// @nodoc
class _$MirrorSyncResultCopyWithImpl<$Res>
    implements $MirrorSyncResultCopyWith<$Res> {
  _$MirrorSyncResultCopyWithImpl(this._self, this._then);

  final MirrorSyncResult _self;
  final $Res Function(MirrorSyncResult) _then;

/// Create a copy of MirrorSyncResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? calendarId = null,Object? created = null,Object? updated = null,Object? deleted = null,Object? unchanged = null,}) {
  return _then(MirrorSyncResult(
calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,created: null == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as int,updated: null == updated ? _self.updated : updated // ignore: cast_nullable_to_non_nullable
as int,deleted: null == deleted ? _self.deleted : deleted // ignore: cast_nullable_to_non_nullable
as int,unchanged: null == unchanged ? _self.unchanged : unchanged // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MirrorSyncResult].
extension MirrorSyncResultPatterns on MirrorSyncResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MirrorSyncResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MirrorSyncResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MirrorSyncResult value)  $default,){
final _that = this;
switch (_that) {
case _MirrorSyncResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MirrorSyncResult value)?  $default,){
final _that = this;
switch (_that) {
case _MirrorSyncResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String calendarId,  int created,  int updated,  int deleted,  int unchanged)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MirrorSyncResult() when $default != null:
return $default(_that.calendarId,_that.created,_that.updated,_that.deleted,_that.unchanged);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String calendarId,  int created,  int updated,  int deleted,  int unchanged)  $default,) {final _that = this;
switch (_that) {
case _MirrorSyncResult():
return $default(_that.calendarId,_that.created,_that.updated,_that.deleted,_that.unchanged);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String calendarId,  int created,  int updated,  int deleted,  int unchanged)?  $default,) {final _that = this;
switch (_that) {
case _MirrorSyncResult() when $default != null:
return $default(_that.calendarId,_that.created,_that.updated,_that.deleted,_that.unchanged);case _:
  return null;

}
}

}

/// @nodoc


class _MirrorSyncResult implements MirrorSyncResult {
  const _MirrorSyncResult({required this.calendarId, this.created = 0, this.updated = 0, this.deleted = 0, this.unchanged = 0});
  

@override final  String calendarId;
@override@JsonKey() final  int created;
@override@JsonKey() final  int updated;
@override@JsonKey() final  int deleted;
@override@JsonKey() final  int unchanged;

/// Create a copy of MirrorSyncResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MirrorSyncResultCopyWith<_MirrorSyncResult> get copyWith => __$MirrorSyncResultCopyWithImpl<_MirrorSyncResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MirrorSyncResult&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.created, created) || other.created == created)&&(identical(other.updated, updated) || other.updated == updated)&&(identical(other.deleted, deleted) || other.deleted == deleted)&&(identical(other.unchanged, unchanged) || other.unchanged == unchanged));
}


@override
int get hashCode {
    return Object.hash(runtimeType,calendarId,created,updated,deleted,unchanged);
}

@override
String toString() {
    return 'MirrorSyncResult(calendarId: $calendarId, created: $created, updated: $updated, deleted: $deleted, unchanged: $unchanged)';
}


}

/// @nodoc
abstract mixin class _$MirrorSyncResultCopyWith<$Res> implements $MirrorSyncResultCopyWith<$Res> {
  factory _$MirrorSyncResultCopyWith(_MirrorSyncResult value, $Res Function(_MirrorSyncResult) _then) = __$MirrorSyncResultCopyWithImpl;
@override @useResult
$Res call({
 String calendarId, int created, int updated, int deleted, int unchanged
});




}
/// @nodoc
class __$MirrorSyncResultCopyWithImpl<$Res>
    implements _$MirrorSyncResultCopyWith<$Res> {
  __$MirrorSyncResultCopyWithImpl(this._self, this._then);

  final _MirrorSyncResult _self;
  final $Res Function(_MirrorSyncResult) _then;

/// Create a copy of MirrorSyncResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? calendarId = null,Object? created = null,Object? updated = null,Object? deleted = null,Object? unchanged = null,}) {
  return _then(_MirrorSyncResult(
calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,created: null == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as int,updated: null == updated ? _self.updated : updated // ignore: cast_nullable_to_non_nullable
as int,deleted: null == deleted ? _self.deleted : deleted // ignore: cast_nullable_to_non_nullable
as int,unchanged: null == unchanged ? _self.unchanged : unchanged // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
