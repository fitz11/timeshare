// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/constants/shapes.dart';
import 'package:timeshare/data/enums.dart';

void main() {
  group('EventShapes', () {
    test('options contains all EventShape values', () {
      expect(EventShapes.options, EventShape.values);
    });

    test('defaultShape is circle', () {
      expect(EventShapes.defaultShape, EventShape.circle);
    });

    test('shapeToName returns correct name for each shape', () {
      expect(EventShapes.shapeToName(EventShape.circle), 'Circle');
      expect(EventShapes.shapeToName(EventShape.square), 'Square');
      expect(EventShapes.shapeToName(EventShape.diamond), 'Diamond');
      expect(EventShapes.shapeToName(EventShape.triangle), 'Triangle');
    });
  });
}
