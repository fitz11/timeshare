import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_ui/ts_ui.dart';

import 'package:ts_test_support/ts_test_support.dart';

void main() {
  setUpAll(TimeZones.initialize);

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

      // Tap Square. The shape chips sit below the duration and recurrence
      // fields, so scroll them into view first.
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Square'));
      await tester.pumpAndSettle();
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

    testWidgets('shows a duration field defaulting to one hour',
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

      expect(find.byType(EventDurationSelector), findsOneWidget);
      expect(find.text('Duration'), findsOneWidget);
      expect(
        find.text(formatDuration(DurationConstants.defaultEventDuration)),
        findsWidgets,
      );
    });

    testWidgets('offers every duration preset plus a custom entry',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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

      await tester.tap(find.byIcon(Icons.hourglass_bottom));
      await tester.pumpAndSettle();

      // 45m is a preset that is not the default, so finding it proves the menu
      // opened rather than matching the closed field's own text.
      expect(find.text('45m'), findsWidgets);
      expect(find.text('Custom…'), findsWidgets);
    });

    testWidgets('states which time zone the times are read in', (tester) async {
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

      // Defaults to US Eastern until the user picks otherwise in their profile.
      expect(
        find.textContaining(
          TimeZones.displayName(TimeZoneConstants.defaultZone),
        ),
        findsOneWidget,
      );
    });

    testWidgets('offers a multi-day toggle, off by default', (tester) async {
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

      expect(find.text('Multi-day event'), findsOneWidget);
      expect(find.text('End Date'), findsNothing);
      expect(find.byType(EventDurationSelector), findsOneWidget);
    });

    testWidgets('multi-day mode swaps duration for an end date and time',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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

      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();

      expect(find.text('End Date'), findsOneWidget);
      expect(find.text('End Time'), findsOneWidget);
      // The timed duration picker gives way to the explicit end.
      expect(find.byType(EventDurationSelector), findsNothing);
    });

    testWidgets('multi-day mode seeds a valid two-day span', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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
      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();

      // Turning the toggle on seeds an end one day out, so the summary reports
      // a real span straight away rather than an invalid one.
      expect(find.textContaining('2 days'), findsOneWidget);
      expect(find.textContaining('End must be after'), findsNothing);
    });

    testWidgets('toggling multi-day back off restores the duration picker',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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

      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();

      expect(find.byType(EventDurationSelector), findsOneWidget);
      expect(find.text('End Date'), findsNothing);
    });

    testWidgets('the Add button stays enabled through a multi-day switch',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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
      await tester.enterText(
        find.widgetWithText(TextField, 'Event Name'),
        'Vacation',
      );
      await tester.pump();

      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();

      final addButton = find.widgetWithText(FilledButton, 'Add Event');
      expect(tester.widget<FilledButton>(addButton).onPressed, isNotNull);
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
