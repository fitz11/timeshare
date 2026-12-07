// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';

const _zone = 'America/New_York';

/// Drives [expandedEventsMapProvider] from a fixed event list by overriding the
/// merged-events provider its chain ends at.
ProviderContainer _containerWith(List<Event> events) {
  return ProviderContainer(
    overrides: [
      eventsWithOptimisticProvider.overrideWithValue(AsyncData(events)),
    ],
  );
}

DateTime _at(int year, int month, int day, [int hour = 9]) =>
    TimeZones.fromZone(
      year: year,
      month: month,
      day: day,
      hour: hour,
      zoneName: _zone,
    );

Event _event({
  String id = 'e1',
  required DateTime time,
  Duration duration = const Duration(hours: 1),
  EventRecurrence recurrence = EventRecurrence.none,
  DateTime? recurrenceEndDate,
}) =>
    Event(
      id: id,
      name: 'Event $id',
      time: time,
      duration: duration,
      timeZone: _zone,
      recurrence: recurrence,
      recurrenceEndDate: recurrenceEndDate,
    );

void main() {
  setUpAll(TimeZones.initialize);

  group('expandedEventsMapProvider', () {
    test('files a single-day event under exactly one day', () {
      final container = _containerWith([_event(time: _at(2026, 3, 4))]);
      addTearDown(container.dispose);

      final map = container.read(expandedEventsMapProvider);

      expect(map.keys, [DateTime.utc(2026, 3, 4)]);
      expect(map[DateTime.utc(2026, 3, 4)], hasLength(1));
    });

    test('files a multi-day event under every day it covers', () {
      final container = _containerWith([
        _event(time: _at(2026, 3, 4), duration: const Duration(days: 3)),
      ]);
      addTearDown(container.dispose);

      final map = container.read(expandedEventsMapProvider);

      expect(map.keys.toSet(), {
        DateTime.utc(2026, 3, 4),
        DateTime.utc(2026, 3, 5),
        DateTime.utc(2026, 3, 6),
        DateTime.utc(2026, 3, 7),
      });
      for (final day in map.keys) {
        expect(map[day], hasLength(1), reason: '$day should hold the event');
      }
    });

    test('uses the event zone for the day key, not UTC', () {
      // 22:00 in New York is already the next day in UTC. Filing by the raw
      // instant would put this event on the 5th.
      final container = _containerWith([
        _event(time: _at(2026, 3, 4, 22), duration: const Duration(minutes: 30)),
      ]);
      addTearDown(container.dispose);

      expect(
        container.read(expandedEventsMapProvider).keys,
        [DateTime.utc(2026, 3, 4)],
      );
    });

    test('expands a recurring multi-day event across each occurrence', () {
      final container = _containerWith([
        _event(
          time: _at(2026, 3, 2),
          duration: const Duration(days: 2),
          recurrence: EventRecurrence.weekly,
          recurrenceEndDate: _at(2026, 3, 17),
        ),
      ]);
      addTearDown(container.dispose);

      final map = container.read(expandedEventsMapProvider);

      // Three occurrences (2, 9, 16 March), each covering three days.
      for (final start in [2, 9, 16]) {
        for (final offset in [0, 1, 2]) {
          expect(
            map[DateTime.utc(2026, 3, start + offset)],
            isNotNull,
            reason: 'March ${start + offset} should be covered',
          );
        }
      }
    });

    test('caps the day-cells one event may claim', () {
      final container = _containerWith([
        _event(
          time: _at(2026, 1, 1),
          duration: const Duration(days: 30),
          recurrence: EventRecurrence.daily,
          recurrenceEndDate: _at(2027, 1, 1),
        ),
      ]);
      addTearDown(container.dispose);

      final map = container.read(expandedEventsMapProvider);
      final entries =
          map.values.fold<int>(0, (sum, list) => sum + list.length);

      // Uncapped this would be ~11,000 entries; the budget stops it exactly at
      // the ceiling, which also proves the cap actually engaged.
      expect(entries, DurationConstants.maxExpandedDayEntries);
    });

    test('two events on the same day share that day\'s bucket', () {
      final container = _containerWith([
        _event(id: 'a', time: _at(2026, 3, 4)),
        _event(id: 'b', time: _at(2026, 3, 4, 14)),
      ]);
      addTearDown(container.dispose);

      expect(
        container.read(expandedEventsMapProvider)[DateTime.utc(2026, 3, 4)],
        hasLength(2),
      );
    });
  });

  group('visibleEventsProvider', () {
    test('lists a multi-day event once, not once per day', () {
      final container = _containerWith([
        _event(time: _at(2026, 3, 4), duration: const Duration(days: 6)),
      ]);
      addTearDown(container.dispose);
      container.read(afterTodayFilterProvider.notifier).set(false);

      final visible = container.read(visibleEventsProvider);

      expect(visible.list, hasLength(1));
      // The map still carries it on every day so the markers all render.
      expect(visible.map.keys, hasLength(7));
    });

    test('selecting a middle day shows the event that started earlier', () {
      final container = _containerWith([
        _event(time: _at(2026, 3, 4), duration: const Duration(days: 3)),
      ]);
      addTearDown(container.dispose);

      container
          .read(selectedDayProvider.notifier)
          .select(DateTime.utc(2026, 3, 6));
      final visible = container.read(visibleEventsProvider);

      expect(visible.list, hasLength(1));
      expect(visible.list.single.id, 'e1');
    });

    test('keeps recurring occurrences distinct while de-duplicating days', () {
      final container = _containerWith([
        _event(
          time: _at(2026, 3, 2),
          duration: const Duration(days: 2),
          recurrence: EventRecurrence.weekly,
          recurrenceEndDate: _at(2026, 3, 17),
        ),
      ]);
      addTearDown(container.dispose);
      container.read(afterTodayFilterProvider.notifier).set(false);

      final visible = container.read(visibleEventsProvider);

      // Occurrences share an id and differ by start time, so all three survive
      // de-duplication even though each spans several days.
      expect(visible.list, hasLength(3));
      expect(visible.list.map((e) => e.id).toSet(), {'e1'});
      expect(visible.list.map((e) => e.time).toSet(), hasLength(3));
    });

    test('the list is ordered by start time', () {
      final container = _containerWith([
        _event(id: 'late', time: _at(2026, 3, 10)),
        _event(id: 'early', time: _at(2026, 3, 4), duration: const Duration(days: 2)),
      ]);
      addTearDown(container.dispose);
      container.read(afterTodayFilterProvider.notifier).set(false);

      final visible = container.read(visibleEventsProvider);

      expect(visible.list.map((e) => e.id).toList(), ['early', 'late']);
    });
  });

  group('markerEventsMapProvider', () {
    test('marks every day of a multi-day event', () {
      final container = _containerWith([
        _event(time: _at(2026, 3, 4), duration: const Duration(days: 3)),
      ]);
      addTearDown(container.dispose);
      container.read(afterTodayFilterProvider.notifier).set(false);

      expect(container.read(markerEventsMapProvider).keys, hasLength(4));
    });
  });
  group('all-day events', () {
    Event allDay({
      String id = 'h1',
      required DateTime date,
      int days = 1,
      EventRecurrence recurrence = EventRecurrence.none,
      DateTime? recurrenceEndDate,
    }) => Event(
      id: id,
      name: 'Holiday $id',
      time: AllDayDates.start(date),
      duration: AllDayDates.duration(days),
      // Deliberately the zone furthest from UTC on the "previous day"
      // side: a midnight-UTC instant read here would land on the 24th.
      timeZone: 'Pacific/Pago_Pago',
      allDay: true,
      recurrence: recurrence,
      recurrenceEndDate: recurrenceEndDate,
    );

    test('is filed under its own date, not the zone-shifted one', () {
      // Midnight UTC is still the previous evening in both the event's zone
      // and the default (New York); an all-day event must ignore both.
      final container = _containerWith([
        allDay(date: DateTime.utc(2026, 12, 25)),
      ]);
      addTearDown(container.dispose);

      expect(container.read(expandedEventsMapProvider).keys, [
        DateTime.utc(2026, 12, 25),
      ]);
    });

    test('a multi-day all-day event is filed under each of its dates', () {
      final container = _containerWith([
        allDay(date: DateTime.utc(2026, 12, 24), days: 3),
      ]);
      addTearDown(container.dispose);

      expect(container.read(expandedEventsMapProvider).keys.toSet(), {
        DateTime.utc(2026, 12, 24),
        DateTime.utc(2026, 12, 25),
        DateTime.utc(2026, 12, 26),
      });
    });

    test('is listed once and shares a day with timed events', () {
      final container = _containerWith([
        allDay(date: DateTime.utc(2026, 3, 4), days: 2),
        _event(id: 'meeting', time: _at(2026, 3, 4, 14)),
      ]);
      addTearDown(container.dispose);
      container.read(afterTodayFilterProvider.notifier).set(false);

      final visible = container.read(visibleEventsProvider);

      expect(visible.list, hasLength(2));
      expect(visible.map[DateTime.utc(2026, 3, 4)], hasLength(2));
      expect(visible.map[DateTime.utc(2026, 3, 5)], hasLength(1));
    });

    test('weekly recurrence keeps every occurrence on its date', () {
      final container = _containerWith([
        allDay(
          date: DateTime.utc(2027, 1, 4),
          recurrence: EventRecurrence.weekly,
          recurrenceEndDate: DateTime.utc(2027, 1, 25),
        ),
      ]);
      addTearDown(container.dispose);

      expect(container.read(expandedEventsMapProvider).keys.toSet(), {
        DateTime.utc(2027, 1, 4),
        DateTime.utc(2027, 1, 11),
        DateTime.utc(2027, 1, 18),
        DateTime.utc(2027, 1, 25),
      });
    });

    test('monthly recurrence stays at midnight UTC', () {
      // Monthly/yearly expansion rebuilds each date from its fields. Doing that
      // with the local DateTime constructor would reinterpret midnight in the
      // device zone and shift occurrences off their date.
      final container = _containerWith([
        allDay(
          date: DateTime.utc(2027, 1, 15),
          recurrence: EventRecurrence.monthly,
          recurrenceEndDate: DateTime.utc(2027, 4, 15),
        ),
      ]);
      addTearDown(container.dispose);

      final map = container.read(expandedEventsMapProvider);

      expect(map.keys.toSet(), {
        DateTime.utc(2027, 1, 15),
        DateTime.utc(2027, 2, 15),
        DateTime.utc(2027, 3, 15),
        DateTime.utc(2027, 4, 15),
      });
      for (final occurrence in map.values.expand((list) => list)) {
        expect(occurrence.time.isUtc, isTrue);
        expect(occurrence.time.hour, 0);
      }
    });

    test('yearly recurrence stays at midnight UTC', () {
      final container = _containerWith([
        allDay(
          date: DateTime.utc(2026, 7, 4),
          recurrence: EventRecurrence.yearly,
          recurrenceEndDate: DateTime.utc(2027, 7, 4),
        ),
      ]);
      addTearDown(container.dispose);

      final occurrences = container
          .read(expandedEventsMapProvider)
          .values
          .expand((list) => list)
          .toList();

      expect(occurrences.map((e) => e.time).toSet(), {
        DateTime.utc(2026, 7, 4),
        DateTime.utc(2027, 7, 4),
      });
    });
  });

  group('timed monthly recurrence', () {
    test('keeps occurrences as UTC instants', () {
      final container = _containerWith([
        _event(
          time: DateTime.utc(2027, 1, 15, 14),
          recurrence: EventRecurrence.monthly,
          recurrenceEndDate: DateTime.utc(2027, 3, 31),
        ),
      ]);
      addTearDown(container.dispose);

      final times = container
          .read(expandedEventsMapProvider)
          .values
          .expand((list) => list)
          .map((e) => e.time)
          .toSet();

      expect(times, {
        DateTime.utc(2027, 1, 15, 14),
        DateTime.utc(2027, 2, 15, 14),
        DateTime.utc(2027, 3, 15, 14),
      });
    });
  });
}
