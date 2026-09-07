// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:freezed_annotation/freezed_annotation.dart';
import 'mirror_status.dart';

part 'google_calendar_link.freezed.dart';
part 'google_calendar_link.g.dart';

/// Binds one Timeshare calendar to the secondary Google calendar that mirrors
/// it, for one Google account.
///
/// The link is per-user and per-device-account, not per-Timeshare-calendar:
/// members of a shared calendar each mirror into their own Google account and
/// never see each other's links.
@freezed
abstract class GoogleCalendarLink with _$GoogleCalendarLink {
  const factory GoogleCalendarLink({
    /// Timeshare calendar id being mirrored.
    required String calendarId,

    /// Google Calendar id (`...@group.calendar.google.com`), or null while the
    /// mirror is still [MirrorStatus.pending].
    String? googleCalendarId,

    @Default(MirrorStatus.pending) MirrorStatus status,

    /// When the last successful reconcile finished.
    DateTime? lastSyncedAt,

    /// User-facing message from the last failed reconcile.
    String? lastError,
  }) = _GoogleCalendarLink;

  factory GoogleCalendarLink.fromJson(Map<String, dynamic> json) =>
      _$GoogleCalendarLinkFromJson(json);
}

extension GoogleCalendarLinkX on GoogleCalendarLink {
  /// Whether a Google-side calendar exists to push events into.
  bool get isProvisioned => googleCalendarId != null;
}
