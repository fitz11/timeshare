// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'google_calendar_link.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GoogleCalendarLink {

/// Timeshare calendar id being mirrored.
 String get calendarId;/// Google Calendar id (`...@group.calendar.google.com`), or null while the
/// mirror is still [MirrorStatus.pending].
 String? get googleCalendarId; MirrorStatus get status;/// When the last successful reconcile finished.
 DateTime? get lastSyncedAt;/// User-facing message from the last failed reconcile.
 String? get lastError;
/// Create a copy of GoogleCalendarLink
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoogleCalendarLinkCopyWith<GoogleCalendarLink> get copyWith => _$GoogleCalendarLinkCopyWithImpl<GoogleCalendarLink>(this as GoogleCalendarLink, _$identity);

  /// Serializes this GoogleCalendarLink to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GoogleCalendarLink;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoogleCalendarLink&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.googleCalendarId, _this.googleCalendarId) || other.googleCalendarId == _this.googleCalendarId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.lastSyncedAt, _this.lastSyncedAt) || other.lastSyncedAt == _this.lastSyncedAt)&&(identical(other.lastError, _this.lastError) || other.lastError == _this.lastError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GoogleCalendarLink;
  return Object.hash(runtimeType,_this.calendarId,_this.googleCalendarId,_this.status,_this.lastSyncedAt,_this.lastError);
}

@override
String toString() {
  final _this = this as GoogleCalendarLink;
  return 'GoogleCalendarLink(calendarId: ${_this.calendarId}, googleCalendarId: ${_this.googleCalendarId}, status: ${_this.status}, lastSyncedAt: ${_this.lastSyncedAt}, lastError: ${_this.lastError})';
}


}

/// @nodoc
abstract mixin class $GoogleCalendarLinkCopyWith<$Res>  {
  factory $GoogleCalendarLinkCopyWith(GoogleCalendarLink value, $Res Function(GoogleCalendarLink) _then) = _$GoogleCalendarLinkCopyWithImpl;
@useResult
$Res call({
 String calendarId, String? googleCalendarId, MirrorStatus status, DateTime? lastSyncedAt, String? lastError
});




}
/// @nodoc
class _$GoogleCalendarLinkCopyWithImpl<$Res>
    implements $GoogleCalendarLinkCopyWith<$Res> {
  _$GoogleCalendarLinkCopyWithImpl(this._self, this._then);

  final GoogleCalendarLink _self;
  final $Res Function(GoogleCalendarLink) _then;

/// Create a copy of GoogleCalendarLink
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? calendarId = null,Object? googleCalendarId = freezed,Object? status = null,Object? lastSyncedAt = freezed,Object? lastError = freezed,}) {
  return _then(GoogleCalendarLink(
calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,googleCalendarId: freezed == googleCalendarId ? _self.googleCalendarId : googleCalendarId // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MirrorStatus,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GoogleCalendarLink].
extension GoogleCalendarLinkPatterns on GoogleCalendarLink {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoogleCalendarLink value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoogleCalendarLink() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoogleCalendarLink value)  $default,){
final _that = this;
switch (_that) {
case _GoogleCalendarLink():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoogleCalendarLink value)?  $default,){
final _that = this;
switch (_that) {
case _GoogleCalendarLink() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String calendarId,  String? googleCalendarId,  MirrorStatus status,  DateTime? lastSyncedAt,  String? lastError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoogleCalendarLink() when $default != null:
return $default(_that.calendarId,_that.googleCalendarId,_that.status,_that.lastSyncedAt,_that.lastError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String calendarId,  String? googleCalendarId,  MirrorStatus status,  DateTime? lastSyncedAt,  String? lastError)  $default,) {final _that = this;
switch (_that) {
case _GoogleCalendarLink():
return $default(_that.calendarId,_that.googleCalendarId,_that.status,_that.lastSyncedAt,_that.lastError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String calendarId,  String? googleCalendarId,  MirrorStatus status,  DateTime? lastSyncedAt,  String? lastError)?  $default,) {final _that = this;
switch (_that) {
case _GoogleCalendarLink() when $default != null:
return $default(_that.calendarId,_that.googleCalendarId,_that.status,_that.lastSyncedAt,_that.lastError);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GoogleCalendarLink implements GoogleCalendarLink {
  const _GoogleCalendarLink({required this.calendarId, this.googleCalendarId, this.status = MirrorStatus.pending, this.lastSyncedAt, this.lastError});
  factory _GoogleCalendarLink.fromJson(Map<String, dynamic> json) => _$GoogleCalendarLinkFromJson(json);

/// Timeshare calendar id being mirrored.
@override final  String calendarId;
/// Google Calendar id (`...@group.calendar.google.com`), or null while the
/// mirror is still [MirrorStatus.pending].
@override final  String? googleCalendarId;
@override@JsonKey() final  MirrorStatus status;
/// When the last successful reconcile finished.
@override final  DateTime? lastSyncedAt;
/// User-facing message from the last failed reconcile.
@override final  String? lastError;

/// Create a copy of GoogleCalendarLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoogleCalendarLinkCopyWith<_GoogleCalendarLink> get copyWith => __$GoogleCalendarLinkCopyWithImpl<_GoogleCalendarLink>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GoogleCalendarLinkToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoogleCalendarLink&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.googleCalendarId, googleCalendarId) || other.googleCalendarId == googleCalendarId)&&(identical(other.status, status) || other.status == status)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt)&&(identical(other.lastError, lastError) || other.lastError == lastError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,calendarId,googleCalendarId,status,lastSyncedAt,lastError);
}

@override
String toString() {
    return 'GoogleCalendarLink(calendarId: $calendarId, googleCalendarId: $googleCalendarId, status: $status, lastSyncedAt: $lastSyncedAt, lastError: $lastError)';
}


}

/// @nodoc
abstract mixin class _$GoogleCalendarLinkCopyWith<$Res> implements $GoogleCalendarLinkCopyWith<$Res> {
  factory _$GoogleCalendarLinkCopyWith(_GoogleCalendarLink value, $Res Function(_GoogleCalendarLink) _then) = __$GoogleCalendarLinkCopyWithImpl;
@override @useResult
$Res call({
 String calendarId, String? googleCalendarId, MirrorStatus status, DateTime? lastSyncedAt, String? lastError
});




}
/// @nodoc
class __$GoogleCalendarLinkCopyWithImpl<$Res>
    implements _$GoogleCalendarLinkCopyWith<$Res> {
  __$GoogleCalendarLinkCopyWithImpl(this._self, this._then);

  final _GoogleCalendarLink _self;
  final $Res Function(_GoogleCalendarLink) _then;

/// Create a copy of GoogleCalendarLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? calendarId = null,Object? googleCalendarId = freezed,Object? status = null,Object? lastSyncedAt = freezed,Object? lastError = freezed,}) {
  return _then(_GoogleCalendarLink(
calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,googleCalendarId: freezed == googleCalendarId ? _self.googleCalendarId : googleCalendarId // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MirrorStatus,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
