// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../../services/gcal/google_calendar_api.dart';

/// Translates a Timeshare [Event] into the Google Calendar wire shape.
///
/// A timed event is sent as UTC instants alongside its own IANA zone, which is
/// exactly Google's model: the instant fixes when the event happens, and the
/// zone tells Google how a recurring event should follow daylight saving on
/// later occurrences.
///
/// An all-day event is sent in Google's date-only form (`start.date`), so it
/// shows as an all-day banner rather than a midnight-to-midnight block, and on
/// the same dates for every viewer. Both models treat the end as exclusive, so
/// the dates carry across unchanged.
abstract final class GcalEventMapper {
  /// Builds the Google event that should represent [event].
  ///
  /// [fallbackTimeZone] supplies the zone for events created before `timeZone`
  /// existed, which deserialise with a null one.
  ///
  /// [googleEventId] is not set here — insert-vs-update is the caller's
  /// decision, made from the back-pointers on the existing remote events.
  static GCalEvent toGCalEvent(
    Event event, {
    required String calendarId,
    String fallbackTimeZone = TimeZoneConstants.defaultZone,
  }) {
    final allDay = event.allDay;
    return GCalEvent(
      summary: event.name,
      description: _describe(event),
      start: allDay ? event.firstDay : event.time.toUtc(),
      end: allDay
          ? event.lastDay.add(DurationConstants.oneDay)
          : event.endTime.toUtc(),
      allDay: allDay,
      timeZone: event.resolvedTimeZone(fallbackTimeZone),
      recurrence: _toRecurrenceRules(event),
      privateProperties: {
        GcalConstants.propEventId: event.id,
        GcalConstants.propCalendarId: calendarId,
        GcalConstants.propVersion: '${event.version}',
      },
    );
  }

  /// Colour and shape have no Google equivalent at event level, so they are
  /// recorded in the description rather than silently dropped. (Google's
  /// per-event `colorId` offers only 11 fixed colours and could not represent
  /// an arbitrary ARGB value.)
  static String _describe(Event event) {
    final buffer = StringBuffer(GcalConstants.calendarMarker)
      ..write('\nShape: ${event.shape.name}')
      ..write('\nColour: #${event.color.toARGB32().toRadixString(16).padLeft(8, '0')}');
    if (event.attendees.isNotEmpty) {
      buffer.write('\nAttendees: ${event.attendees.length}');
    }
    return buffer.toString();
  }

  /// Maps [EventRecurrence] onto an RFC 5545 RRULE.
  ///
  /// Timeshare's recurrence is a closed enum with an optional end date, which
  /// is a strict subset of RRULE, so the mapping is lossless in this direction.
  /// The reverse would not be, which is one reason the mirror is one-way.
  static List<String> _toRecurrenceRules(Event event) {
    final freq = switch (event.recurrence) {
      EventRecurrence.none => null,
      EventRecurrence.daily => 'DAILY',
      EventRecurrence.weekly => 'WEEKLY',
      EventRecurrence.monthly => 'MONTHLY',
      EventRecurrence.yearly => 'YEARLY',
    };
    if (freq == null) return const [];

    final rule = StringBuffer('RRULE:FREQ=$freq');
    final until = event.recurrenceEndDate;
    if (until != null) {
      rule.write(';UNTIL=${_formatUntil(until, dateOnly: event.allDay)}');
    }
    return [rule.toString()];
  }

  /// RRULE `UNTIL` must be in basic format; Google rejects the extended
  /// ISO-8601 form. RFC 5545 also requires it to match the start's value type:
  /// a UTC timestamp (`YYYYMMDDTHHMMSSZ`) for a timed event, a bare date
  /// (`YYYYMMDD`) for an all-day one.
  ///
  /// A date-only UNTIL reads the date's own fields rather than converting to
  /// UTC first: recurrence end dates are picked as calendar dates, and
  /// converting a local midnight would shift it to the previous day east of
  /// Greenwich.
  static String _formatUntil(DateTime until, {required bool dateOnly}) {
    String two(int v) => v.toString().padLeft(2, '0');
    String date(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}${two(d.month)}${two(d.day)}';
    if (dateOnly) return date(until);
    final utc = until.toUtc();
    return '${date(utc)}T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
  }

  /// Whether [remote] is already an accurate mirror of [local].
  ///
  /// Compares the pushed `version` rather than diffing fields: Timeshare
  /// already increments `version` on every server-accepted write for optimistic
  /// locking, so it is an exact change token and costs one integer compare
  /// instead of a deep comparison.
  static bool isUpToDate(Event local, GCalEvent remote) =>
      remote.timeshareVersion == local.version;

  /// Human-readable name for the Google calendar mirroring [calendar].
  static String calendarSummary(Calendar calendar) =>
      'Timeshare — ${calendar.name}';
}
