// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/constants/nord.dart';

void main() {
  group('NordColors', () {
    test('all 16 palette values are fully opaque', () {
      const colors = [
        NordColors.nord0, NordColors.nord1, NordColors.nord2, NordColors.nord3,
        NordColors.nord4, NordColors.nord5, NordColors.nord6, NordColors.nord7,
        NordColors.nord8, NordColors.nord9, NordColors.nord10, NordColors.nord11,
        NordColors.nord12, NordColors.nord13, NordColors.nord14, NordColors.nord15,
      ];

      for (final color in colors) {
        expect(color.a, 1.0, reason: '$color should be fully opaque');
      }

      expect(colors.length, 16);
    });

    test('Polar Night colors are dark (red channel < 0x60)', () {
      for (final color in [
        NordColors.nord0, NordColors.nord1,
        NordColors.nord2, NordColors.nord3,
      ]) {
        expect(color.r, lessThan(0x60 / 255),
            reason: '$color should be a dark color');
      }
    });

    test('Snow Storm colors are light (red channel > 0xC0)', () {
      for (final color in [
        NordColors.nord4, NordColors.nord5, NordColors.nord6,
      ]) {
        expect(color.r, greaterThan(0xC0 / 255),
            reason: '$color should be a light color');
      }
    });

    test('all 16 values are distinct', () {
      const colors = [
        NordColors.nord0, NordColors.nord1, NordColors.nord2, NordColors.nord3,
        NordColors.nord4, NordColors.nord5, NordColors.nord6, NordColors.nord7,
        NordColors.nord8, NordColors.nord9, NordColors.nord10, NordColors.nord11,
        NordColors.nord12, NordColors.nord13, NordColors.nord14, NordColors.nord15,
      ];

      final unique = colors.toSet();
      expect(unique.length, 16);
    });
  });
}
