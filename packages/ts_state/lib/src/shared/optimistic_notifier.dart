// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Generic state for optimistic updates: items awaiting server confirmation
/// ([pending], created or updated) and items being deleted ([deleting], by id).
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
    // Not `const`: a const expression can't use T, so it would be an
    // OptimisticState<Never> whose first copyWith fails the runtime
    // covariance check (VM, WASM and native AOT; dart2js skips the check).
    return OptimisticState<T>();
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

  /// Runs an optimistic create-or-update through its full lifecycle:
  /// show [optimistic] immediately, await [commit], swap in the server result,
  /// and roll the optimistic entry back if [commit] throws.
  ///
  /// Rethrows the original error so callers can surface or special-case it
  /// (e.g. [ConflictException]). This is the shared add/update path — each
  /// mutation method becomes a couple of lines instead of repeating the
  /// pending/replace/rollback dance with its own subtly-different bugs.
  Future<T> mutate({
    required T optimistic,
    required Future<T> Function() commit,
  }) async {
    final id = getId(optimistic);
    updatePending(optimistic);
    try {
      final server = await commit();
      replacePending(id, server);
      return server;
    } catch (_) {
      removePending(id);
      rethrow;
    }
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
