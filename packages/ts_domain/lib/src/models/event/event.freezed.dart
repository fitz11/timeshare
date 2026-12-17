// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Event {

 String get id; String get name; DateTime get time;/// How long the event lasts. Defaults to
/// [DurationConstants.defaultEventDuration], which is also what events
/// created before durations existed deserialise to, since the API omits the
/// field for them.
@DurationConverter()@JsonKey(name: 'durationMinutes') Duration get duration;/// IANA name of the zone this event was authored in, e.g.
/// `America/New_York`.
///
/// Null means "inherit the user's default zone" — the state for every event
/// created before this field existed. Resolve it with
/// [EventX.resolvedTimeZone] rather than reading it directly.
///
/// [time] remains the absolute instant; this records how to *read* it, so
/// daylight saving is applied correctly for the event's own date.
 String? get timeZone;/// Whether this is an all-day event: a calendar date rather than an instant.
///
/// An all-day event is *floating* — Christmas is Dec 25 wherever you are —
/// so [time] holds midnight UTC of its first date and [duration] a whole
/// number of days, and neither is read through [timeZone]. Every viewer
/// therefore sees the same dates, which is also how Google Calendar models
/// all-day events (`start.date`). Build the stored values with
/// [AllDayDates] rather than by hand; the backend rejects an
/// all-day event that is not midnight UTC or not whole days.
 bool get allDay; List<String> get attendees;@ColorConverter() Color get color;@ShapeConverter() EventShape get shape; EventRecurrence get recurrence; DateTime? get recurrenceEndDate;@JsonKey(includeToJson: false) String? get calendarId; int get version;
/// Create a copy of Event
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EventCopyWith<Event> get copyWith => _$EventCopyWithImpl<Event>(this as Event, _$identity);

  /// Serializes this Event to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Event;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Event&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.time, _this.time) || other.time == _this.time)&&(identical(other.duration, _this.duration) || other.duration == _this.duration)&&(identical(other.timeZone, _this.timeZone) || other.timeZone == _this.timeZone)&&(identical(other.allDay, _this.allDay) || other.allDay == _this.allDay)&&const DeepCollectionEquality().equals(other.attendees, _this.attendees)&&(identical(other.color, _this.color) || other.color == _this.color)&&(identical(other.shape, _this.shape) || other.shape == _this.shape)&&(identical(other.recurrence, _this.recurrence) || other.recurrence == _this.recurrence)&&(identical(other.recurrenceEndDate, _this.recurrenceEndDate) || other.recurrenceEndDate == _this.recurrenceEndDate)&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.version, _this.version) || other.version == _this.version));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Event;
  return Object.hash(runtimeType,_this.id,_this.name,_this.time,_this.duration,_this.timeZone,_this.allDay,const DeepCollectionEquality().hash(_this.attendees),_this.color,_this.shape,_this.recurrence,_this.recurrenceEndDate,_this.calendarId,_this.version);
}

@override
String toString() {
  final _this = this as Event;
  return 'Event(id: ${_this.id}, name: ${_this.name}, time: ${_this.time}, duration: ${_this.duration}, timeZone: ${_this.timeZone}, allDay: ${_this.allDay}, attendees: ${_this.attendees}, color: ${_this.color}, shape: ${_this.shape}, recurrence: ${_this.recurrence}, recurrenceEndDate: ${_this.recurrenceEndDate}, calendarId: ${_this.calendarId}, version: ${_this.version})';
}


}

/// @nodoc
abstract mixin class $EventCopyWith<$Res>  {
  factory $EventCopyWith(Event value, $Res Function(Event) _then) = _$EventCopyWithImpl;
@useResult
$Res call({
 String id, String name, DateTime time,@DurationConverter()@JsonKey(name: 'durationMinutes') Duration duration, String? timeZone, bool allDay, List<String> attendees,@ColorConverter() Color color,@ShapeConverter() EventShape shape, EventRecurrence recurrence, DateTime? recurrenceEndDate,@JsonKey(includeToJson: false) String? calendarId, int version
});




}
/// @nodoc
class _$EventCopyWithImpl<$Res>
    implements $EventCopyWith<$Res> {
  _$EventCopyWithImpl(this._self, this._then);

  final Event _self;
  final $Res Function(Event) _then;

/// Create a copy of Event
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? time = null,Object? duration = null,Object? timeZone = freezed,Object? allDay = null,Object? attendees = null,Object? color = null,Object? shape = null,Object? recurrence = null,Object? recurrenceEndDate = freezed,Object? calendarId = freezed,Object? version = null,}) {
  return _then(Event(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as DateTime,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,timeZone: freezed == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as String?,allDay: null == allDay ? _self.allDay : allDay // ignore: cast_nullable_to_non_nullable
as bool,attendees: null == attendees ? _self.attendees : attendees // ignore: cast_nullable_to_non_nullable
as List<String>,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as Color,shape: null == shape ? _self.shape : shape // ignore: cast_nullable_to_non_nullable
as EventShape,recurrence: null == recurrence ? _self.recurrence : recurrence // ignore: cast_nullable_to_non_nullable
as EventRecurrence,recurrenceEndDate: freezed == recurrenceEndDate ? _self.recurrenceEndDate : recurrenceEndDate // ignore: cast_nullable_to_non_nullable
as DateTime?,calendarId: freezed == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String?,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Event].
extension EventPatterns on Event {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Event value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Event() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Event value)  $default,){
final _that = this;
switch (_that) {
case _Event():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Event value)?  $default,){
final _that = this;
switch (_that) {
case _Event() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  DateTime time, @DurationConverter()@JsonKey(name: 'durationMinutes')  Duration duration,  String? timeZone,  bool allDay,  List<String> attendees, @ColorConverter()  Color color, @ShapeConverter()  EventShape shape,  EventRecurrence recurrence,  DateTime? recurrenceEndDate, @JsonKey(includeToJson: false)  String? calendarId,  int version)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Event() when $default != null:
return $default(_that.id,_that.name,_that.time,_that.duration,_that.timeZone,_that.allDay,_that.attendees,_that.color,_that.shape,_that.recurrence,_that.recurrenceEndDate,_that.calendarId,_that.version);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  DateTime time, @DurationConverter()@JsonKey(name: 'durationMinutes')  Duration duration,  String? timeZone,  bool allDay,  List<String> attendees, @ColorConverter()  Color color, @ShapeConverter()  EventShape shape,  EventRecurrence recurrence,  DateTime? recurrenceEndDate, @JsonKey(includeToJson: false)  String? calendarId,  int version)  $default,) {final _that = this;
switch (_that) {
case _Event():
return $default(_that.id,_that.name,_that.time,_that.duration,_that.timeZone,_that.allDay,_that.attendees,_that.color,_that.shape,_that.recurrence,_that.recurrenceEndDate,_that.calendarId,_that.version);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  DateTime time, @DurationConverter()@JsonKey(name: 'durationMinutes')  Duration duration,  String? timeZone,  bool allDay,  List<String> attendees, @ColorConverter()  Color color, @ShapeConverter()  EventShape shape,  EventRecurrence recurrence,  DateTime? recurrenceEndDate, @JsonKey(includeToJson: false)  String? calendarId,  int version)?  $default,) {final _that = this;
switch (_that) {
case _Event() when $default != null:
return $default(_that.id,_that.name,_that.time,_that.duration,_that.timeZone,_that.allDay,_that.attendees,_that.color,_that.shape,_that.recurrence,_that.recurrenceEndDate,_that.calendarId,_that.version);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Event implements Event {
   _Event({required this.id, required this.name, required this.time, @DurationConverter()@JsonKey(name: 'durationMinutes') this.duration = DurationConstants.defaultEventDuration, this.timeZone, this.allDay = false,  List<String> attendees = const [], @ColorConverter() this.color = Colors.black, @ShapeConverter() this.shape = EventShape.circle, this.recurrence = EventRecurrence.none, this.recurrenceEndDate, @JsonKey(includeToJson: false) this.calendarId, this.version = 1}): _attendees = attendees;
  factory _Event.fromJson(Map<String, dynamic> json) => _$EventFromJson(json);

@override final  String id;
@override final  String name;
@override final  DateTime time;
/// How long the event lasts. Defaults to
/// [DurationConstants.defaultEventDuration], which is also what events
/// created before durations existed deserialise to, since the API omits the
/// field for them.
@override@DurationConverter()@JsonKey(name: 'durationMinutes') final  Duration duration;
/// IANA name of the zone this event was authored in, e.g.
/// `America/New_York`.
///
/// Null means "inherit the user's default zone" — the state for every event
/// created before this field existed. Resolve it with
/// [EventX.resolvedTimeZone] rather than reading it directly.
///
/// [time] remains the absolute instant; this records how to *read* it, so
/// daylight saving is applied correctly for the event's own date.
@override final  String? timeZone;
/// Whether this is an all-day event: a calendar date rather than an instant.
///
/// An all-day event is *floating* — Christmas is Dec 25 wherever you are —
/// so [time] holds midnight UTC of its first date and [duration] a whole
/// number of days, and neither is read through [timeZone]. Every viewer
/// therefore sees the same dates, which is also how Google Calendar models
/// all-day events (`start.date`). Build the stored values with
/// [AllDayDates] rather than by hand; the backend rejects an
/// all-day event that is not midnight UTC or not whole days.
@override@JsonKey() final  bool allDay;
 final  List<String> _attendees;
@override@JsonKey() List<String> get attendees {
  if (_attendees is EqualUnmodifiableListView) return _attendees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_attendees);
}

@override@JsonKey()@ColorConverter() final  Color color;
@override@JsonKey()@ShapeConverter() final  EventShape shape;
@override@JsonKey() final  EventRecurrence recurrence;
@override final  DateTime? recurrenceEndDate;
@override@JsonKey(includeToJson: false) final  String? calendarId;
@override@JsonKey() final  int version;

/// Create a copy of Event
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EventCopyWith<_Event> get copyWith => __$EventCopyWithImpl<_Event>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EventToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Event&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.time, time) || other.time == time)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone)&&(identical(other.allDay, allDay) || other.allDay == allDay)&&const DeepCollectionEquality().equals(other.attendees, _attendees)&&(identical(other.color, color) || other.color == color)&&(identical(other.shape, shape) || other.shape == shape)&&(identical(other.recurrence, recurrence) || other.recurrence == recurrence)&&(identical(other.recurrenceEndDate, recurrenceEndDate) || other.recurrenceEndDate == recurrenceEndDate)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.version, version) || other.version == version));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,time,duration,timeZone,allDay,const DeepCollectionEquality().hash(_attendees),color,shape,recurrence,recurrenceEndDate,calendarId,version);
}

@override
String toString() {
    return 'Event(id: $id, name: $name, time: $time, duration: $duration, timeZone: $timeZone, allDay: $allDay, attendees: $attendees, color: $color, shape: $shape, recurrence: $recurrence, recurrenceEndDate: $recurrenceEndDate, calendarId: $calendarId, version: $version)';
}


}

/// @nodoc
abstract mixin class _$EventCopyWith<$Res> implements $EventCopyWith<$Res> {
  factory _$EventCopyWith(_Event value, $Res Function(_Event) _then) = __$EventCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, DateTime time,@DurationConverter()@JsonKey(name: 'durationMinutes') Duration duration, String? timeZone, bool allDay, List<String> attendees,@ColorConverter() Color color,@ShapeConverter() EventShape shape, EventRecurrence recurrence, DateTime? recurrenceEndDate,@JsonKey(includeToJson: false) String? calendarId, int version
});




}
/// @nodoc
class __$EventCopyWithImpl<$Res>
    implements _$EventCopyWith<$Res> {
  __$EventCopyWithImpl(this._self, this._then);

  final _Event _self;
  final $Res Function(_Event) _then;

/// Create a copy of Event
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? time = null,Object? duration = null,Object? timeZone = freezed,Object? allDay = null,Object? attendees = null,Object? color = null,Object? shape = null,Object? recurrence = null,Object? recurrenceEndDate = freezed,Object? calendarId = freezed,Object? version = null,}) {
  return _then(_Event(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as DateTime,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,timeZone: freezed == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as String?,allDay: null == allDay ? _self.allDay : allDay // ignore: cast_nullable_to_non_nullable
as bool,attendees: null == attendees ? _self._attendees : attendees // ignore: cast_nullable_to_non_nullable
as List<String>,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as Color,shape: null == shape ? _self.shape : shape // ignore: cast_nullable_to_non_nullable
as EventShape,recurrence: null == recurrence ? _self.recurrence : recurrence // ignore: cast_nullable_to_non_nullable
as EventRecurrence,recurrenceEndDate: freezed == recurrenceEndDate ? _self.recurrenceEndDate : recurrenceEndDate // ignore: cast_nullable_to_non_nullable
as DateTime?,calendarId: freezed == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String?,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
