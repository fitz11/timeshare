// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:timeshare/providers/cal/optimistic_providers.dart';

/// Result of merging server data with optimistic state.
class MergeResult<T> {
  final List<T> merged;
  final Set<String> resolvedPendingIds;
  final Set<String> staleDeletingIds;

  const MergeResult({
    required this.merged,
    this.resolvedPendingIds = const {},
    this.staleDeletingIds = const {},
  });
}

/// Merges server data with optimistic state.
///
/// This function handles the common pattern of:
/// 1. Filtering out items being deleted
/// 2. Replacing items with pending updates
/// 3. Adding new pending items
/// 4. Identifying resolved/stale optimistic entries for cleanup
///
/// [serverData] - List of items from the server
/// [optimistic] - Current optimistic state
/// [getId] - Function to extract ID from an item
/// [trackCleanup] - Whether to track IDs that need cleanup (for events)
MergeResult<T> mergeOptimisticState<T>({
  required List<T> serverData,
  required OptimisticState<T> optimistic,
  required String Function(T) getId,
  bool trackCleanup = false,
}) {
  // Filter out items being deleted
  var filtered = serverData
      .where((item) => !optimistic.deleting.contains(getId(item)))
      .toList();

  // Get IDs of pending items (both new and updates)
  final pendingIds = optimistic.pending.map(getId).toSet();

  // Track cleanup IDs if requested
  Set<String> resolvedPendingIds = const {};
  Set<String> staleDeletingIds = const {};

  if (trackCleanup) {
    final serverIds = serverData.map(getId).toSet();
    resolvedPendingIds = pendingIds.intersection(serverIds);
    staleDeletingIds = optimistic.deleting.difference(serverIds);
  }

  // Replace items that have pending updates
  filtered = filtered.map((item) {
    final id = getId(item);
    if (pendingIds.contains(id)) {
      return optimistic.pending.firstWhere((p) => getId(p) == id);
    }
    return item;
  }).toList();

  // Add truly new pending items (not updates to existing items)
  final existingIds = filtered.map(getId).toSet();
  final newPending = optimistic.pending.where((item) => !existingIds.contains(getId(item)));

  return MergeResult(
    merged: [...filtered, ...newPending],
    resolvedPendingIds: resolvedPendingIds,
    staleDeletingIds: staleDeletingIds,
  );
}
