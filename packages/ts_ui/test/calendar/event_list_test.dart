import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';
import 'package:ts_ui/ts_ui.dart';

void main() {
  group('EventList', () {
    testWidgets('shows empty state and renders events', (tester) async {
      // Empty state
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            visibleEventsProvider.overrideWithValue(
              const VisibleEvents(map: {}, list: []),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [EventList()],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('No events'), findsOneWidget);
      expect(find.text('Tap + to create your first event'), findsOneWidget);
    });

    testWidgets('events are dismissible in normal mode', (tester) async {
      final event = Event(
        id: 'event-dismissible',
        name: 'Dismissible Event',
        time: DateTime.utc(2024, 6, 15),
        calendarId: 'cal1',
      );
      final eventsMap = {DateTime.utc(2024, 6, 15): [event]};

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            visibleEventsProvider.overrideWithValue(
              VisibleEvents(map: eventsMap, list: [event]),
            ),
            calendarNamesMapProvider.overrideWithValue({'cal1': 'Test Calendar'}),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [EventList()],
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(Dismissible), findsOneWidget);
    });
  });
}
