// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:timeshare/providers/shared/optimistic_notifier.dart';

/// Merges server data with optimistic state into the list the UI should show:
/// 1. hide items currently being deleted,
/// 2. replace items that have a pending (created/updated) version,
/// 3. append pending items the server hasn't returned yet.
///
/// This is a pure function. Retiring resolved-pending and confirmed-deleted
/// entries from the optimistic state is the owning [OptimisticNotifier]'s job,
/// driven by incoming server data — not a side effect of merging.
List<T> mergeOptimisticState<T>({
  required List<T> serverData,
  required OptimisticState<T> optimistic,
  required String Function(T) getId,
}) {
  final pendingById = {for (final p in optimistic.pending) getId(p): p};

  // Server items, with deletions hidden and pending versions swapped in.
  final merged = <T>[
    for (final item in serverData)
      if (!optimistic.deleting.contains(getId(item)))
        pendingById[getId(item)] ?? item,
  ];

  // Append pending items the server hasn't surfaced yet (e.g. just-created).
  final existingIds = merged.map(getId).toSet();
  merged.addAll(
    optimistic.pending.where((p) => !existingIds.contains(getId(p))),
  );

  return merged;
}
