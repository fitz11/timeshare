// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:timeshare/data/enums.dart';

/// Event shape options and utilities.
abstract class EventShapes {
  /// Available shapes for events.
  static const List<EventShape> options = EventShape.values;

  /// Default event shape.
  static const EventShape defaultShape = EventShape.circle;

  static const _shapeNames = {
    EventShape.circle: 'Circle',
    EventShape.square: 'Square',
    EventShape.diamond: 'Diamond',
    EventShape.triangle: 'Triangle',
  };

  /// Converts a shape to its display name.
  static String shapeToName(EventShape shape) =>
      _shapeNames[shape] ?? shape.name;
}
