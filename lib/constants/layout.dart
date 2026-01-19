// SPDX-License-Identifier: AGPL-3.0-or-later

/// Layout dimension constants for UI components.
abstract class LayoutConstants {
  /// Maximum width for main content area.
  static const double maxContentWidth = 1200.0;

  /// Maximum width for calendar widget in side-by-side layout.
  static const double calendarWidgetMaxWidth = 400.0;

  /// Width of vertical divider between calendar and event list.
  static const double dividerWidth = 16.0;

  /// Maximum width for dialogs.
  static const double dialogMaxWidth = 500.0;

  /// Width for user search dialog.
  static const double searchDialogWidth = 300.0;

  /// Height for user search dialog.
  static const double searchDialogHeight = 300.0;

  /// Width for share calendar dialog.
  static const double shareDialogWidth = 300.0;

  /// Height for share calendar dialog.
  static const double shareDialogHeight = 400.0;

  /// Days threshold for "new member" badge (30 days).
  static const int memberDaysThreshold = 30;

  /// Days threshold for membership year display (365 days).
  static const int memberYearThreshold = 365;
}
