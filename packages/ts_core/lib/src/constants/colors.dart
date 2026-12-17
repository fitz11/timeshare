// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Event color options and utilities.
abstract class EventColors {
  /// Available colors for events.
  static const List<Color> options = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.teal,
    Colors.indigo,
    Colors.amber,
    Colors.cyan,
    Colors.brown,
  ];

  /// Default event color.
  static const Color defaultColor = Colors.black;

  static final _colorNames = {
    Colors.black: 'Black',
    Colors.red: 'Red',
    Colors.blue: 'Blue',
    Colors.green: 'Green',
    Colors.orange: 'Orange',
    Colors.purple: 'Purple',
    Colors.pink: 'Pink',
    Colors.teal: 'Teal',
    Colors.indigo: 'Indigo',
    Colors.amber: 'Amber',
    Colors.cyan: 'Cyan',
    Colors.brown: 'Brown',
  };

  /// Converts a color to its display name.
  static String colorToName(Color color) => _colorNames[color] ?? 'Unknown';
}
