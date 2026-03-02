// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/converters/shape_converter.dart';
import 'package:timeshare/data/enums.dart';

void main() {
  const converter = ShapeConverter();

  group('ShapeConverter', () {
    test('roundtrip preserves all shapes', () {
      for (final shape in EventShape.values) {
        final json = converter.toJson(shape);
        final restored = converter.fromJson(json);
        expect(restored, shape, reason: '${shape.name} roundtrip failed');
      }
    });

    test('falls back to circle for unknown input', () {
      expect(converter.fromJson('unknown'), EventShape.circle);
      expect(converter.fromJson(''), EventShape.circle);
    });
  });
}
