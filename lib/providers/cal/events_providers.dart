// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/data/models/event/event_recurrence.dart';
import 'package:timeshare/providers/cal/events_stream_providers.dart';
import 'package:timeshare/providers/cal/optimistic_providers.dart';
import 'package:timeshare/providers/cal/ui_state_providers.dart';
import 'package:timeshare/providers/shared/optimistic_merger.dart';
import 'package:timeshare/services/logging/app_logger.dart';

// ============================================================================
// EVENTS WITH OPTIMISTIC
// ============================================================================

/// Events with optimistic updates merged in.
/// Use this instead of eventsForSelectedCalendarsProvider for UI that should show optimistic state.
final eventsWithOptimisticProvider = Provider<AsyncValue<List<Event>>>((ref) {
  const tag = 'EventsWithOptimistic';
  ref.keepAlive();
  final eventsAsync = ref.watch(eventsForSelectedCalendarsProvider);
  final optimistic = ref.watch(optimisticEventsProvider);

  AppLogger().warning(
    'rebuild - pending: ${optimistic.pending.length}, deleting: ${optimistic.deleting.length}, eventsAsync: ${eventsAsync.runtimeType}',
    tag: tag,
  );

  return eventsAsync.when(
    data: (events) => _mergeEventsWithOptimistic(ref, events, optimistic, tag),
    loading: () {
      AppLogger().warning('loading - showing ${optimistic.pending.length} pending events', tag: tag);
      return optimistic.pending.isNotEmpty
          ? AsyncData(optimistic.pending)
          : const AsyncLoading();
    },
    error: (e, st) => AsyncError(e, st),
  );
});

/// Merges server events with optimistic state and schedules cleanup.
AsyncValue<List<Event>> _mergeEventsWithOptimistic(
  Ref ref,
  List<Event> events,
  OptimisticState<Event> optimistic,
  String tag,
) {
  final deletedCount = events.where((e) => optimistic.deleting.contains(e.id)).length;
  if (deletedCount > 0) {
    AppLogger().warning(
      'filtering out $deletedCount events with IDs in deleting set: ${optimistic.deleting}',
      tag: tag,
    );
  }

  final result = mergeOptimisticState(
    serverData: events,
    optimistic: optimistic,
    getId: (e) => e.id,
    trackCleanup: true,
  );

  _scheduleOptimisticCleanup(ref, result, tag);

  AppLogger().warning(
    'data: server=${events.length}, merged=${result.merged.length}',
    tag: tag,
  );
  return AsyncData(result.merged);
}

/// Schedules cleanup of resolved optimistic entries.
void _scheduleOptimisticCleanup(
  Ref ref,
  MergeResult<Event> result,
  String tag,
) {
  if (result.resolvedPendingIds.isEmpty && result.staleDeletingIds.isEmpty) {
    return;
  }

  Future.microtask(() {
    final notifier = ref.read(optimisticEventsProvider.notifier);
    for (final id in result.resolvedPendingIds) {
      notifier.removePending(id);
    }
    for (final id in result.staleDeletingIds) {
      notifier.removeDeleting(id);
      notifier.removePending(id);
    }
    if (result.resolvedPendingIds.isNotEmpty) {
      AppLogger().warning(
        'cleaned up ${result.resolvedPendingIds.length} resolved pending events',
        tag: tag,
      );
    }
    if (result.staleDeletingIds.isNotEmpty) {
      AppLogger().warning(
        'cleaned up ${result.staleDeletingIds.length} confirmed deletions',
        tag: tag,
      );
    }
  });
}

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

/// Expanded events map - memoized recurrence expansion.
/// Only recomputes when events actually change, not on filter/day changes.
final expandedEventsMapProvider = Provider<Map<DateTime, List<Event>>>((ref) {
  const tag = 'ExpandedEventsMap';
  ref.keepAlive();
  final eventsAsync = ref.watch(eventsWithOptimisticProvider);
  final events = eventsAsync.value ?? [];
  AppLogger().warning('rebuild - input events: ${events.length}', tag: tag);

  final horizon = DateTime.now().add(AppDurations.eventHorizon);
  final eventMap = <DateTime, List<Event>>{};

  for (final event in events) {
    if (event.recurrence == EventRecurrence.none) {
      final day = normalizeDate(event.time);
      eventMap.update(
        day,
        (existing) => [...existing, event],
        ifAbsent: () => [event],
      );
    } else {
      final occurrences = _expandRecurrence(event, horizon);
      for (final occurrence in occurrences) {
        final day = normalizeDate(occurrence.time);
        eventMap.update(
          day,
          (existing) => [...existing, occurrence],
          ifAbsent: () => [occurrence],
        );
      }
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
    eventList = events;
  } else if (afterToday) {
    filteredMap = Map.fromEntries(
      eventMap.entries.where((e) =>
          e.key.isAfter(today) || e.key.isAtSameMomentAs(today)),
    );
    eventList = filteredMap.values.expand((list) => list).toList();
    eventList.sort((a, b) => a.time.compareTo(b.time));
  } else {
    filteredMap = eventMap;
    eventList = eventMap.values.expand((list) => list).toList();
    eventList.sort((a, b) => a.time.compareTo(b.time));
  }

  return VisibleEvents(map: filteredMap, list: eventList);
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
        current = DateTime(nextMonth.year, nextMonth.month, day,
            current.hour, current.minute);
      case EventRecurrence.yearly:
        final targetMonth = DateTime(current.year + 1, current.month, 1);
        final lastDayOfMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
        final day = current.day > lastDayOfMonth ? lastDayOfMonth : current.day;
        current = DateTime(targetMonth.year, targetMonth.month, day,
            current.hour, current.minute);
      case EventRecurrence.none:
        break;
    }
  }

  return occurrences;
}
