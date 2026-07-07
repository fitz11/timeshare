// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/converters/timestamp_converter.dart';

void main() {
  group('fromTimestamp', () {
    test('parses DateTime and ISO 8601 strings', () {
      final dateTime = DateTime(2024, 6, 15, 10, 30);
      expect(fromTimestamp(dateTime), dateTime);

      final result = fromTimestamp('2024-06-15T10:30:00.000');
      expect(result.year, 2024);
      expect(result.month, 6);
      expect(result.day, 15);
      expect(result.hour, 10);
    });

    test('parses UTC strings and preserves UTC flag', () {
      final result = fromTimestamp('2024-06-15T10:30:00.000Z');
      expect(result.isUtc, true);
      expect(result.year, 2024);
    });

    test('handles invalid and null input', () {
      expect(() => fromTimestamp('invalid'), throwsException);
      expect(fromTimestamp(null), DateTime.utc(1970, 1, 1));
      expect(fromTimestamp(12345), DateTime.utc(1970, 1, 1));
    });
  });

  group('toTimestamp', () {
    test('converts to UTC and preserves date components', () {
      final localDate = DateTime(2024, 12, 25, 14, 45, 30);
      final result = toTimestamp(localDate);
      expect(result.isUtc, true);
      expect(result.year, 2024);
      expect(result.month, 12);
      expect(result.day, 25);

      final utcDate = DateTime.utc(2024, 6, 15, 10, 30);
      expect(toTimestamp(utcDate), utcDate);
    });
  });
}
