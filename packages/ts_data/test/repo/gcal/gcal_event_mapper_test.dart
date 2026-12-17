// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_domain/ts_domain.dart';

Event _event({
  String id = 'e1',
  String name = 'Standup',
  DateTime? time,
  Duration? duration,
  String? timeZone,
  EventRecurrence recurrence = EventRecurrence.none,
  DateTime? recurrenceEndDate,
  int version = 1,
}) =>
    Event(
      id: id,
      name: name,
      time: time ?? DateTime.utc(2026, 3, 4, 9, 30),
      duration: duration ?? DurationConstants.defaultEventDuration,
      timeZone: timeZone,
      recurrence: recurrence,
      recurrenceEndDate: recurrenceEndDate,
      version: version,
      color: Colors.teal,
      shape: EventShape.diamond,
    );

void main() {
  setUpAll(TimeZones.initialize);

  group('GcalEventMapper.toGCalEvent', () {
    test('carries the Timeshare back-pointers as private properties', () {
      final gcal = GcalEventMapper.toGCalEvent(_event(version: 7),
          calendarId: 'cal-1');

      expect(gcal.privateProperties[GcalConstants.propEventId], 'e1');
      expect(gcal.privateProperties[GcalConstants.propCalendarId], 'cal-1');
      expect(gcal.privateProperties[GcalConstants.propVersion], '7');
      expect(gcal.timeshareEventId, 'e1');
      expect(gcal.timeshareVersion, 7);
    });

    test("uses the event's own duration for the end time", () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(duration: const Duration(minutes: 45)),
        calendarId: 'cal-1',
      );

      expect(gcal.start, DateTime.utc(2026, 3, 4, 9, 30));
      expect(gcal.end, DateTime.utc(2026, 3, 4, 10, 15));
    });

    test('falls back to the default duration for an event without one', () {
      final gcal = GcalEventMapper.toGCalEvent(_event(), calendarId: 'cal-1');

      expect(
        gcal.end.difference(gcal.start),
        DurationConstants.defaultEventDuration,
      );
    });

    test("publishes the event's own IANA zone", () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(timeZone: 'Europe/Paris'),
        calendarId: 'cal-1',
      );

      expect(gcal.timeZone, 'Europe/Paris');
    });

    test('falls back to the supplied zone when the event has none', () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(),
        calendarId: 'cal-1',
        fallbackTimeZone: 'Asia/Tokyo',
      );

      expect(gcal.timeZone, 'Asia/Tokyo');
    });

    test('defaults the fallback zone to US Eastern', () {
      final gcal = GcalEventMapper.toGCalEvent(_event(), calendarId: 'cal-1');

      expect(gcal.timeZone, TimeZoneConstants.defaultZone);
    });

    test('normalises local times to UTC', () {
      final local = DateTime(2026, 3, 4, 9, 30);
      final gcal =
          GcalEventMapper.toGCalEvent(_event(time: local), calendarId: 'c');

      expect(gcal.start.isUtc, isTrue);
      expect(gcal.start, local.toUtc());
    });

    test('records shape and colour in the description', () {
      final gcal =
          GcalEventMapper.toGCalEvent(_event(), calendarId: 'cal-1');

      expect(gcal.description, contains('diamond'));
      expect(gcal.description, contains('#ff009688'));
    });

    test('emits no RRULE for a non-recurring event', () {
      final gcal =
          GcalEventMapper.toGCalEvent(_event(), calendarId: 'cal-1');

      expect(gcal.recurrence, isEmpty);
    });

    test('maps each recurrence value onto its RRULE frequency', () {
      const expected = {
        EventRecurrence.daily: 'DAILY',
        EventRecurrence.weekly: 'WEEKLY',
        EventRecurrence.monthly: 'MONTHLY',
        EventRecurrence.yearly: 'YEARLY',
      };

      for (final entry in expected.entries) {
        final gcal = GcalEventMapper.toGCalEvent(
          _event(recurrence: entry.key),
          calendarId: 'cal-1',
        );
        expect(gcal.recurrence.single, 'RRULE:FREQ=${entry.value}');
      }
    });

    test('formats UNTIL as a basic-format UTC timestamp', () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(
          recurrence: EventRecurrence.weekly,
          recurrenceEndDate: DateTime.utc(2026, 12, 31, 23, 59, 59),
        ),
        calendarId: 'cal-1',
      );

      expect(
        gcal.recurrence.single,
        'RRULE:FREQ=WEEKLY;UNTIL=20261231T235959Z',
      );
    });

    test('zero-pads UNTIL components', () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(
          recurrence: EventRecurrence.daily,
          recurrenceEndDate: DateTime.utc(2026, 1, 2, 3, 4, 5),
        ),
        calendarId: 'cal-1',
      );

      expect(gcal.recurrence.single, 'RRULE:FREQ=DAILY;UNTIL=20260102T030405Z');
    });
  });

  group('multi-day events', () {
    test('sends the real end instant for a span', () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(
          time: DateTime.utc(2026, 3, 4, 14),
          duration: const Duration(days: 3, hours: 3),
        ),
        calendarId: 'cal-1',
      );

      expect(gcal.start, DateTime.utc(2026, 3, 4, 14));
      expect(gcal.end, DateTime.utc(2026, 3, 7, 17));
    });

    test('a recurring span carries both the RRULE and the full length', () {
      final gcal = GcalEventMapper.toGCalEvent(
        _event(
          time: DateTime.utc(2026, 3, 4, 14),
          duration: const Duration(days: 2),
          recurrence: EventRecurrence.weekly,
          recurrenceEndDate: DateTime.utc(2026, 6, 1),
        ),
        calendarId: 'cal-1',
      );

      expect(gcal.end.difference(gcal.start), const Duration(days: 2));
      expect(gcal.recurrence.single, startsWith('RRULE:FREQ=WEEKLY'));
    });

    test('survives the JSON round trip', () {
      final original = GcalEventMapper.toGCalEvent(
        _event(time: DateTime.utc(2026, 3, 4), duration: const Duration(days: 5)),
        calendarId: 'cal-1',
      );

      final restored = GCalEvent.fromJson({'id': 'g1', ...original.toJson()});

      expect(restored.end.difference(restored.start), const Duration(days: 5));
    });
  });

  group('GcalEventMapper.isUpToDate', () {
    test('is true when the remote copy carries the same version', () {
      final event = _event(version: 3);
      final remote =
          GcalEventMapper.toGCalEvent(event, calendarId: 'cal-1');

      expect(GcalEventMapper.isUpToDate(event, remote), isTrue);
    });

    test('is false once the local event advances a version', () {
      final remote = GcalEventMapper.toGCalEvent(
        _event(version: 3),
        calendarId: 'cal-1',
      );

      expect(GcalEventMapper.isUpToDate(_event(version: 4), remote), isFalse);
    });

    test('is false for a remote event with no version back-pointer', () {
      final remote = GCalEvent(
        id: 'g1',
        summary: 'Hand-made in Google',
        start: DateTime.utc(2026, 3, 4),
        end: DateTime.utc(2026, 3, 4, 1),
      );

      expect(GcalEventMapper.isUpToDate(_event(), remote), isFalse);
    });
  });

  test('round-trips through the Google JSON wire shape', () {
    final original = GcalEventMapper.toGCalEvent(
      _event(
        version: 9,
        recurrence: EventRecurrence.weekly,
        recurrenceEndDate: DateTime.utc(2026, 6, 1),
      ),
      calendarId: 'cal-1',
    );

    final restored = GCalEvent.fromJson({
      'id': 'g-1',
      ...original.toJson(),
    });

    expect(restored.summary, original.summary);
    expect(restored.start, original.start);
    expect(restored.end, original.end);
    expect(restored.recurrence, original.recurrence);
    expect(restored.timeshareEventId, 'e1');
    expect(restored.timeshareVersion, 9);
  });

  test('reads an all-day event Google returns with `date`, not `dateTime`', () {
    final parsed = GCalEvent.fromJson({
      'id': 'g-2',
      'summary': 'Holiday',
      'start': {'date': '2026-05-01'},
      'end': {'date': '2026-05-02'},
    });

    expect(parsed.start, DateTime.utc(2026, 5, 1));
    expect(parsed.allDay, isTrue);
    expect(parsed.timeshareEventId, isNull);
  });
  group('all-day events', () {
    Event allDay({
      int days = 1,
      EventRecurrence recurrence = EventRecurrence.none,
      DateTime? recurrenceEndDate,
    }) => _event(
      time: AllDayDates.start(DateTime.utc(2026, 12, 24)),
      duration: AllDayDates.duration(days),
      timeZone: 'America/New_York',
      recurrence: recurrence,
      recurrenceEndDate: recurrenceEndDate,
    ).copyWith(allDay: true);

    test('maps onto an all-day Google event with an exclusive end', () {
      final gcal = GcalEventMapper.toGCalEvent(
        allDay(days: 3),
        calendarId: 'cal-1',
      );

      expect(gcal.allDay, isTrue);
      expect(gcal.start, DateTime.utc(2026, 12, 24));
      // Covers the 24th, 25th and 26th; Google's end date is the day after.
      expect(gcal.end, DateTime.utc(2026, 12, 27));
    });

    test('sends date-only boundaries with no zone', () {
      final json = GcalEventMapper.toGCalEvent(
        allDay(),
        calendarId: 'cal-1',
      ).toJson();

      expect(json['start'], {'date': '2026-12-24'});
      expect(json['end'], {'date': '2026-12-25'});
    });

    test('a timed event still sends dateTime and its zone', () {
      final json = GcalEventMapper.toGCalEvent(
        _event(timeZone: 'Europe/London'),
        calendarId: 'cal-1',
      ).toJson();

      expect((json['start'] as Map).containsKey('date'), isFalse);
      expect(json['start'], containsPair('timeZone', 'Europe/London'));
      expect(json['start'], contains('dateTime'));
    });

    test('formats UNTIL as a bare date to match the date-only start', () {
      final gcal = GcalEventMapper.toGCalEvent(
        allDay(
          recurrence: EventRecurrence.yearly,
          recurrenceEndDate: DateTime.utc(2030, 12, 24),
        ),
        calendarId: 'cal-1',
      );

      expect(gcal.recurrence, ['RRULE:FREQ=YEARLY;UNTIL=20301224']);
    });

    test('survives the JSON round trip as all-day', () {
      final original = GcalEventMapper.toGCalEvent(
        allDay(days: 2),
        calendarId: 'cal-1',
      );

      final restored = GCalEvent.fromJson({'id': 'g-1', ...original.toJson()});

      expect(restored.allDay, isTrue);
      expect(restored.start, original.start);
      expect(restored.end, original.end);
      expect(restored.timeshareEventId, 'e1');
    });

    test('a Google event with dateTime reads back as timed', () {
      final parsed = GCalEvent.fromJson({
        'id': 'g-3',
        'summary': 'Call',
        'start': {'dateTime': '2026-05-01T09:00:00Z', 'timeZone': 'Etc/UTC'},
        'end': {'dateTime': '2026-05-01T10:00:00Z', 'timeZone': 'Etc/UTC'},
      });

      expect(parsed.allDay, isFalse);
    });
  });
}
