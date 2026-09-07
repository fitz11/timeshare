// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';

void main() {
  group('formatDuration', () {
    test('shows minutes alone under an hour', () {
      expect(formatDuration(const Duration(minutes: 45)), '45m');
      expect(formatDuration(const Duration(minutes: 5)), '5m');
    });

    test('drops the minute part for a whole hour', () {
      expect(formatDuration(const Duration(hours: 1)), '1h');
      expect(formatDuration(const Duration(hours: 24)), '24h');
    });

    test('shows both parts for a mixed duration', () {
      expect(formatDuration(const Duration(minutes: 90)), '1h 30m');
      expect(formatDuration(const Duration(hours: 2, minutes: 5)), '2h 5m');
    });

    test('handles a zero or negative duration without crashing', () {
      expect(formatDuration(Duration.zero), '0m');
      expect(formatDuration(const Duration(minutes: -10)), '0m');
    });

    test('formats every preset', () {
      for (final preset in DurationConstants.presets) {
        expect(formatDuration(preset), isNotEmpty);
      }
    });
  });

  group('formatDurationLong', () {
    test('uses singular and plural correctly', () {
      expect(formatDurationLong(const Duration(hours: 1)), '1 hour');
      expect(formatDurationLong(const Duration(hours: 2)), '2 hours');
      expect(formatDurationLong(const Duration(minutes: 1)), '1 minute');
      expect(formatDurationLong(const Duration(minutes: 30)), '30 minutes');
    });

    test('joins both parts', () {
      expect(
        formatDurationLong(const Duration(hours: 1, minutes: 30)),
        '1 hour 30 minutes',
      );
    });

    test('handles zero', () {
      expect(formatDurationLong(Duration.zero), '0 minutes');
    });
  });

  group('normalizeEventDuration', () {
    test('clamps below the minimum', () {
      expect(
        normalizeEventDuration(const Duration(minutes: 1)),
        DurationConstants.minEventDuration,
      );
    });

    test('clamps above the model maximum', () {
      expect(
        normalizeEventDuration(const Duration(days: 400)),
        DurationConstants.maxEventDuration,
      );
    });

    test('allows a multi-day duration by default', () {
      expect(
        normalizeEventDuration(const Duration(days: 3)),
        const Duration(days: 3),
      );
    });

    test('clamps to the timed ceiling when the picker asks for it', () {
      expect(
        normalizeEventDuration(
          const Duration(days: 3),
          max: DurationConstants.maxTimedDuration,
        ),
        DurationConstants.maxTimedDuration,
      );
    });

    test('drops sub-minute precision', () {
      expect(
        normalizeEventDuration(const Duration(minutes: 30, seconds: 40)),
        const Duration(minutes: 30),
      );
    });

    test('leaves an in-range value alone', () {
      expect(
        normalizeEventDuration(const Duration(minutes: 90)),
        const Duration(minutes: 90),
      );
    });

    test('every preset is already in range', () {
      for (final preset in DurationConstants.presets) {
        expect(normalizeEventDuration(preset), preset);
      }
    });
  });
}
