// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ts_core/ts_core.dart';
import '../../converters/color_converter.dart';
import 'package:intl/intl.dart';
import '../../converters/duration_converter.dart';
import '../../converters/shape_converter.dart';
import '../../enums.dart';
import 'event_recurrence.dart';

part 'event.freezed.dart';
part 'event.g.dart';

//note: by default JSON notation for datetime will be Iso8601

@freezed
abstract class Event with _$Event {
  factory Event({
    required String id,
    required String name,
    required DateTime time,

    /// How long the event lasts. Defaults to
    /// [DurationConstants.defaultEventDuration], which is also what events
    /// created before durations existed deserialise to, since the API omits the
    /// field for them.
    @DurationConverter()
    @JsonKey(name: 'durationMinutes')
    @Default(DurationConstants.defaultEventDuration)
    Duration duration,

    /// IANA name of the zone this event was authored in, e.g.
    /// `America/New_York`.
    ///
    /// Null means "inherit the user's default zone" — the state for every event
    /// created before this field existed. Resolve it with
    /// [EventX.resolvedTimeZone] rather than reading it directly.
    ///
    /// [time] remains the absolute instant; this records how to *read* it, so
    /// daylight saving is applied correctly for the event's own date.
    String? timeZone,

    /// Whether this is an all-day event: a calendar date rather than an instant.
    ///
    /// An all-day event is *floating* — Christmas is Dec 25 wherever you are —
    /// so [time] holds midnight UTC of its first date and [duration] a whole
    /// number of days, and neither is read through [timeZone]. Every viewer
    /// therefore sees the same dates, which is also how Google Calendar models
    /// all-day events (`start.date`). Build the stored values with
    /// [AllDayDates] rather than by hand; the backend rejects an
    /// all-day event that is not midnight UTC or not whole days.
    @Default(false) bool allDay,
    @Default([]) List<String> attendees,
    @ColorConverter() @Default(Colors.black) Color color,
    @ShapeConverter() @Default(EventShape.circle) EventShape shape,
    @Default(EventRecurrence.none) EventRecurrence recurrence,
    DateTime? recurrenceEndDate,
    // calendarId is populated at runtime from the subcollection path, not stored in backend
    @JsonKey(includeToJson: false) String? calendarId,
    @Default(1) int version,
  }) = _Event;

  factory Event.fromJson(Map<String, dynamic> json) => _$EventFromJson(json);
}

/// Conversions between calendar dates and the all-day wire shape.
abstract final class AllDayDates {
  /// The stored start for an all-day event on [date]: midnight UTC of the
  /// date's own year/month/day, whatever zone [date] was read in.
  static DateTime start(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  /// The stored duration for an all-day event covering [days] dates.
  static Duration duration(int days) =>
      DurationConstants.oneDay * (days < 1 ? 1 : days);

  /// Inclusive day count from [first] to [last], by calendar date. Never less
  /// than one, so an inverted range collapses to a single day instead of
  /// producing a non-positive duration.
  static int dayCount(DateTime first, DateTime last) {
    final days = start(last).difference(start(first)).inDays + 1;
    return days < 1 ? 1 : days;
  }
}

extension EventX on Event {
  /// The instant the event ends.
  ///
  /// For an all-day event this is the *exclusive* end — midnight UTC after its
  /// last date — so prefer [lastDay] for display.
  DateTime get endTime => time.add(duration);

  /// The first calendar date of an all-day event, as a normalised UTC day.
  DateTime get firstDay => AllDayDates.start(time.toUtc());

  /// Number of dates an all-day event covers.
  ///
  /// Rounds a part-day up, so a malformed duration from another client still
  /// paints the day it touches rather than vanishing.
  int get allDayCount {
    final minutesPerDay = DurationConstants.oneDay.inMinutes;
    final days = (duration.inMinutes + minutesPerDay - 1) ~/ minutesPerDay;
    if (days < 1) return 1;
    return days > DurationConstants.maxSpanDays
        ? DurationConstants.maxSpanDays
        : days;
  }

  /// The last calendar date an all-day event covers (inclusive).
  DateTime get lastDay =>
      firstDay.add(DurationConstants.oneDay * (allDayCount - 1));

  /// This event's zone, falling back to [fallback] when the event predates the
  /// field or was created without one.
  String resolvedTimeZone(String fallback) => timeZone ?? fallback;

  /// The event's start as wall-clock time in its own zone.
  DateTime localStart(String fallbackZone) =>
      TimeZones.toZone(time, resolvedTimeZone(fallbackZone));

  /// The event's end as wall-clock time in its own zone.
  DateTime localEnd(String fallbackZone) =>
      TimeZones.toZone(endTime, resolvedTimeZone(fallbackZone));

  /// Every calendar day this event touches, as normalised UTC day keys.
  ///
  /// An all-day event covers exactly its dates, independent of any zone.
  ///
  /// Days are computed from the event's *local* reading, so a span is the set
  /// of dates a viewer in the event's zone would circle on a wall calendar —
  /// not the UTC dates the underlying instants happen to fall on.
  ///
  /// An event ending exactly at midnight belongs to the day before, matching
  /// how every calendar app treats a 22:00–00:00 slot: one evening, not two
  /// days. The end is therefore treated as exclusive.
  ///
  /// Capped at [DurationConstants.maxSpanDays] so a mistyped end date cannot
  /// ask the calendar to paint tens of thousands of cells.
  List<DateTime> spannedDays(String fallbackZone) {
    // All-day events are floating dates: read them straight off the UTC
    // start, never through a zone, so every viewer sees the same dates.
    if (allDay) {
      return List.generate(
        allDayCount,
        (i) => firstDay.add(DurationConstants.oneDay * i),
      );
    }

    final zone = resolvedTimeZone(fallbackZone);
    final start = TimeZones.toZone(time, zone);
    final startDay = DateTime.utc(start.year, start.month, start.day);

    if (duration <= Duration.zero) return [startDay];

    // Step back a moment so an end that lands on midnight does not claim the
    // following day.
    final end = TimeZones.toZone(
      endTime.subtract(const Duration(microseconds: 1)),
      zone,
    );
    final endDay = DateTime.utc(end.year, end.month, end.day);

    if (!endDay.isAfter(startDay)) return [startDay];

    final days = <DateTime>[];
    var cursor = startDay;
    while (!cursor.isAfter(endDay) &&
        days.length < DurationConstants.maxSpanDays) {
      days.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    return days;
  }

  /// Number of calendar days this event covers in its own zone.
  int spanDayCount(String fallbackZone) => spannedDays(fallbackZone).length;

  /// Whether this event covers more than one calendar day.
  ///
  /// Note this is about *days touched*, not length: a 22:00–01:00 event is
  /// multi-day because it must be drawn on two dates.
  bool isMultiDay(String fallbackZone) => spanDayCount(fallbackZone) > 1;

  String dbgOutput() {
    return '$name: ${DateFormat.yMMMd().format(time)} : ${color.toARGB32()} : ${shape.name} : $recurrence\n';
  }
}
