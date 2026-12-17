import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_ui/ts_ui.dart';

import 'package:ts_test_support/ts_test_support.dart';

void main() {
  group('FriendsPage', () {
    testWidgets('shows empty state when no friends', (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(body: FriendsPage()),
        ),
        seedData: false,
      );

      await tester.pumpWidget(scope);
      await tester.pumpAndSettle();

      expect(find.text('No Friends Yet'), findsOneWidget);
      expect(
        find.text('Search for users to add them as friends'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.people_outline), findsOneWidget);
    });

    testWidgets('shows friend cards with actions when friends exist',
        (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(body: FriendsPage()),
        ),
      );

      await tester.pumpWidget(scope);
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsWidgets);
      expect(find.byType(CircleAvatar), findsWidgets);
      expect(find.byIcon(Icons.share_outlined), findsWidgets);
      expect(find.byIcon(Icons.more_vert), findsWidgets);

      // Menu contains remove friend option
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('Remove friend'), findsOneWidget);
    });

    testWidgets('can pull to refresh', (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(body: FriendsPage()),
        ),
      );

      await tester.pumpWidget(scope);
      await tester.pumpAndSettle();

      expect(find.byType(RefreshIndicator), findsOneWidget);
    });
  });
}
