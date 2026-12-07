// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Event _$EventFromJson(Map<String, dynamic> json) => _Event(
  id: json['id'] as String,
  name: json['name'] as String,
  time: DateTime.parse(json['time'] as String),
  duration: json['durationMinutes'] == null
      ? DurationConstants.defaultEventDuration
      : const DurationConverter().fromJson(
          (json['durationMinutes'] as num).toInt(),
        ),
  timeZone: json['timeZone'] as String?,
  allDay: json['allDay'] as bool? ?? false,
  attendees:
      (json['attendees'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  color: json['color'] == null
      ? Colors.black
      : const ColorConverter().fromJson((json['color'] as num).toInt()),
  shape: json['shape'] == null
      ? EventShape.circle
      : const ShapeConverter().fromJson(json['shape'] as String),
  recurrence:
      $enumDecodeNullable(_$EventRecurrenceEnumMap, json['recurrence']) ??
      EventRecurrence.none,
  recurrenceEndDate: json['recurrenceEndDate'] == null
      ? null
      : DateTime.parse(json['recurrenceEndDate'] as String),
  calendarId: json['calendarId'] as String?,
  version: (json['version'] as num?)?.toInt() ?? 1,
);

Map<String, dynamic> _$EventToJson(_Event instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'time': instance.time.toIso8601String(),
  'durationMinutes': const DurationConverter().toJson(instance.duration),
  'timeZone': instance.timeZone,
  'allDay': instance.allDay,
  'attendees': instance.attendees,
  'color': const ColorConverter().toJson(instance.color),
  'shape': const ShapeConverter().toJson(instance.shape),
  'recurrence': _$EventRecurrenceEnumMap[instance.recurrence]!,
  'recurrenceEndDate': instance.recurrenceEndDate?.toIso8601String(),
  'version': instance.version,
};

const _$EventRecurrenceEnumMap = {
  EventRecurrence.none: 'none',
  EventRecurrence.daily: 'daily',
  EventRecurrence.weekly: 'weekly',
  EventRecurrence.monthly: 'monthly',
  EventRecurrence.yearly: 'yearly',
};
