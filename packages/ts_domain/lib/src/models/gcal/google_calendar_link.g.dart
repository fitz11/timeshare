// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_calendar_link.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GoogleCalendarLink _$GoogleCalendarLinkFromJson(Map<String, dynamic> json) =>
    _GoogleCalendarLink(
      calendarId: json['calendarId'] as String,
      googleCalendarId: json['googleCalendarId'] as String?,
      status:
          $enumDecodeNullable(_$MirrorStatusEnumMap, json['status']) ??
          MirrorStatus.pending,
      lastSyncedAt: json['lastSyncedAt'] == null
          ? null
          : DateTime.parse(json['lastSyncedAt'] as String),
      lastError: json['lastError'] as String?,
    );

Map<String, dynamic> _$GoogleCalendarLinkToJson(_GoogleCalendarLink instance) =>
    <String, dynamic>{
      'calendarId': instance.calendarId,
      'googleCalendarId': instance.googleCalendarId,
      'status': _$MirrorStatusEnumMap[instance.status]!,
      'lastSyncedAt': instance.lastSyncedAt?.toIso8601String(),
      'lastError': instance.lastError,
    };

const _$MirrorStatusEnumMap = {
  MirrorStatus.off: 'off',
  MirrorStatus.pending: 'pending',
  MirrorStatus.syncing: 'syncing',
  MirrorStatus.synced: 'synced',
  MirrorStatus.error: 'error',
};
