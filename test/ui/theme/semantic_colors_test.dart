// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/ui/core/theme/semantic_colors.dart';
import 'package:timeshare/ui/core/theme/themes.dart';

void main() {
  group('SemanticColors', () {
    test('light instance has all non-null fields', () {
      const sc = SemanticColors.light;
      expect(sc.success, isNotNull);
      expect(sc.onSuccess, isNotNull);
      expect(sc.successContainer, isNotNull);
      expect(sc.onSuccessContainer, isNotNull);
      expect(sc.warning, isNotNull);
      expect(sc.onWarning, isNotNull);
      expect(sc.warningContainer, isNotNull);
      expect(sc.onWarningContainer, isNotNull);
    });

    test('dark instance has all non-null fields', () {
      const sc = SemanticColors.dark;
      expect(sc.success, isNotNull);
      expect(sc.onSuccess, isNotNull);
      expect(sc.successContainer, isNotNull);
      expect(sc.onSuccessContainer, isNotNull);
      expect(sc.warning, isNotNull);
      expect(sc.onWarning, isNotNull);
      expect(sc.warningContainer, isNotNull);
      expect(sc.onWarningContainer, isNotNull);
    });

    test('copyWith returns new instance with overridden values', () {
      const sc = SemanticColors.light;
      const newColor = Color(0xFFFF0000);
      final copy = sc.copyWith(success: newColor);

      expect(copy.success, newColor);
      expect(copy.onSuccess, sc.onSuccess);
      expect(copy.warning, sc.warning);
    });

    test('lerp between light and dark at 0 returns start', () {
      const start = SemanticColors.light;
      const end = SemanticColors.dark;

      final result = start.lerp(end, 0);
      expect(result.success, start.success);
      expect(result.warning, start.warning);
    });

    test('lerp between light and dark at 1 returns end', () {
      const start = SemanticColors.light;
      const end = SemanticColors.dark;

      final result = start.lerp(end, 1);
      expect(result.success, end.success);
      expect(result.warning, end.warning);
    });

    test('lerp with null returns self', () {
      const sc = SemanticColors.light;
      final result = sc.lerp(null, 0.5);
      expect(result.success, sc.success);
    });
  });

  group('SemanticColors in theme', () {
    testWidgets('light theme provides SemanticColors via extension',
        (tester) async {
      late SemanticColors colors;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(lightColorScheme, Brightness.light),
          home: Builder(
            builder: (context) {
              colors = context.semanticColors;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(colors, isA<SemanticColors>());
      expect(colors.success, SemanticColors.light.success);
    });

    testWidgets('dark theme provides SemanticColors via extension',
        (tester) async {
      late SemanticColors colors;

      await tester.pumpWidget(
        MaterialApp(
          darkTheme: buildTheme(darkColorScheme, Brightness.dark),
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              colors = context.semanticColors;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(colors, isA<SemanticColors>());
      expect(colors.success, SemanticColors.dark.success);
    });
  });
}
