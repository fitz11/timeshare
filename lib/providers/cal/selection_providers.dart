// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/providers/cal/optimistic_providers.dart';

/// Selected calendar IDs - which calendars are visible.
///
/// Seeds the selection from the available calendars once, then *reconciles*
/// against later changes rather than rebuilding from scratch. This preserves
/// the user's manual show/hide choices: newly available calendars are
/// auto-selected, calendars that disappear are dropped, but a calendar the
/// user deliberately hid stays hidden across polls.
///
/// (Previously this watched the calendar list inside [build], so every poll
/// that changed the list reset the selection back to "all visible".)
class SelectedCalendarIds extends Notifier<Set<String>> {
  /// The set of calendar IDs known at the last reconciliation, used to detect
  /// which calendars are newly added vs. removed.
  Set<String> _knownIds = {};

  @override
  Set<String> build() {
    // read (not watch) so changes don't rebuild and wipe the selection.
    final calendars = ref.read(calendarsWithOptimisticProvider).value ?? [];
    _knownIds = calendars.map((c) => c.id).toSet();

    // React to calendar list changes by reconciling instead of resetting.
    ref.listen(calendarsWithOptimisticProvider, (_, next) {
      _reconcile((next.value ?? []).map((c) => c.id).toSet());
    });

    return {..._knownIds};
  }

  /// Merge a new set of available calendar IDs into the current selection,
  /// keeping existing choices, auto-selecting newly added calendars, and
  /// dropping any that no longer exist.
  void _reconcile(Set<String> currentIds) {
    final added = currentIds.difference(_knownIds);
    final reconciled = state.intersection(currentIds).union(added);
    _knownIds = currentIds;
    if (!setEquals(reconciled, state)) {
      state = reconciled;
    }
  }

  void toggle(String id) {
    if (state.contains(id)) {
      state = state.where((e) => e != id).toSet();
    } else {
      state = {...state, id};
    }
  }

  void selectAll() {
    final calendars = ref.read(calendarsWithOptimisticProvider).value ?? [];
    state = calendars.map((cal) => cal.id).toSet();
  }

  void clear() => state = {};
}

final selectedCalendarIdsProvider =
    NotifierProvider<SelectedCalendarIds, Set<String>>(
  SelectedCalendarIds.new,
);
