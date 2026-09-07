// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';

void main() {
  setUpAll(TimeZones.initialize);

  group('duration', () {
    test('defaults to one hour when not supplied', () {
      final event = Event(id: 'e1', name: 'Standup', time: DateTime.utc(2026));

      expect(event.duration, DurationConstants.defaultEventDuration);
    });

    test('endTime is the start plus the duration', () {
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 3, 4, 9, 30),
        duration: const Duration(minutes: 45),
      );

      expect(event.endTime, DateTime.utc(2026, 3, 4, 10, 15));
    });

    test('serialises as whole minutes under durationMinutes', () {
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 3, 4),
        duration: const Duration(hours: 1, minutes: 30),
      );

      expect(event.toJson()['durationMinutes'], 90);
    });

    test('deserialises durationMinutes back to a Duration', () {
      final event = Event.fromJson({
        'id': 'e1',
        'name': 'Standup',
        'time': '2026-03-04T09:30:00Z',
        'durationMinutes': 25,
      });

      expect(event.duration, const Duration(minutes: 25));
    });

    test('an event from the API without the field gets the default', () {
      // Every event created before durations existed comes back like this.
      final event = Event.fromJson({
        'id': 'legacy',
        'name': 'Old event',
        'time': '2026-03-04T09:30:00Z',
      });

      expect(event.duration, DurationConstants.defaultEventDuration);
    });

    test('a non-positive duration falls back rather than vanishing', () {
      final event = Event.fromJson({
        'id': 'e1',
        'name': 'Broken',
        'time': '2026-03-04T09:30:00Z',
        'durationMinutes': 0,
      });

      expect(event.duration, DurationConstants.defaultEventDuration);
    });

    test('round-trips through JSON', () {
      final original = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 3, 4, 9, 30),
        duration: const Duration(minutes: 90),
        timeZone: 'Europe/Paris',
      );

      final restored = Event.fromJson(original.toJson());

      expect(restored.duration, original.duration);
      expect(restored.timeZone, original.timeZone);
    });
  });

  group('timeZone', () {
    test('is null for an event created without one', () {
      final event = Event(id: 'e1', name: 'Standup', time: DateTime.utc(2026));

      expect(event.timeZone, isNull);
    });

    test('resolvedTimeZone falls back when the event has none', () {
      final event = Event(id: 'e1', name: 'Standup', time: DateTime.utc(2026));

      expect(event.resolvedTimeZone('America/Chicago'), 'America/Chicago');
    });

    test('resolvedTimeZone prefers the event\'s own zone', () {
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026),
        timeZone: 'Asia/Tokyo',
      );

      expect(event.resolvedTimeZone('America/Chicago'), 'Asia/Tokyo');
    });

    test('localStart reads the instant in the event zone', () {
      // 14:00 UTC is 09:00 in New York in January.
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 1, 15, 14),
        timeZone: 'America/New_York',
      );

      expect(event.localStart(TimeZoneConstants.defaultZone).hour, 9);
    });

    test('localEnd accounts for the duration', () {
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 1, 15, 14),
        duration: const Duration(minutes: 30),
        timeZone: 'America/New_York',
      );

      final end = event.localEnd(TimeZoneConstants.defaultZone);
      expect(end.hour, 9);
      expect(end.minute, 30);
    });

    test('the same instant reads differently in two zones', () {
      final event = Event(
        id: 'e1',
        name: 'Standup',
        time: DateTime.utc(2026, 1, 15, 14),
      );

      expect(event.localStart('America/New_York').hour, 9);
      expect(event.localStart('Asia/Tokyo').hour, 23);
    });
  });

  group('DurationConverter', () {
    const converter = DurationConverter();

    test('converts minutes both ways', () {
      expect(converter.fromJson(90), const Duration(minutes: 90));
      expect(converter.toJson(const Duration(hours: 2)), 120);
    });

    test('substitutes the default for a non-positive value', () {
      expect(converter.fromJson(0), DurationConstants.defaultEventDuration);
      expect(converter.fromJson(-30), DurationConstants.defaultEventDuration);
    });

    test('truncates sub-minute precision on the way out', () {
      expect(converter.toJson(const Duration(minutes: 30, seconds: 45)), 30);
    });
  });
}
