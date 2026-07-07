// SPDX-License-Identifier: AGPL-3.0-or-later

/// Date-related constants used throughout the application.
abstract class DateConstants {
  /// Date representing "indefinite" recurrence (Jan 1, 2099).
  static final DateTime indefiniteRecurrenceDate = DateTime(2099, 1, 1);

  /// Minimum year for date pickers.
  static const int datePickerMinYear = 2000;

  /// Maximum year for date pickers.
  static const int datePickerMaxYear = 2100;

  /// Unix epoch (1970-01-01) used as fallback for invalid timestamps.
  static final DateTime unixEpoch = DateTime.utc(1970, 1, 1);
}
