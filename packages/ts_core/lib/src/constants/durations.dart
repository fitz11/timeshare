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

  /// Longest selectable duration (24h; longer belongs to multi-day events,
  /// which the model does not represent yet).
  static const Duration maxEventDuration = Duration(hours: 24);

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
