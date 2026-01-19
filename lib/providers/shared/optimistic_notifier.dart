// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/providers/cal/optimistic_providers.dart';

/// Generic base class for optimistic update notifiers.
///
/// Provides common CRUD operations for managing optimistic state:
/// - Pending items (items being created or updated)
/// - Deleting items (items being deleted)
///
/// Subclasses must implement [getId] to extract the identifier from items.
abstract class OptimisticNotifier<T> extends Notifier<OptimisticState<T>> {
  /// Extracts the unique identifier from an item.
  String getId(T item);

  @override
  OptimisticState<T> build() {
    ref.keepAlive();
    return const OptimisticState();
  }

  /// Adds an item to the pending list.
  void addPending(T item) {
    state = state.copyWith(pending: [...state.pending, item]);
  }

  /// Updates an existing pending item by replacing it.
  void updatePending(T item) {
    final id = getId(item);
    state = state.copyWith(
      pending: [...state.pending.where((i) => getId(i) != id), item],
    );
  }

  /// Removes an item from the pending list by ID.
  void removePending(String id) {
    state = state.copyWith(
      pending: state.pending.where((i) => getId(i) != id).toList(),
    );
  }

  /// Replaces a pending item with a new one (e.g., after server assigns real ID).
  void replacePending(String oldId, T newItem) {
    state = state.copyWith(
      pending: [
        ...state.pending.where((i) => getId(i) != oldId),
        newItem,
      ],
    );
  }

  /// Marks an item as being deleted.
  void addDeleting(String id) {
    state = state.copyWith(deleting: {...state.deleting, id});
  }

  /// Removes an item from the deleting set.
  void removeDeleting(String id) {
    state = state.copyWith(
      deleting: state.deleting.where((i) => i != id).toSet(),
    );
  }
}
