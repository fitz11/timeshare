import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/enums.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/providers/cal/cal_providers.dart';

import '../fixtures/test_data.dart';
import '../mocks/mock_providers.dart';

void main() {
  group('calendarRepositoryProvider', () {
    test('provides a CalendarRepository instance', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final repo = container.read(calendarRepositoryProvider);
      expect(repo, isNotNull);
    });
  });

  group('calendarsProvider', () {
    test('streams calendars from repository', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final calendarsAsync = container.read(calendarsProvider);
      expect(calendarsAsync.isLoading || calendarsAsync.hasValue, true);
    });
  });

  group('SelectedDay', () {
    test('select and clear', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(selectedDayProvider), isNull);

      final targetDay = DateTime.utc(2024, 6, 15);
      container.read(selectedDayProvider.notifier).select(targetDay);
      expect(container.read(selectedDayProvider), targetDay);

      container.read(selectedDayProvider.notifier).clear();
      expect(container.read(selectedDayProvider), isNull);
    });
  });

  group('AfterTodayFilter', () {
    test('initializes to true and supports toggle and set', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(afterTodayFilterProvider), true);

      container.read(afterTodayFilterProvider.notifier).toggle();
      expect(container.read(afterTodayFilterProvider), false);

      container.read(afterTodayFilterProvider.notifier).set(true);
      expect(container.read(afterTodayFilterProvider), true);
    });
  });

  group('InteractionModeState', () {
    test('initializes to normal and supports mode changes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(interactionModeStateProvider), InteractionMode.normal);

      container.read(interactionModeStateProvider.notifier).setCopy();
      expect(container.read(interactionModeStateProvider), InteractionMode.copy);

      container.read(interactionModeStateProvider.notifier).setNormal();
      expect(container.read(interactionModeStateProvider), InteractionMode.normal);

      container.read(interactionModeStateProvider.notifier).setDelete();
      expect(container.read(interactionModeStateProvider), InteractionMode.delete);

      container.read(interactionModeStateProvider.notifier).setMode(InteractionMode.copy);
      expect(container.read(interactionModeStateProvider), InteractionMode.copy);
    });
  });

  group('CopyEventState', () {
    test('stores and clears event', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(copyEventStateProvider), isNull);

      container.read(copyEventStateProvider.notifier).set(TestData.testEvent);
      final event = container.read(copyEventStateProvider);
      expect(event, isNotNull);
      expect(event!.name, TestData.testEvent.name);

      container.read(copyEventStateProvider.notifier).clear();
      expect(container.read(copyEventStateProvider), isNull);
    });
  });

  group('visibleEventsProvider', () {
    test('VisibleEvents equality and construction', () {
      final event = Event(
        id: 'test-event-1',
        name: 'Test',
        time: DateTime.utc(2024, 6, 15),
        calendarId: 'cal1',
      );

      final visible = VisibleEvents(
        map: {DateTime.utc(2024, 6, 15): [event]},
        list: [event],
      );

      expect(visible.map, isA<Map<DateTime, List<Event>>>());
      expect(visible.list, isA<List<Event>>());
      expect(visible.map.length, 1);
      expect(visible.list.length, 1);

      // Equality
      final same = VisibleEvents(
        map: {DateTime.utc(2024, 6, 15): [event]},
        list: [event],
      );
      expect(visible, same);

      const empty = VisibleEvents(map: {}, list: []);
      expect(empty.map, isEmpty);
      expect(empty.list, isEmpty);
    });
  });

  group('markerEventsMapProvider', () {
    test('returns all events when afterToday is off', () {
      final pastEvent = Event(
        id: 'past',
        name: 'Past',
        time: DateTime.utc(2020, 1, 1),
        calendarId: 'cal1',
      );
      final futureEvent = Event(
        id: 'future',
        name: 'Future',
        time: DateTime.utc(2099, 1, 1),
        calendarId: 'cal1',
      );

      final eventMap = {
        DateTime.utc(2020, 1, 1): [pastEvent],
        DateTime.utc(2099, 1, 1): [futureEvent],
      };

      final container = ProviderContainer(
        overrides: [
          expandedEventsMapProvider.overrideWithValue(eventMap),
        ],
      );
      addTearDown(container.dispose);

      // Turn off afterToday filter
      container.read(afterTodayFilterProvider.notifier).set(false);

      final markers = container.read(markerEventsMapProvider);
      expect(markers.length, 2);
    });

    test('filters past events when afterToday is on', () {
      final pastEvent = Event(
        id: 'past',
        name: 'Past',
        time: DateTime.utc(2020, 1, 1),
        calendarId: 'cal1',
      );
      final futureEvent = Event(
        id: 'future',
        name: 'Future',
        time: DateTime.utc(2099, 1, 1),
        calendarId: 'cal1',
      );

      final eventMap = {
        DateTime.utc(2020, 1, 1): [pastEvent],
        DateTime.utc(2099, 1, 1): [futureEvent],
      };

      final container = ProviderContainer(
        overrides: [
          expandedEventsMapProvider.overrideWithValue(eventMap),
        ],
      );
      addTearDown(container.dispose);

      // afterToday defaults to true
      final markers = container.read(markerEventsMapProvider);
      expect(markers.length, 1);
      expect(markers.containsKey(DateTime.utc(2099, 1, 1)), true);
      expect(markers.containsKey(DateTime.utc(2020, 1, 1)), false);
    });
  });
}
