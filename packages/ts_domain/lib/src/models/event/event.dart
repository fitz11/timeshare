// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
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

extension EventX on Event {
  /// The instant the event ends.
  DateTime get endTime => time.add(duration);

  /// This event's zone, falling back to [fallback] when the event predates the
  /// field or was created without one.
  String resolvedTimeZone(String fallback) => timeZone ?? fallback;

  /// The event's start as wall-clock time in its own zone.
  DateTime localStart(String fallbackZone) =>
      TimeZones.toZone(time, resolvedTimeZone(fallbackZone));

  /// The event's end as wall-clock time in its own zone.
  DateTime localEnd(String fallbackZone) =>
      TimeZones.toZone(endTime, resolvedTimeZone(fallbackZone));

  String dbgOutput() {
    return '$name: ${DateFormat.yMMMd().format(time)} : ${color.toARGB32()} : ${shape.name} : $recurrence\n';
  }
}
