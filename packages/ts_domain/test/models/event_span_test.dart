// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';

const _zone = 'America/New_York';

Event _event({
  required DateTime time,
  Duration duration = const Duration(hours: 1),
  String? timeZone = _zone,
}) =>
    Event(
      id: 'e1',
      name: 'Trip',
      time: time,
      duration: duration,
      timeZone: timeZone,
    );

/// 9am on the given day in New York, as the stored UTC instant.
DateTime _at(int year, int month, int day, [int hour = 9, int minute = 0]) =>
    TimeZones.fromZone(
      year: year,
      month: month,
      day: day,
      hour: hour,
      minute: minute,
      zoneName: _zone,
    );

void main() {
  setUpAll(TimeZones.initialize);

  group('single-day events', () {
    test('a one-hour event touches exactly one day', () {
      final event = _event(time: _at(2026, 3, 4));

      expect(event.spannedDays(_zone), [DateTime.utc(2026, 3, 4)]);
      expect(event.isMultiDay(_zone), isFalse);
      expect(event.spanDayCount(_zone), 1);
    });

    test('an event ending exactly at midnight stays on its own day', () {
      // 22:00 + 2h = 00:00 the next day. One evening, not two days.
      final event = _event(
        time: _at(2026, 3, 4, 22),
        duration: const Duration(hours: 2),
      );

      expect(event.spannedDays(_zone), [DateTime.utc(2026, 3, 4)]);
      expect(event.isMultiDay(_zone), isFalse);
    });

    test('an event crossing midnight touches both days', () {
      // 23:00 + 2h = 01:00 the next day.
      final event = _event(
        time: _at(2026, 3, 4, 23),
        duration: const Duration(hours: 2),
      );

      expect(event.spannedDays(_zone), [
        DateTime.utc(2026, 3, 4),
        DateTime.utc(2026, 3, 5),
      ]);
      expect(event.isMultiDay(_zone), isTrue);
    });

    test('a zero duration still yields the start day', () {
      final event = _event(time: _at(2026, 3, 4), duration: Duration.zero);

      expect(event.spannedDays(_zone), [DateTime.utc(2026, 3, 4)]);
    });
  });

  group('multi-day events', () {
    test('covers every day from start through end inclusive', () {
      // 4 March 09:00 → 7 March 17:00.
      final event = _event(
        time: _at(2026, 3, 4),
        duration: const Duration(days: 3, hours: 8),
      );

      expect(event.spannedDays(_zone), [
        DateTime.utc(2026, 3, 4),
        DateTime.utc(2026, 3, 5),
        DateTime.utc(2026, 3, 6),
        DateTime.utc(2026, 3, 7),
      ]);
      expect(event.spanDayCount(_zone), 4);
    });

    test('a whole-day-long event covers one day, not two', () {
      // 00:00 + 24h = 00:00 next day, exclusive.
      final event = _event(
        time: _at(2026, 3, 4, 0),
        duration: const Duration(hours: 24),
      );

      expect(event.spannedDays(_zone), [DateTime.utc(2026, 3, 4)]);
    });

    test('spans a month boundary', () {
      final event = _event(
        time: _at(2026, 3, 30),
        duration: const Duration(days: 3),
      );

      expect(event.spannedDays(_zone), [
        DateTime.utc(2026, 3, 30),
        DateTime.utc(2026, 3, 31),
        DateTime.utc(2026, 4, 1),
        DateTime.utc(2026, 4, 2),
      ]);
    });

    test('spans a year boundary', () {
      final event = _event(
        time: _at(2026, 12, 31),
        duration: const Duration(days: 1),
      );

      expect(event.spannedDays(_zone), [
        DateTime.utc(2026, 12, 31),
        DateTime.utc(2027, 1, 1),
      ]);
    });

    test('is capped so a mistyped end date cannot explode the calendar', () {
      final event = _event(
        time: _at(2026, 1, 1),
        duration: const Duration(days: 5000),
      );

      expect(event.spanDayCount(_zone), DurationConstants.maxSpanDays);
    });
  });

  group('time zones', () {
    test('days are the event zone\'s days, not UTC\'s', () {
      // 22:00 in New York on 4 March is already 03:00 UTC on 5 March. Reading
      // the span in UTC would put this event on the wrong date entirely.
      final event = _event(
        time: _at(2026, 3, 4, 22),
        duration: const Duration(minutes: 30),
      );

      expect(event.spannedDays(_zone), [DateTime.utc(2026, 3, 4)]);
    });

    test('the same instant can span different dates in different zones', () {
      final event = _event(
        time: _at(2026, 3, 4, 22),
        duration: const Duration(minutes: 30),
        timeZone: null,
      );

      expect(event.spannedDays('America/New_York'), [DateTime.utc(2026, 3, 4)]);
      expect(event.spannedDays('Asia/Tokyo'), [DateTime.utc(2026, 3, 5)]);
    });

    test('an event with no zone uses the supplied fallback', () {
      final event = _event(time: _at(2026, 3, 4), timeZone: null);

      expect(event.spannedDays('UTC'), isNotEmpty);
    });

    test('a span crossing the spring DST transition keeps its end date', () {
      // US DST springs forward on 8 March 2026. A 09:00 start on 7 March
      // running three days should still end on 10 March, not 9 March.
      final event = _event(
        time: _at(2026, 3, 7),
        duration: const Duration(days: 3),
      );
      final days = event.spannedDays(_zone);

      expect(days.first, DateTime.utc(2026, 3, 7));
      expect(days.last, DateTime.utc(2026, 3, 10));
      expect(days, hasLength(4));
    });
  });
}
