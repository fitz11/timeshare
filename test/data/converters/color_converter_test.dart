import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/converters/color_converter.dart';

void main() {
  const converter = ColorConverter();

  group('ColorConverter', () {
    test('roundtrip preserves colors', () {
      for (final color in [Colors.red, Colors.green, Colors.black, Colors.white]) {
        final json = converter.toJson(color);
        final restored = converter.fromJson(json);
        expect(restored.toARGB32(), color.toARGB32());
      }
    });

    test('handles transparent colors', () {
      const transparentRed = Color(0x80FF0000);
      final json = converter.toJson(transparentRed);
      final restored = converter.fromJson(json);
      expect(restored.a, transparentRed.a);
      expect(restored.r, transparentRed.r);
    });
  });
}
