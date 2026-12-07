// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';

/// A Google Calendar event, reduced to the fields the mirror writes or reads.
///
/// Deliberately a hand-rolled wire type rather than the `googleapis` generated
/// model: the mirror touches roughly a dozen fields, and keeping the shape here
/// means `ts_data` gains no heavyweight dependency and the whole engine can be
/// tested against an in-memory fake.
class GCalEvent {
  /// Google's event id. Null for an event not yet created.
  final String? id;

  final String summary;
  final String? description;

  /// Event start. For an all-day event, midnight UTC of the first date.
  final DateTime start;

  /// Event end. For an all-day event, midnight UTC of the day *after* the last
  /// date — Google's all-day end is exclusive, like Timeshare's.
  final DateTime end;

  /// Whether this is an all-day event, sent as Google's date-only
  /// `start.date`/`end.date` form rather than `dateTime`.
  final bool allDay;

  /// IANA time zone name sent alongside [start]/[end], e.g. `Etc/UTC`.
  final String timeZone;

  /// RFC 5545 RRULE lines, e.g. `['RRULE:FREQ=WEEKLY;UNTIL=20261231T235959Z']`.
  final List<String> recurrence;

  /// `extendedProperties.private` — the Timeshare id/version back-pointers.
  final Map<String, String> privateProperties;

  const GCalEvent({
    this.id,
    required this.summary,
    required this.start,
    required this.end,
    this.allDay = false,
    this.timeZone = 'Etc/UTC',
    this.description,
    this.recurrence = const [],
    this.privateProperties = const {},
  });

  /// Timeshare event id this mirrors, or null if it was not created by us.
  String? get timeshareEventId => privateProperties[GcalConstants.propEventId];

  /// Timeshare `version` last pushed, or null when absent/unparseable.
  int? get timeshareVersion {
    final raw = privateProperties[GcalConstants.propVersion];
    return raw == null ? null : int.tryParse(raw);
  }

  Map<String, dynamic> toJson() => {
        'summary': summary,
        if (description != null) 'description': description,
        'start': _boundaryJson(start),
        'end': _boundaryJson(end),
        if (recurrence.isNotEmpty) 'recurrence': recurrence,
        'extendedProperties': {'private': privateProperties},
      };

  /// An all-day boundary is a bare date: Google's date-only form is floating,
  /// so only timed boundaries carry a zone.
  Map<String, dynamic> _boundaryJson(DateTime boundary) {
    if (!allDay) {
      return {
        'dateTime': boundary.toUtc().toIso8601String(),
        'timeZone': timeZone,
      };
    }
    final utc = boundary.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return {
      'date': '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}',
    };
  }

  factory GCalEvent.fromJson(Map<String, dynamic> json) {
    final start = json['start'] as Map<String, dynamic>? ?? const {};
    final end = json['end'] as Map<String, dynamic>? ?? const {};
    final extended =
        json['extendedProperties'] as Map<String, dynamic>? ?? const {};
    final private = extended['private'] as Map<String, dynamic>? ?? const {};

    return GCalEvent(
      id: json['id'] as String?,
      summary: json['summary'] as String? ?? '',
      description: json['description'] as String?,
      start: _parseBoundary(start),
      end: _parseBoundary(end),
      allDay: start['date'] != null && start['dateTime'] == null,
      timeZone: start['timeZone'] as String? ?? 'Etc/UTC',
      recurrence:
          (json['recurrence'] as List<dynamic>? ?? const []).cast<String>(),
      privateProperties:
          private.map((k, v) => MapEntry(k, v?.toString() ?? '')),
    );
  }

  /// Google sends `dateTime` for timed events and `date` for all-day ones.
  static DateTime _parseBoundary(Map<String, dynamic> boundary) {
    final dateTime = boundary['dateTime'] as String?;
    if (dateTime != null) return DateTime.parse(dateTime).toUtc();
    final date = boundary['date'] as String?;
    // A bare `date` is a calendar day, not an instant. Parsing it unqualified
    // would yield a *local* midnight that `toUtc()` then shifts into the
    // neighbouring day for any non-UTC device, so pin it to UTC explicitly.
    if (date != null) return DateTime.parse('${date}T00:00:00Z');
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}

/// A secondary Google calendar owned by the signed-in user.
class GCalCalendar {
  final String id;
  final String summary;
  final String? description;
  final String timeZone;

  const GCalCalendar({
    required this.id,
    required this.summary,
    this.description,
    this.timeZone = 'Etc/UTC',
  });

  factory GCalCalendar.fromJson(Map<String, dynamic> json) => GCalCalendar(
        id: json['id'] as String,
        summary: json['summary'] as String? ?? '',
        description: json['description'] as String?,
        timeZone: json['timeZone'] as String? ?? 'Etc/UTC',
      );
}

/// The slice of the Google Calendar v3 API the mirror needs.
///
/// Every method may throw `MirrorException`.
abstract class GoogleCalendarApi {
  /// Creates a secondary calendar and returns it with its server-assigned id.
  Future<GCalCalendar> createCalendar({
    required String summary,
    String? description,
  });

  /// Fetches a calendar, or null if it no longer exists (the user may have
  /// deleted the mirrored calendar directly in Google).
  Future<GCalCalendar?> getCalendar(String googleCalendarId);

  /// Deletes a secondary calendar and everything in it.
  Future<void> deleteCalendar(String googleCalendarId);

  /// Lists every event this app created in [googleCalendarId] for the given
  /// Timeshare calendar, following pagination.
  ///
  /// Filtering server-side on the private back-pointer is what makes the
  /// mirror stateless: the local id map can always be rebuilt from Google.
  Future<List<GCalEvent>> listMirroredEvents({
    required String googleCalendarId,
    required String timeshareCalendarId,
  });

  Future<GCalEvent> insertEvent({
    required String googleCalendarId,
    required GCalEvent event,
  });

  Future<GCalEvent> updateEvent({
    required String googleCalendarId,
    required String googleEventId,
    required GCalEvent event,
  });

  Future<void> deleteEvent({
    required String googleCalendarId,
    required String googleEventId,
  });
}
