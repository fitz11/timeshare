// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_domain/ts_domain.dart';

/// One-way mirroring of Timeshare calendars into a user's Google Calendar.
///
/// Each mirrored Timeshare calendar gets its own secondary Google calendar, so
/// the mirror is confined to calendars this app created and can be removed
/// wholesale by deleting them.
abstract class GoogleMirrorRepository {
  /// Current links, keyed by Timeshare calendar id.
  Future<Map<String, GoogleCalendarLink>> loadLinks();

  /// Opts [calendar] into mirroring, creating (or re-adopting) its Google
  /// calendar. Returns the provisioned link.
  Future<GoogleCalendarLink> enableMirror(Calendar calendar);

  /// Opts [calendarId] out.
  ///
  /// When [deleteRemote] is true the Google calendar and its events are
  /// deleted; otherwise the mirror is simply abandoned and the user keeps a
  /// static snapshot of their events in Google.
  Future<void> disableMirror(String calendarId, {bool deleteRemote = true});

  /// Reconciles the Google side of [calendar] with [events].
  ///
  /// Idempotent: running it twice with unchanged input performs no writes.
  Future<MirrorSyncResult> reconcile({
    required Calendar calendar,
    required List<Event> events,
  });

  /// Drops all local mirror state without touching Google. Called on sign-out,
  /// where the Timeshare session ends but the user's Google data is not ours
  /// to delete.
  Future<void> forgetAll();
}
