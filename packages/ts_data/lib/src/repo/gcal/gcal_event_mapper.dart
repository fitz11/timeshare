// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../../services/gcal/google_calendar_api.dart';

/// Translates a Timeshare [Event] into the Google Calendar wire shape.
///
/// Two model gaps are papered over here, and both are deliberate, documented
/// choices rather than oversights:
///
/// 1. **No duration.** A Timeshare event has a start time only, so mirrored
///    events get [GcalConstants.defaultEventDuration]. Adding a real `duration`
///    to [Event] is the proper fix and would make this a one-line change.
/// 2. **No time zone.** `Event.time` is a bare `DateTime`; it is normalised to
///    UTC and published as `Etc/UTC` so a mirrored event lands at the same
///    instant regardless of the viewer's zone. Events therefore render in the
///    viewer's local zone in Google, which matches how Timeshare displays them.
abstract final class GcalEventMapper {
  /// Builds the Google event that should represent [event].
  ///
  /// [googleEventId] is not set here — insert-vs-update is the caller's
  /// decision, made from the back-pointers on the existing remote events.
  static GCalEvent toGCalEvent(Event event, {required String calendarId}) {
    final start = event.time.toUtc();
    return GCalEvent(
      summary: event.name,
      description: _describe(event),
      start: start,
      end: start.add(GcalConstants.defaultEventDuration),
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
    if (until != null) rule.write(';UNTIL=${_formatUntil(until)}');
    return [rule.toString()];
  }

  /// RRULE `UNTIL` must be a UTC timestamp in basic format
  /// (`YYYYMMDDTHHMMSSZ`); Google rejects the extended ISO-8601 form.
  static String _formatUntil(DateTime until) {
    final utc = until.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}${two(utc.day)}'
        'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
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
