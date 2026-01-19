// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';

/// Event color options and utilities.
abstract class EventColors {
  /// Available colors for events.
  static const List<Color> options = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
  ];

  /// Default event color.
  static const Color defaultColor = Colors.black;

  /// Converts a color to its display name.
  static String colorToName(Color color) {
    if (color == Colors.black) return 'Black';
    if (color == Colors.red) return 'Red';
    if (color == Colors.blue) return 'Blue';
    return 'Green';
  }
}
