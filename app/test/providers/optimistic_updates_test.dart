// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/exceptions/conflict_exception.dart';
import 'package:timeshare/data/models/calendar/calendar.dart';
import 'package:timeshare/data/models/event/event.dart';

void main() {
  group('ConflictException', () {
    test('stores versions and server data for retry', () {
      final serverEvent = Event(
        id: 'event-1',
        name: 'Updated Event',
        time: DateTime.now(),
        version: 3,
      );

      final exception = ConflictException(
        message: 'Event was modified',
        localVersion: 1,
        serverVersion: 3,
        serverData: serverEvent,
      );

      expect(exception.localVersion, equals(1));
      expect(exception.serverVersion, equals(3));
      expect(exception.message, contains('modified'));
      expect(exception.serverData, isA<Event>());
      expect((exception.serverData as Event).name, equals('Updated Event'));
      expect((exception.serverData as Event).version, equals(3));
    });

    test('toString includes version info', () {
      final exception = ConflictException(
        message: 'Event was modified',
        localVersion: 1,
        serverVersion: 3,
      );

      final str = exception.toString();
      expect(str, contains('v1'));
      expect(str, contains('v3'));
    });
  });

  group('Version field serialization', () {
    test('Calendar version defaults, serializes, and round-trips', () {
      final calendar = Calendar(
        id: 'cal-1',
        owner: 'user-1',
        name: 'Test Calendar',
      );
      expect(calendar.version, equals(1));

      final withVersion = Calendar(
        id: 'cal-1',
        owner: 'user-1',
        name: 'Test Calendar',
        version: 5,
      );
      expect(withVersion.version, equals(5));
      expect(withVersion.toJson()['version'], equals(5));

      final fromJson = Calendar.fromJson({
        'id': 'cal-1',
        'owner': 'user-1',
        'name': 'Test Calendar',
        'version': 5,
      });
      expect(fromJson.version, equals(5));
    });

    test('Event version defaults, serializes, and round-trips', () {
      final event = Event(
        id: 'event-1',
        name: 'Test Event',
        time: DateTime.now(),
      );
      expect(event.version, equals(1));

      final withVersion = Event(
        id: 'event-1',
        name: 'Test Event',
        time: DateTime.now(),
        version: 7,
      );
      expect(withVersion.version, equals(7));
      expect(withVersion.toJson()['version'], equals(7));

      final fromJson = Event.fromJson({
        'id': 'event-1',
        'name': 'Test Event',
        'time': DateTime.now().toIso8601String(),
        'version': 6,
      });
      expect(fromJson.version, equals(6));
    });
  });

  group('Version copyWith', () {
    test('Calendar copyWith preserves and updates version', () {
      final calendar = Calendar(
        id: 'cal-1',
        owner: 'user-1',
        name: 'Test Calendar',
        version: 5,
      );

      expect(calendar.copyWith(name: 'New Name').version, equals(5));
      expect(calendar.copyWith(version: 6).version, equals(6));
    });

    test('Event copyWith preserves and updates version', () {
      final event = Event(
        id: 'event-1',
        name: 'Test Event',
        time: DateTime.now(),
        version: 3,
      );

      expect(event.copyWith(name: 'New Event Name').version, equals(3));
      expect(event.copyWith(version: 4).version, equals(4));
    });
  });
}
