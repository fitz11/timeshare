// SPDX-License-Identifier: AGPL-3.0-or-later

/// Duration constants used throughout the application.
abstract class AppDurations {
  /// Duration for snackbar display (5 seconds).
  static const Duration snackbar = Duration(seconds: 5);

  /// Polling interval for REST API streams (30 seconds).
  static const Duration pollingInterval = Duration(seconds: 30);

  /// Fast animation duration (150ms).
  static const Duration animationFast = Duration(milliseconds: 150);

  /// Normal animation duration (200ms).
  static const Duration animationNormal = Duration(milliseconds: 200);

  /// Debounce duration for search inputs (500ms).
  static const Duration searchDebounce = Duration(milliseconds: 500);

  /// Cooldown between email verification resend requests.
  static const Duration emailVerificationCooldown = Duration(seconds: 60);

  /// Cooldown in seconds (for countdown display).
  static const int emailVerificationCooldownSeconds = 60;

  /// Default offset for recurrence end date (30 days).
  static const Duration defaultRecurrenceOffset = Duration(days: 30);

  /// How far into the future to expand recurring events (365 days).
  static const Duration eventHorizon = Duration(days: 365);
}

/// Event-duration constants.
abstract class DurationConstants {
  /// Duration given to an event with none recorded — including every event
  /// created before durations existed, which the API still returns without one.
  static const Duration defaultEventDuration = Duration(hours: 1);

  /// Shortest selectable duration.
  static const Duration minEventDuration = Duration(minutes: 5);

  /// Longest duration the model accepts. A year is well past any real event and
  /// exists to bound expansion cost, not to express a product rule.
  static const Duration maxEventDuration = Duration(days: 365);

  /// Length of one all-day event day.
  ///
  /// All-day events are stored as floating UTC dates, and UTC has no daylight
  /// saving, so a day there is always exactly this long.
  static const Duration oneDay = Duration(days: 1);

  /// Ceiling for the *timed* duration picker. Anything longer is entered as a
  /// multi-day event with an explicit end date, because past a day users think
  /// in end dates ("through Friday") rather than in hours.
  static const Duration maxTimedDuration = Duration(hours: 24);

  /// Most calendar days one occurrence may be painted across.
  ///
  /// A guard, not a product limit: without it a mistyped end date could ask the
  /// calendar to render tens of thousands of day cells.
  static const int maxSpanDays = 366;

  /// Most day-cells one event may contribute across *all* its occurrences.
  ///
  /// A daily-recurring event that also spans 30 days would otherwise generate
  /// 365 x 30 entries. Expansion stops at this ceiling; the event still renders,
  /// just not indefinitely far out.
  static const int maxExpandedDayEntries = 2000;

  /// Presets offered in the event form's duration picker.
  static const List<Duration> presets = [
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 45),
    Duration(hours: 1),
    Duration(minutes: 90),
    Duration(hours: 2),
    Duration(hours: 3),
    Duration(hours: 4),
    Duration(hours: 8),
    Duration(hours: 24),
  ];

  /// Step between values in the custom-duration picker.
  static const int customStepMinutes = 5;
}
