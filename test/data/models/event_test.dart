import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/enums.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/data/models/event/event_recurrence.dart';

void main() {
  group('Event', () {
    test('constructs with defaults and all fields', () {
      final minimal = Event(
        id: 'event-1',
        name: 'Test Event',
        time: DateTime.utc(2024, 6, 15, 10, 0),
      );

      expect(minimal.id, 'event-1');
      expect(minimal.name, 'Test Event');
      expect(minimal.color, Colors.black);
      expect(minimal.shape, EventShape.circle);
      expect(minimal.recurrence, EventRecurrence.none);
      expect(minimal.recurrenceEndDate, isNull);

      final full = Event(
        id: 'event-2',
        name: 'Full Event',
        time: DateTime.utc(2024, 6, 15, 14, 30),
        attendees: ['user1', 'user2'],
        color: Colors.red,
        shape: EventShape.square,
        recurrence: EventRecurrence.weekly,
        recurrenceEndDate: DateTime.utc(2024, 12, 31),
      );

      expect(full.attendees, ['user1', 'user2']);
      expect(full.color, Colors.red);
      expect(full.shape, EventShape.square);
      expect(full.recurrence, EventRecurrence.weekly);
      expect(full.recurrenceEndDate, DateTime.utc(2024, 12, 31));
    });

    test('copyWith and equality', () {
      final original = Event(
        id: 'event-1',
        name: 'Original',
        time: DateTime.utc(2024, 6, 15),
        color: Colors.blue,
      );

      final copied = original.copyWith(name: 'Copied');
      expect(copied.name, 'Copied');
      expect(copied.id, original.id);
      expect(copied.color, original.color);

      final same = Event(
        id: 'event-1',
        name: 'Original',
        time: DateTime.utc(2024, 6, 15),
        color: Colors.blue,
      );
      expect(original, same);

      final different = Event(
        id: 'event-2',
        name: 'Other',
        time: DateTime.utc(2024, 6, 15),
      );
      expect(original, isNot(different));
    });

    test('JSON serialization roundtrip', () {
      final original = Event(
        id: 'event-1',
        name: 'Roundtrip',
        time: DateTime.utc(2024, 6, 15, 14, 30),
        attendees: ['user1'],
        color: Colors.green,
        shape: EventShape.square,
        recurrence: EventRecurrence.monthly,
      );

      final json = original.toJson();
      expect(json['id'], 'event-1');
      expect(json['name'], 'Roundtrip');
      expect(json['shape'], 'square');
      expect(json['recurrence'], 'monthly');

      final restored = Event.fromJson(json);
      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.color.toARGB32(), original.color.toARGB32());
      expect(restored.shape, original.shape);
      expect(restored.recurrence, original.recurrence);
    });

    test('fromJson deserializes shape and recurrence', () {
      final json = {
        'id': 'event-2',
        'name': 'From JSON',
        'time': '2024-06-15T10:00:00.000Z',
        'color': Colors.red.toARGB32(),
        'shape': 'rectangle',
        'recurrence': 'weekly',
      };

      final event = Event.fromJson(json);
      expect(event.shape, EventShape.square);
      expect(event.recurrence, EventRecurrence.weekly);
    });
  });
}
