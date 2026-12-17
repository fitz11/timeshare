// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Nord color palette.
///
/// See https://www.nordtheme.com for the full specification.
abstract class NordColors {
  // — Polar Night —
  /// Darkest base. Used for dark-mode backgrounds and surfaces.
  static const Color nord0 = Color(0xFF2E3440);

  /// Slightly lighter dark. Used for elevated dark surfaces.
  static const Color nord1 = Color(0xFF3B4252);

  /// Medium dark. Used for selection highlights in dark mode.
  static const Color nord2 = Color(0xFF434C5E);

  /// Lightest of Polar Night. Used for comments, secondary text.
  static const Color nord3 = Color(0xFF4C566A);

  // — Snow Storm —
  /// Darkest light. Used for light-mode text, dark-mode subtext.
  static const Color nord4 = Color(0xFFD8DEE9);

  /// Mid light. Used for light-mode secondary surfaces.
  static const Color nord5 = Color(0xFFE5E9F0);

  /// Brightest light. Used for light-mode backgrounds.
  static const Color nord6 = Color(0xFFECEFF4);

  // — Frost —
  /// Frozen water. Calm, icy blue. Used for dark-mode primary.
  static const Color nord7 = Color(0xFF8FBCBB);

  /// Clear sky. Bright cyan. Used as dark-mode primary accent.
  static const Color nord8 = Color(0xFF88C0D0);

  /// Arctic ocean. Medium blue. Used for light-mode secondary.
  static const Color nord9 = Color(0xFF81A1C1);

  /// Deep arctic. Strong blue. Used for light-mode primary.
  static const Color nord10 = Color(0xFF5E81AC);

  // — Aurora —
  /// Red. Used for errors and destructive actions.
  static const Color nord11 = Color(0xFFBF616A);

  /// Orange. Used for warnings.
  static const Color nord12 = Color(0xFFD08770);

  /// Yellow. Used for caution / intermediate states.
  static const Color nord13 = Color(0xFFEBCB8B);

  /// Green. Used for success and positive actions.
  static const Color nord14 = Color(0xFFA3BE8C);

  /// Purple. Used for accents and tertiary elements.
  static const Color nord15 = Color(0xFFB48EAD);
}
