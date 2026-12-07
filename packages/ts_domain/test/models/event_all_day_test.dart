// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';

/// Zones at the two extremes of the UTC offset range, so a test passing for
/// both has shown the dates do not depend on the zone at all.
const _farEast = 'Pacific/Kiritimati'; // UTC+14
const _farWest = 'Pacific/Pago_Pago'; // UTC-11

Event _allDay(DateTime date, {int days = 1, String? timeZone}) => Event(
  id: 'e1',
  name: 'Holiday',
  time: AllDayDates.start(date),
  duration: AllDayDates.duration(days),
  timeZone: timeZone,
  allDay: true,
);

void main() {
  setUpAll(TimeZones.initialize);

  group('AllDayDates', () {
    test('start is midnight UTC of the date fields', () {
      final start = AllDayDates.start(DateTime(2026, 12, 25, 18, 45));

      expect(start, DateTime.utc(2026, 12, 25));
      expect(start.isUtc, isTrue);
    });

    test('duration is whole days', () {
      expect(AllDayDates.duration(1), const Duration(days: 1));
      expect(AllDayDates.duration(3), const Duration(days: 3));
    });

    test('duration never drops below one day', () {
      expect(AllDayDates.duration(0), const Duration(days: 1));
      expect(AllDayDates.duration(-4), const Duration(days: 1));
    });

    test('dayCount counts both ends', () {
      expect(
        AllDayDates.dayCount(
          DateTime.utc(2026, 12, 24),
          DateTime.utc(2026, 12, 26),
        ),
        3,
      );
      expect(
        AllDayDates.dayCount(
          DateTime.utc(2026, 12, 24),
          DateTime.utc(2026, 12, 24),
        ),
        1,
      );
    });

    test('dayCount is not thrown off by a daylight-saving change', () {
      // US spring-forward is 2026-03-08; local midnights are 23h apart there.
      expect(
        AllDayDates.dayCount(DateTime(2026, 3, 7), DateTime(2026, 3, 9)),
        3,
      );
    });

    test('dayCount collapses an inverted range to one day', () {
      expect(
        AllDayDates.dayCount(
          DateTime.utc(2026, 12, 26),
          DateTime.utc(2026, 12, 24),
        ),
        1,
      );
    });
  });

  group('spannedDays', () {
    test('a single all-day event covers exactly its date', () {
      final event = _allDay(DateTime.utc(2026, 12, 25));

      expect(event.spannedDays(_farEast), [DateTime.utc(2026, 12, 25)]);
      expect(event.isMultiDay(_farEast), isFalse);
    });

    test('dates do not depend on the fallback zone', () {
      final event = _allDay(DateTime.utc(2026, 12, 25));

      // A timed event at 00:00 UTC would be Dec 24 in Pago Pago. An all-day
      // event is a floating date and must not move.
      expect(event.spannedDays(_farWest), [DateTime.utc(2026, 12, 25)]);
      expect(event.spannedDays(_farEast), [DateTime.utc(2026, 12, 25)]);
    });

    test("dates do not depend on the event's own zone either", () {
      final event = _allDay(DateTime.utc(2026, 12, 25), timeZone: _farWest);

      expect(event.spannedDays(_farEast), [DateTime.utc(2026, 12, 25)]);
    });

    test('a multi-day all-day event covers every date, end exclusive', () {
      final event = _allDay(DateTime.utc(2026, 12, 24), days: 3);

      expect(event.spannedDays(_farWest), [
        DateTime.utc(2026, 12, 24),
        DateTime.utc(2026, 12, 25),
        DateTime.utc(2026, 12, 26),
      ]);
      expect(event.isMultiDay(_farWest), isTrue);
      expect(event.spanDayCount(_farWest), 3);
    });

    test('a span crossing a month and year boundary', () {
      final event = _allDay(DateTime.utc(2026, 12, 31), days: 2);

      expect(event.spannedDays(_farEast), [
        DateTime.utc(2026, 12, 31),
        DateTime.utc(2027, 1, 1),
      ]);
    });

    test('a timed event at the same instant is still read in its zone', () {
      // Guards against the all-day branch leaking into timed events.
      final timed = Event(
        id: 'e2',
        name: 'Timed',
        time: DateTime.utc(2026, 12, 25),
        timeZone: _farWest,
      );

      expect(timed.spannedDays(_farWest), [DateTime.utc(2026, 12, 24)]);
    });
  });

  group('allDayCount / firstDay / lastDay', () {
    test('first and last day of a span', () {
      final event = _allDay(DateTime.utc(2026, 12, 24), days: 3);

      expect(event.firstDay, DateTime.utc(2026, 12, 24));
      expect(event.lastDay, DateTime.utc(2026, 12, 26));
      expect(event.allDayCount, 3);
    });

    test('a single day has the same first and last day', () {
      final event = _allDay(DateTime.utc(2026, 12, 25));

      expect(event.lastDay, event.firstDay);
    });

    test('a part-day duration from a malformed payload rounds up', () {
      final event = _allDay(
        DateTime.utc(2026, 12, 25),
      ).copyWith(duration: const Duration(hours: 25));

      expect(event.allDayCount, 2);
    });

    test('a sub-day duration still covers its date', () {
      final event = _allDay(
        DateTime.utc(2026, 12, 25),
      ).copyWith(duration: const Duration(hours: 1));

      expect(event.allDayCount, 1);
      expect(event.spannedDays(_farEast), [DateTime.utc(2026, 12, 25)]);
    });

    test('the span is capped at maxSpanDays', () {
      final event = _allDay(DateTime.utc(2026, 1, 1)).copyWith(
        duration: const Duration(days: DurationConstants.maxSpanDays + 50),
      );

      expect(event.allDayCount, DurationConstants.maxSpanDays);
      expect(
        event.spannedDays(_farEast),
        hasLength(DurationConstants.maxSpanDays),
      );
    });
  });

  group('JSON', () {
    test('serialises allDay', () {
      final json = _allDay(DateTime.utc(2026, 12, 25), days: 2).toJson();

      expect(json['allDay'], isTrue);
      expect(json['durationMinutes'], 2 * Duration.minutesPerDay);
      expect(
        DateTime.parse(json['time'] as String),
        DateTime.utc(2026, 12, 25),
      );
    });

    test('round-trips through the wire shape', () {
      final original = _allDay(DateTime.utc(2026, 12, 24), days: 3);
      final restored = Event.fromJson(original.toJson());

      expect(restored.allDay, isTrue);
      expect(restored.spannedDays(_farWest), original.spannedDays(_farWest));
    });

    test('an event without the field deserialises as timed', () {
      final event = Event.fromJson({
        'id': 'e1',
        'name': 'Legacy',
        'time': '2026-12-25T15:00:00Z',
      });

      expect(event.allDay, isFalse);
    });

    test('reads an all-day event as the backend returns it', () {
      final event = Event.fromJson({
        'id': 'e1',
        'name': 'Holiday',
        'time': '2026-12-25T00:00:00Z',
        'durationMinutes': 1440,
        'timeZone': null,
        'allDay': true,
      });

      expect(event.allDay, isTrue);
      expect(event.firstDay, DateTime.utc(2026, 12, 25));
      expect(event.spannedDays(_farWest), [DateTime.utc(2026, 12, 25)]);
    });
  });
}
