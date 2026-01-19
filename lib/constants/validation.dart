// SPDX-License-Identifier: AGPL-3.0-or-later

/// Constants for password and input validation.
abstract class ValidationConstants {
  /// Minimum password length (8 characters).
  static const int passwordMinLength = 8;

  /// Medium password length threshold (12 characters).
  static const int passwordMediumLength = 12;

  /// Strong password length threshold (16 characters).
  static const int passwordStrongLength = 16;

  /// Minimum length for similarity checks (4 characters).
  static const int similarityMinLength = 4;

  /// Password strength threshold for "Weak" (0.3).
  static const double strengthWeak = 0.3;

  /// Password strength threshold for "Fair" (0.5).
  static const double strengthFair = 0.5;

  /// Password strength threshold for "Good" (0.7).
  static const double strengthGood = 0.7;

  /// Maximum length for display names (50 characters).
  static const int displayNameMaxLength = 50;
}
