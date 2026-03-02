import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/models/calendar/calendar.dart';

void main() {
  group('Calendar', () {
    test('constructs with defaults and serializes', () {
      final calendar = Calendar(
        id: 'cal1',
        owner: 'user123',
        name: 'Test Calendar',
      );

      expect(calendar.id, 'cal1');
      expect(calendar.owner, 'user123');
      expect(calendar.name, 'Test Calendar');
      expect(calendar.sharedWith, isEmpty);

      final withShared = Calendar(
        id: 'cal1',
        owner: 'user123',
        name: 'Shared Calendar',
        sharedWith: {'user456', 'user789'},
      );
      expect(withShared.sharedWith.length, 2);
      expect(withShared.sharedWith.contains('user456'), true);

      final json = withShared.toJson();
      expect(json['id'], 'cal1');
      expect(json['owner'], 'user123');

      final fromJson = Calendar.fromJson({
        'id': 'cal1',
        'owner': 'user123',
        'name': 'From JSON',
        'sharedWith': <String>[],
      });
      expect(fromJson.name, 'From JSON');
    });

    test('copyWith and equality', () {
      final original = Calendar(
        id: 'cal1',
        owner: 'user123',
        name: 'Original',
      );

      final copied = original.copyWith(name: 'Copied');
      expect(copied.name, 'Copied');
      expect(copied.id, original.id);

      final same = Calendar(
        id: 'cal1',
        owner: 'user123',
        name: 'Original',
      );
      expect(original, same);
    });
  });

  group('Calendar.daysInRange', () {
    test('generates days in range', () {
      final first = DateTime.utc(2024, 6, 10);
      final last = DateTime.utc(2024, 6, 15);

      final days = Calendar.daysInRange(first, last);

      expect(days.length, 6);
      expect(days.first, DateTime.utc(2024, 6, 10));
      expect(days.last, DateTime.utc(2024, 6, 15));
    });

    test('handles single day', () {
      final date = DateTime.utc(2024, 6, 15);

      final days = Calendar.daysInRange(date, date);

      expect(days.length, 1);
      expect(days.first, date);
    });
  });
}
