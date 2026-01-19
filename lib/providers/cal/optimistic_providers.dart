// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/data/models/calendar/calendar.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/providers/cal/calendar_stream_providers.dart';
import 'package:timeshare/providers/shared/optimistic_merger.dart';
import 'package:timeshare/providers/shared/optimistic_notifier.dart';
import 'package:timeshare/services/logging/app_logger.dart';

// ============================================================================
// OPTIMISTIC STATE
// ============================================================================

/// Generic state for optimistic updates.
class OptimisticState<T> {
  final List<T> pending;
  final Set<String> deleting;

  const OptimisticState({
    this.pending = const [],
    this.deleting = const {},
  });

  OptimisticState<T> copyWith({
    List<T>? pending,
    Set<String>? deleting,
  }) {
    return OptimisticState(
      pending: pending ?? this.pending,
      deleting: deleting ?? this.deleting,
    );
  }
}

// ============================================================================
// OPTIMISTIC CALENDARS
// ============================================================================

/// Pending calendar operations for optimistic UI updates.
/// Tracks calendars being added/deleted before server confirmation.
class OptimisticCalendars extends OptimisticNotifier<Calendar> {
  @override
  String getId(Calendar item) => item.id;
}

final optimisticCalendarsProvider =
    NotifierProvider<OptimisticCalendars, OptimisticState<Calendar>>(
  OptimisticCalendars.new,
);

// ============================================================================
// OPTIMISTIC EVENTS
// ============================================================================

/// Pending event operations for optimistic UI updates.
class OptimisticEvents extends OptimisticNotifier<Event> {
  static const _tag = 'OptimisticEvents';

  @override
  String getId(Event item) => item.id;

  @override
  OptimisticState<Event> build() {
    ref.keepAlive();
    AppLogger().warning('build() called', tag: _tag);
    return const OptimisticState();
  }

  @override
  void addPending(Event item) {
    AppLogger().warning('addPending: ${item.name} (id: ${item.id})', tag: _tag);
    super.addPending(item);
    AppLogger().warning('pending count after add: ${state.pending.length}', tag: _tag);
  }

  @override
  void addDeleting(String id) {
    AppLogger().warning('addDeleting: $id', tag: _tag);
    super.addDeleting(id);
    AppLogger().warning('deleting count after add: ${state.deleting.length}', tag: _tag);
  }

  @override
  void removeDeleting(String id) {
    AppLogger().warning('removeDeleting: $id', tag: _tag);
    super.removeDeleting(id);
    AppLogger().warning('deleting count after remove: ${state.deleting.length}', tag: _tag);
  }
}

final optimisticEventsProvider =
    NotifierProvider<OptimisticEvents, OptimisticState<Event>>(
  OptimisticEvents.new,
);

// ============================================================================
// CALENDARS WITH OPTIMISTIC
// ============================================================================

/// Calendars with optimistic updates merged in.
/// Use this instead of calendarsProvider for UI that should show optimistic state.
final calendarsWithOptimisticProvider = Provider<AsyncValue<List<Calendar>>>((ref) {
  final calendarsAsync = ref.watch(calendarsProvider);
  final optimistic = ref.watch(optimisticCalendarsProvider);

  return calendarsAsync.when(
    data: (calendars) {
      final result = mergeOptimisticState(
        serverData: calendars,
        optimistic: optimistic,
        getId: (c) => c.id,
      );
      return AsyncData(result.merged);
    },
    loading: () => optimistic.pending.isNotEmpty
        ? AsyncData(optimistic.pending)
        : const AsyncLoading(),
    error: (e, st) => AsyncError(e, st),
  );
});
