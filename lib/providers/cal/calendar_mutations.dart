// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:timeshare/data/exceptions/conflict_exception.dart';
import 'package:timeshare/data/models/calendar/calendar.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/data/repo/calendar_repo.dart';
import 'package:timeshare/providers/cal/calendar_stream_providers.dart';
import 'package:timeshare/providers/cal/events_providers.dart';
import 'package:timeshare/providers/cal/events_stream_providers.dart';
import 'package:timeshare/providers/cal/optimistic_providers.dart';
import 'package:timeshare/providers/cal/repository_providers.dart';
import 'package:timeshare/providers/cal/selection_providers.dart';

const _uuid = Uuid();

/// Calendar mutations with optimistic update support.
///
/// Every method applies an optimistic change immediately and **throws** on
/// failure (after rolling the optimistic state back), so callers handle errors
/// with a single try/catch. Create/update flows delegate the pending →
/// commit → reconcile/rollback dance to [OptimisticNotifier.mutate]; delete
/// flows manage the `deleting` marker directly since there is no server result
/// to swap in.
class CalendarMutations extends Notifier<void> {
  CalendarRepository get _repo => ref.read(calendarRepositoryProvider);

  OptimisticCalendars get _calendars =>
      ref.read(optimisticCalendarsProvider.notifier);
  OptimisticEvents get _events => ref.read(optimisticEventsProvider.notifier);

  @override
  void build() {
    ref.keepAlive();
  }

  /// Add calendar with optimistic UI update. Throws on failure.
  ///
  /// Bespoke (not via [OptimisticNotifier.mutate]) because the create API
  /// returns void — there is no server entity to swap in — and it also drives
  /// the visible-calendar selection.
  Future<Calendar> addCalendarOptimistic({
    required String ownerUid,
    required String name,
  }) async {
    final calendar = Calendar(id: '${ownerUid}_$name', owner: ownerUid, name: name);
    final selection = ref.read(selectedCalendarIdsProvider.notifier);

    _calendars.addPending(calendar);
    selection.toggle(calendar.id);

    try {
      await _repo.createCalendar(calendar);
      // Create returns void, so drop the optimistic entry and re-fetch the
      // real (server-id'd) calendar rather than leaving the placeholder.
      _calendars.removePending(calendar.id);
      ref.invalidate(calendarsProvider);
      return calendar;
    } catch (_) {
      _calendars.removePending(calendar.id);
      selection.toggle(calendar.id);
      rethrow;
    }
  }

  /// Add event with optimistic UI update. Throws on failure.
  Future<Event> addEventOptimistic({
    required String calendarId,
    required Event event,
  }) {
    final eventToAdd = event.copyWith(
      id: event.id.isEmpty ? _uuid.v4() : event.id,
      calendarId: calendarId,
    );
    return _events.mutate(
      optimistic: eventToAdd,
      commit: () => _repo.addEvent(calendarId, eventToAdd),
    );
  }

  /// Delete calendar with optimistic UI update. Throws on failure.
  Future<void> deleteCalendarOptimistic(String calendarId) async {
    final selection = ref.read(selectedCalendarIdsProvider.notifier);
    final wasSelected = ref.read(selectedCalendarIdsProvider).contains(calendarId);

    _calendars.addDeleting(calendarId);
    if (wasSelected) selection.toggle(calendarId);

    try {
      await _repo.deleteCalendar(calendarId);
      _calendars.removeDeleting(calendarId);
      ref.invalidate(calendarsProvider);
    } catch (_) {
      _calendars.removeDeleting(calendarId);
      if (wasSelected) selection.toggle(calendarId);
      rethrow;
    }
  }

  /// Delete event with optimistic UI update. Throws on failure.
  Future<void> deleteEventOptimistic({
    required String calendarId,
    required String eventId,
  }) async {
    _events.addDeleting(eventId);
    // Force rebuild of the events chain so the row hides immediately.
    ref.invalidate(eventsWithOptimisticProvider);

    try {
      await _repo.deleteEvent(calendarId, eventId);
      // Leave the `deleting` marker in place; polling + cleanup remove it once
      // the server stops returning the event.
    } catch (_) {
      _events.removeDeleting(eventId);
      ref.invalidate(eventsWithOptimisticProvider);
      rethrow;
    }
  }

  /// Update event with optimistic update and conflict handling.
  Future<Event> updateEventOptimistic({
    required String calendarId,
    required Event event,
    void Function(ConflictException)? onConflict,
  }) async {
    try {
      return await _events.mutate(
        optimistic: event,
        commit: () => _repo.updateEvent(calendarId, event),
      );
    } on ConflictException catch (e) {
      onConflict?.call(e);
      ref.invalidate(eventsForSelectedCalendarsProvider);
      rethrow;
    }
  }

  /// Update calendar with optimistic update and conflict handling.
  Future<Calendar> updateCalendar({
    required Calendar calendar,
    void Function(ConflictException)? onConflict,
  }) async {
    try {
      return await _calendars.mutate(
        optimistic: calendar,
        commit: () => _repo.updateCalendar(calendar),
      );
    } on ConflictException catch (e) {
      onConflict?.call(e);
      ref.invalidate(calendarsProvider);
      rethrow;
    }
  }

  Future<void> shareCalendar(
    String calendarId,
    String targetUid,
    bool share,
  ) =>
      _repo.shareCalendar(calendarId, targetUid, share);
}

final calendarMutationsProvider = NotifierProvider<CalendarMutations, void>(
  CalendarMutations.new,
);
