// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/converters/shape_converter.dart';
import 'package:timeshare/data/enums.dart';

void main() {
  const converter = ShapeConverter();

  group('ShapeConverter', () {
    test('fromJson converts "circle" to EventShape.circle', () {
      expect(converter.fromJson('circle'), EventShape.circle);
    });

    test('fromJson converts "square" to EventShape.square', () {
      expect(converter.fromJson('square'), EventShape.square);
    });

    test('fromJson converts "diamond" to EventShape.diamond', () {
      expect(converter.fromJson('diamond'), EventShape.diamond);
    });

    test('fromJson converts "triangle" to EventShape.triangle', () {
      expect(converter.fromJson('triangle'), EventShape.triangle);
    });

    test('fromJson falls back to circle for unknown string', () {
      expect(converter.fromJson('unknown'), EventShape.circle);
    });

    test('fromJson falls back to circle for empty string', () {
      expect(converter.fromJson(''), EventShape.circle);
    });

    test('toJson converts EventShape.circle to "circle"', () {
      expect(converter.toJson(EventShape.circle), 'circle');
    });

    test('toJson converts EventShape.square to "square"', () {
      expect(converter.toJson(EventShape.square), 'square');
    });

    test('toJson converts EventShape.diamond to "diamond"', () {
      expect(converter.toJson(EventShape.diamond), 'diamond');
    });

    test('toJson converts EventShape.triangle to "triangle"', () {
      expect(converter.toJson(EventShape.triangle), 'triangle');
    });

    test('roundtrip preserves all shapes', () {
      for (final shape in EventShape.values) {
        final json = converter.toJson(shape);
        final restored = converter.fromJson(json);
        expect(restored, shape, reason: '${shape.name} roundtrip failed');
      }
    });
  });
}
