// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'events_stream_providers.dart';
import 'optimistic_providers.dart';
import 'ui_state_providers.dart';
import '../shared/optimistic_merger.dart';
import '../user/preferences_providers.dart';

// ============================================================================
// EVENTS WITH OPTIMISTIC
// ============================================================================

/// Events with optimistic updates merged in.
/// Use this instead of eventsForSelectedCalendarsProvider for UI that should show optimistic state.
final eventsWithOptimisticProvider = Provider<AsyncValue<List<Event>>>((ref) {
  ref.keepAlive();
  final eventsAsync = ref.watch(eventsForSelectedCalendarsProvider);
  final optimistic = ref.watch(optimisticEventsProvider);

  return eventsAsync.when(
    data: (events) => AsyncData(mergeOptimisticState(
      serverData: events,
      optimistic: optimistic,
      getId: (e) => e.id,
    )),
    loading: () => optimistic.pending.isNotEmpty
        ? AsyncData(optimistic.pending)
        : const AsyncLoading(),
    error: (e, st) => AsyncError(e, st),
  );
});

// ============================================================================
// VISIBLE EVENTS
// ============================================================================

/// Data class for visible events (replaces separate map and list providers).
class VisibleEvents {
  final Map<DateTime, List<Event>> map;
  final List<Event> list;

  const VisibleEvents({required this.map, required this.list});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! VisibleEvents) return false;

    if (list.length != other.list.length) return false;
    for (int i = 0; i < list.length; i++) {
      if (list[i] != other.list[i]) return false;
    }

    if (map.keys.length != other.map.keys.length) return false;
    if (!map.keys.toSet().containsAll(other.map.keys)) return false;

    for (final key in map.keys) {
      final thisList = map[key]!;
      final otherList = other.map[key]!;
      if (thisList.length != otherList.length) return false;
      for (int i = 0; i < thisList.length; i++) {
        if (thisList[i] != otherList[i]) return false;
      }
    }

    return true;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(list),
        Object.hashAll(map.keys),
      );
}

/// Expanded events map - memoized recurrence and multi-day expansion.
/// Only recomputes when events actually change, not on filter/day changes.
///
/// An event is filed under **every** calendar day it touches, so a multi-day
/// event appears on each of its days rather than only the first. Days come from
/// the event's own time zone, so an event late on the 4th stays on the 4th
/// instead of drifting to the 5th for viewers whose UTC offset has already
/// rolled over.
final expandedEventsMapProvider = Provider<Map<DateTime, List<Event>>>((ref) {
  ref.keepAlive();
  final eventsAsync = ref.watch(eventsWithOptimisticProvider);
  final events = eventsAsync.value ?? [];
  final fallbackZone = ref.watch(defaultTimeZoneProvider);

  final horizon = DateTime.now().add(AppDurations.eventHorizon);
  final eventMap = <DateTime, List<Event>>{};

  for (final event in events) {
    final occurrences = event.recurrence == EventRecurrence.none
        ? [event]
        : _expandRecurrence(event, horizon);

    // Budget the day-cells one event may claim across all its occurrences. A
    // daily-recurring event that also spans a month would otherwise generate
    // tens of thousands of entries and stall the calendar.
    var budget = DurationConstants.maxExpandedDayEntries;

    for (final occurrence in occurrences) {
      for (final day in occurrence.spannedDays(fallbackZone)) {
        if (budget <= 0) break;
        budget--;
        eventMap.update(
          day,
          (existing) => [...existing, occurrence],
          ifAbsent: () => [occurrence],
        );
      }
      if (budget <= 0) break;
    }
  }

  return eventMap;
});

/// Events map for calendar markers — applies afterToday filter but NOT
/// selectedDay filter so all relevant day-dots remain visible.
final markerEventsMapProvider = Provider<Map<DateTime, List<Event>>>((ref) {
  final eventMap = ref.watch(expandedEventsMapProvider);
  final afterToday = ref.watch(afterTodayFilterProvider);
  if (!afterToday) return eventMap;
  final today = normalizeDate(DateTime.now());
  return Map.fromEntries(
    eventMap.entries.where(
        (e) => e.key.isAfter(today) || e.key.isAtSameMomentAs(today)),
  );
});

/// Consolidated visible events - uses memoized expanded map.
/// Filtering is O(n), not O(n × 365) on day/filter changes.
final visibleEventsProvider = Provider<VisibleEvents>((ref) {
  ref.keepAlive();
  final eventMap = ref.watch(expandedEventsMapProvider);
  final selectedDay = ref.watch(selectedDayProvider);
  final afterToday = ref.watch(afterTodayFilterProvider);
  return _filterVisibleEvents(eventMap, selectedDay, afterToday);
});

VisibleEvents _filterVisibleEvents(
  Map<DateTime, List<Event>> eventMap,
  DateTime? selectedDay,
  bool afterToday,
) {
  // Use normalizeDate for UTC consistency with event map keys
  final today = normalizeDate(DateTime.now());
  Map<DateTime, List<Event>> filteredMap;
  List<Event> eventList;

  if (selectedDay != null) {
    final events = eventMap[selectedDay] ?? [];
    filteredMap = events.isEmpty ? {} : {selectedDay: events};
    // One day's bucket already holds each occurrence at most once.
    eventList = events;
  } else if (afterToday) {
    filteredMap = Map.fromEntries(
      eventMap.entries.where((e) =>
          e.key.isAfter(today) || e.key.isAtSameMomentAs(today)),
    );
    eventList = _flattenUnique(filteredMap);
  } else {
    filteredMap = eventMap;
    eventList = _flattenUnique(eventMap);
  }

  return VisibleEvents(map: filteredMap, list: eventList);
}

/// Flattens the day-map into a sorted list with each occurrence appearing once.
///
/// A multi-day event is filed under every day it covers, so a naive flatten
/// would list a week-long trip seven times. Occurrences are identified by
/// (id, start) rather than id alone, because a recurring event's occurrences
/// legitimately share an id and differ only by start time.
List<Event> _flattenUnique(Map<DateTime, List<Event>> eventMap) {
  final seen = <String>{};
  final unique = <Event>[];

  for (final event in eventMap.values.expand((list) => list)) {
    if (seen.add('${event.id}@${event.time.toIso8601String()}')) {
      unique.add(event);
    }
  }

  unique.sort((a, b) => a.time.compareTo(b.time));
  return unique;
}

/// Expand a recurring event into individual occurrences.
List<Event> _expandRecurrence(Event event, DateTime horizon) {
  final occurrences = <Event>[];
  final endDate = event.recurrenceEndDate ?? horizon;
  final limit = endDate.isBefore(horizon) ? endDate : horizon;

  var current = event.time;

  while (!current.isAfter(limit)) {
    occurrences.add(event.copyWith(time: current));

    switch (event.recurrence) {
      case EventRecurrence.daily:
        current = current.add(const Duration(days: 1));
      case EventRecurrence.weekly:
        current = current.add(const Duration(days: 7));
      case EventRecurrence.monthly:
        final nextMonth = DateTime(current.year, current.month + 1, 1);
        final lastDayOfMonth = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        final day = current.day > lastDayOfMonth ? lastDayOfMonth : current.day;
        current = _sameKind(current, nextMonth.year, nextMonth.month, day);
      case EventRecurrence.yearly:
        final targetMonth = DateTime(current.year + 1, current.month, 1);
        final lastDayOfMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
        final day = current.day > lastDayOfMonth ? lastDayOfMonth : current.day;
        current = _sameKind(current, targetMonth.year, targetMonth.month, day);
      case EventRecurrence.none:
        break;
    }
  }

  return occurrences;
}

/// Builds the next occurrence's date while keeping [template]'s time of day and
/// its UTC-ness.
///
/// Events arrive from the API as UTC instants, and an all-day event is
/// specifically midnight *UTC*. Rebuilding with the plain `DateTime(...)`
/// constructor would reinterpret those wall-clock fields in the device's zone,
/// shifting every later occurrence by the device offset — enough to move an
/// all-day date onto the previous day west of Greenwich.
DateTime _sameKind(DateTime template, int year, int month, int day) =>
    template.isUtc
        ? DateTime.utc(year, month, day, template.hour, template.minute)
        : DateTime(year, month, day, template.hour, template.minute);
