// SPDX-License-Identifier: AGPL-3.0-or-later

/// Lifecycle of a single Timeshare calendar's Google mirror.
enum MirrorStatus {
  /// The user has not opted this calendar into mirroring.
  off,

  /// Opted in, but the Google-side calendar has not been created yet.
  pending,

  /// A reconcile pass is in flight.
  syncing,

  /// Last reconcile completed and the mirror is up to date.
  synced,

  /// Last reconcile failed; see `GoogleCalendarLink.lastError`.
  error,
}
