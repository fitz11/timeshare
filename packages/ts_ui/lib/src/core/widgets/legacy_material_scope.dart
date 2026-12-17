// SPDX-License-Identifier: AGPL-3.0-or-later

// This file is the app's single, deliberate use of the legacy
// `package:flutter/material.dart` and of the deprecated migration bridge.
// Delete it, and unwrap its call sites, once every dependency has moved to
// `package:material_ui`.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

/// Hosts a third-party widget that is still built on the legacy
/// `package:flutter/material.dart` inside the app's `material_ui` tree.
///
/// Since Flutter 3.47 the legacy Material library and `material_ui` define
/// separate classes, so legacy widgets cannot see the app's theme or its
/// `Material` ancestors:
///
/// - [MaterialUiCompatibilityBridge] maps the app's [ThemeData] and
///   localizations into their legacy equivalents, so `Theme.of` and
///   `MaterialLocalizations.of` resolve inside [child].
/// - A transparent legacy [legacy.Material] gives legacy ink widgets
///   (`InkWell`, `IconButton`) the ancestor they assert on. Without it they
///   throw "No Material widget found" in debug builds.
///
/// Currently needed for `table_calendar`, whose header buttons are legacy
/// `InkWell`s (checked against table_calendar 3.3.0).
class LegacyMaterialScope extends StatelessWidget {
  const LegacyMaterialScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialUiCompatibilityBridge(
      child: legacy.Material(
        type: legacy.MaterialType.transparency,
        child: child,
      ),
    );
  }
}
