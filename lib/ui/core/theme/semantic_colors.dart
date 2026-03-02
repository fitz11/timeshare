// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:timeshare/constants/constants.dart';

/// Theme-aware semantic colors for success and warning states.
///
/// Usage: `context.semanticColors.success`
class SemanticColors extends ThemeExtension<SemanticColors> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  const SemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  /// Light-mode semantic colors derived from Nord Aurora.
  static const light = SemanticColors(
    success: NordColors.nord14,
    onSuccess: NordColors.nord0,
    successContainer: Color(0xFFDFECD5),
    onSuccessContainer: Color(0xFF2B3926),
    warning: NordColors.nord12,
    onWarning: NordColors.nord0,
    warningContainer: Color(0xFFF2DDD3),
    onWarningContainer: Color(0xFF3D2820),
  );

  /// Dark-mode semantic colors derived from Nord Aurora.
  static const dark = SemanticColors(
    success: NordColors.nord14,
    onSuccess: NordColors.nord0,
    successContainer: Color(0xFF3B4A2F),
    onSuccessContainer: NordColors.nord14,
    warning: NordColors.nord12,
    onWarning: NordColors.nord0,
    warningContainer: Color(0xFF4A3328),
    onWarningContainer: NordColors.nord12,
  );

  @override
  SemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return SemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  SemanticColors lerp(covariant SemanticColors? other, double t) {
    if (other == null) return this;
    return SemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
    );
  }
}

/// Convenient access to [SemanticColors] from a [BuildContext].
extension SemanticColorsExtension on BuildContext {
  SemanticColors get semanticColors =>
      Theme.of(this).extension<SemanticColors>()!;
}
