import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/ui/core/widgets/event_shape_selector.dart';
import 'package:timeshare/ui/features/calendar/dialogs/create_event_dialog.dart';

import '../../mocks/mock_providers.dart';

void main() {
  group('CreateEventDialog', () {
    testWidgets('renders all form fields', (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(
            body: CreateEventDialog(
              calendarId: 'test-calendar-id',
              calendarName: 'My Calendar',
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      expect(find.text('Add Event to My Calendar'), findsOneWidget);
      expect(find.text('Event Name'), findsOneWidget);
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('Date'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today), findsOneWidget);
      expect(find.text('Color'), findsOneWidget);
      expect(find.text('Black'), findsOneWidget);
      expect(find.text('Shape'), findsOneWidget);
      expect(find.byType(EventShapeSelector), findsOneWidget);
      // 12 color chips + 4 shape chips = 16 ChoiceChips
      expect(find.byType(ChoiceChip), findsNWidgets(16));
    });

    testWidgets('Add Event button enables when name is entered',
        (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(
            body: CreateEventDialog(
              calendarId: 'test-calendar-id',
              calendarName: 'My Calendar',
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      // Button should be disabled initially
      final addButton = find.widgetWithText(FilledButton, 'Add Event');
      expect(tester.widget<FilledButton>(addButton).onPressed, isNull);

      // Enter text
      await tester.enterText(
        find.widgetWithText(TextField, 'Event Name'),
        'Test Event',
      );
      await tester.pump();

      // Button should now be enabled
      expect(tester.widget<FilledButton>(addButton).onPressed, isNotNull);
    });

    testWidgets('Cancel and Close buttons dismiss dialog', (tester) async {
      final scope = createTestProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const CreateEventDialog(
                      calendarId: 'test-calendar-id',
                      calendarName: 'My Calendar',
                    ),
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      // Open and cancel
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Add Event to My Calendar'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Add Event to My Calendar'), findsNothing);

      // Open and close via icon
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Add Event to My Calendar'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Add Event to My Calendar'), findsNothing);
    });

    testWidgets('color selection updates when chip is tapped', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(
            body: CreateEventDialog(
              calendarId: 'test-calendar-id',
              calendarName: 'My Calendar',
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      // Black should be selected by default
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Black')).selected,
        true,
      );

      // Select Red
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Red'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Red'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Red')).selected,
        true,
      );
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Black')).selected,
        false,
      );
    });

    testWidgets('shape selection can be toggled', (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(
            body: CreateEventDialog(
              calendarId: 'test-calendar-id',
              calendarName: 'My Calendar',
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      // Circle should be selected by default
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Circle')).selected,
        true,
      );

      // Tap Square
      await tester.tap(find.widgetWithText(ChoiceChip, 'Square'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Square')).selected,
        true,
      );
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Circle')).selected,
        false,
      );
    });

    testWidgets('has recurrence dropdown', (tester) async {
      final scope = createTestProviderScope(
        child: const MaterialApp(
          home: Scaffold(
            body: CreateEventDialog(
              calendarId: 'test-calendar-id',
              calendarName: 'My Calendar',
            ),
          ),
        ),
      );

      await tester.pumpWidget(scope);

      expect(find.text('Repeat'), findsOneWidget);
    });
  });
}
