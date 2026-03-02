// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/constants/colors.dart';

void main() {
  group('EventColors', () {
    test('options contains 12 colors', () {
      expect(EventColors.options.length, 12);
    });

    test('defaultColor is black', () {
      expect(EventColors.defaultColor, Colors.black);
    });

    test('colorToName returns correct name for each option', () {
      final expected = {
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

      for (final color in EventColors.options) {
        expect(
          EventColors.colorToName(color),
          expected[color],
          reason: 'Name for $color did not match',
        );
      }
    });

    test('colorToName returns Unknown for unlisted color', () {
      expect(EventColors.colorToName(Colors.lime), 'Unknown');
    });
  });
}
