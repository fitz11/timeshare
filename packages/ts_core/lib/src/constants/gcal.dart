// SPDX-License-Identifier: AGPL-3.0-or-later

/// Constants for the Google Calendar mirroring feature.
///
/// Mirroring is one-way (Timeshare → Google). Each Timeshare calendar the user
/// opts in gets its own *secondary* Google calendar ("subcalendar"), so the
/// mirror can be turned off by deleting a single Google calendar and never
/// touches the user's primary calendar.
abstract class GcalConstants {
  /// Base URL for the Google Calendar v3 REST API.
  static const String apiBaseUrl = 'https://www.googleapis.com/calendar/v3';

  /// OAuth scope requested for mirroring.
  ///
  /// `calendar.app.created` grants access **only** to calendars this app
  /// created. It is a *sensitive* scope rather than a *restricted* one, which
  /// keeps Google's OAuth verification to the light-weight track — unlike the
  /// full `auth/calendar` scope, which would require a security assessment.
  static const String scopeAppCreated =
      'https://www.googleapis.com/auth/calendar.app.created';

  /// Scope for reading the signed-in account's email, used to show which
  /// Google account the mirror is attached to.
  static const String scopeEmail =
      'https://www.googleapis.com/auth/userinfo.email';

  /// All scopes the mirror requests.
  static const List<String> scopes = [scopeAppCreated, scopeEmail];

  // ---- Event mapping ----

  /// Prefix for keys written to a mirrored event's
  /// `extendedProperties.private` map.
  ///
  /// These keys make the mirror *idempotent across devices*: any client can
  /// query Google for `privateExtendedProperty=<calendarKey>=<id>` and
  /// reconstruct the full local-id → Google-id mapping without shared local
  /// state. Private properties are invisible to anyone the user later shares
  /// the Google calendar with.
  static const String propNamespace = 'timeshare';

  /// Private property holding the Timeshare event id.
  static const String propEventId = '${propNamespace}EventId';

  /// Private property holding the owning Timeshare calendar id.
  static const String propCalendarId = '${propNamespace}CalendarId';

  /// Private property holding the Timeshare event `version` last pushed.
  /// A push is skipped when the remote copy already carries this version.
  static const String propVersion = '${propNamespace}Version';

  /// Marker written into a mirrored Google calendar's description so a
  /// re-installed client can recognise calendars it previously created.
  static const String calendarMarker =
      'Mirrored from Timeshare. Edits made here are not synced back.';

  /// Timeshare events carry a start time but no duration; mirrored events are
  /// given this fixed length so Google has a valid end time.
  static const Duration defaultEventDuration = Duration(hours: 1);

  /// Maximum events requested per Google `events.list` page.
  static const int listPageSize = 250;

  /// Maximum number of pages walked in a single reconcile, a stop-gap against
  /// an unbounded loop if Google keeps returning a `nextPageToken`.
  static const int maxListPages = 20;

  /// Shortest gap between two automatic mirror passes.
  ///
  /// Calendar data arrives by 30s polling, so an unthrottled auto-sync would
  /// fire a Google list call every poll per mirrored calendar — mostly to
  /// discover nothing changed. Throttling trades mirror latency for quota.
  static const Duration autoSyncInterval = Duration(minutes: 5);

  /// Google returns 403/429 for quota problems; a mirror pass backs off this
  /// long before the caller may retry.
  static const Duration rateLimitBackoff = Duration(seconds: 30);

  /// Storage key under which the per-calendar mirror links are persisted.
  static const String linkStorageKey = 'timeshare_gcal_links';

  /// Storage key for the cached Google OAuth credential.
  static const String credentialStorageKey = 'timeshare_gcal_credential';
}
