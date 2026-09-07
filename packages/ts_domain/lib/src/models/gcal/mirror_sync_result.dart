// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:freezed_annotation/freezed_annotation.dart';

part 'mirror_sync_result.freezed.dart';

/// Outcome of one reconcile pass over a single mirrored calendar.
///
/// Counts are reported rather than logged so the UI can show "3 added, 1
/// removed" and tests can assert on the diff without reaching into the API.
@freezed
abstract class MirrorSyncResult with _$MirrorSyncResult {
  const factory MirrorSyncResult({
    required String calendarId,
    @Default(0) int created,
    @Default(0) int updated,
    @Default(0) int deleted,
    @Default(0) int unchanged,
  }) = _MirrorSyncResult;
}

extension MirrorSyncResultX on MirrorSyncResult {
  /// Whether the pass changed anything on the Google side.
  bool get hasChanges => created > 0 || updated > 0 || deleted > 0;

  int get totalWrites => created + updated + deleted;
}
