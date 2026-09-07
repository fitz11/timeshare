// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';

void main() {
  setUpAll(TimeZones.initialize);

  group('fromZone', () {
    test('reads a wall-clock time as standard time in winter', () {
      // 9am on 15 January in New York is EST (UTC-5) → 14:00 UTC.
      final instant = TimeZones.fromZone(
        year: 2026,
        month: 1,
        day: 15,
        hour: 9,
        zoneName: 'America/New_York',
      );

      expect(instant, DateTime.utc(2026, 1, 15, 14));
    });

    test('applies daylight saving in summer for the same wall-clock time', () {
      // 9am on 15 July in New York is EDT (UTC-4) → 13:00 UTC. Same local
      // reading as the winter case, one hour earlier in absolute terms — the
      // whole reason the zone name is stored instead of a fixed offset.
      final instant = TimeZones.fromZone(
        year: 2026,
        month: 7,
        day: 15,
        hour: 9,
        zoneName: 'America/New_York',
      );

      expect(instant, DateTime.utc(2026, 7, 15, 13));
    });

    test('is the identity for UTC', () {
      final instant = TimeZones.fromZone(
        year: 2026,
        month: 3,
        day: 4,
        hour: 9,
        minute: 30,
        zoneName: 'UTC',
      );

      expect(instant, DateTime.utc(2026, 3, 4, 9, 30));
    });

    test('falls back to UTC for an unknown zone', () {
      final instant = TimeZones.fromZone(
        year: 2026,
        month: 3,
        day: 4,
        hour: 9,
        zoneName: 'Mars/Olympus_Mons',
      );

      expect(instant, DateTime.utc(2026, 3, 4, 9));
    });
  });

  group('toZone', () {
    test('renders an instant as local wall-clock time', () {
      final local = TimeZones.toZone(
        DateTime.utc(2026, 1, 15, 14),
        'America/New_York',
      );

      expect(local.hour, 9);
      expect(local.day, 15);
    });

    test('round-trips a wall-clock time through the stored instant', () {
      const zone = 'Europe/Paris';
      final instant = TimeZones.fromZone(
        year: 2026,
        month: 6,
        day: 10,
        hour: 18,
        minute: 45,
        zoneName: zone,
      );

      final local = TimeZones.toZone(instant, zone);

      expect(local.hour, 18);
      expect(local.minute, 45);
      expect(local.day, 10);
    });

    test('shows the same instant at different clock times in two zones', () {
      final instant = DateTime.utc(2026, 1, 15, 14);

      expect(TimeZones.toZone(instant, 'America/New_York').hour, 9);
      expect(TimeZones.toZone(instant, 'Europe/London').hour, 14);
      expect(TimeZones.toZone(instant, 'Asia/Tokyo').hour, 23);
    });
  });

  group('offsetLabel', () {
    test('reports standard time in winter and daylight time in summer', () {
      expect(
        TimeZones.offsetLabel('America/New_York',
            instant: DateTime.utc(2026, 1, 15)),
        'UTC-05:00',
      );
      expect(
        TimeZones.offsetLabel('America/New_York',
            instant: DateTime.utc(2026, 7, 15)),
        'UTC-04:00',
      );
    });

    test('formats a half-hour offset', () {
      expect(
        TimeZones.offsetLabel('Asia/Kolkata', instant: DateTime.utc(2026, 1, 1)),
        'UTC+05:30',
      );
    });

    test('formats UTC itself with a positive zero offset', () {
      expect(
        TimeZones.offsetLabel('UTC', instant: DateTime.utc(2026, 1, 1)),
        'UTC+00:00',
      );
    });
  });

  group('displayName', () {
    test('splits region and city, replacing underscores', () {
      expect(TimeZones.displayName('America/New_York'), 'New York (America)');
      expect(TimeZones.displayName('Europe/Paris'), 'Paris (Europe)');
    });

    test('leaves a bare zone name alone', () {
      expect(TimeZones.displayName('UTC'), 'UTC');
    });

    test('uses the last segment of a three-part zone', () {
      expect(
        TimeZones.displayName('America/Argentina/Buenos_Aires'),
        'Buenos Aires (America)',
      );
    });
  });

  group('isValid', () {
    test('accepts every zone offered in the picker', () {
      for (final zone in TimeZoneConstants.commonZones) {
        expect(TimeZones.isValid(zone), isTrue, reason: '$zone should resolve');
      }
    });

    test('rejects a name that is not in the database', () {
      expect(TimeZones.isValid('Not/A_Zone'), isFalse);
    });
  });

  test('the default zone is a real, DST-observing US Eastern zone', () {
    expect(TimeZoneConstants.defaultZone, 'America/New_York');
    expect(TimeZones.isValid(TimeZoneConstants.defaultZone), isTrue);
  });
}
