// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_test_support/ts_test_support.dart';
import 'package:ts_ui/ts_ui.dart';

/// Pumps an [EventForm] tall enough that every field is on screen, and returns
/// the key used to read its values.
Future<GlobalKey<EventFormState>> _pumpForm(
  WidgetTester tester, {
  Event? initialEvent,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final key = GlobalKey<EventFormState>();
  await tester.pumpWidget(
    createTestProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EventForm(
              key: key,
              initialEvent: initialEvent,
              allowPastDates: initialEvent != null,
              onValidityChanged: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return key;
}

/// An existing all-day event, authored in a zone far west of UTC so a reading
/// through that zone would land on the previous day.
Event _holiday({int days = 1}) => Event(
      id: 'h1',
      name: 'Holiday',
      time: AllDayDates.start(DateTime.utc(2026, 12, 24)),
      duration: AllDayDates.duration(days),
      timeZone: 'Pacific/Pago_Pago',
      allDay: true,
      calendarId: 'cal-1',
    );

void main() {
  setUpAll(TimeZones.initialize);

  group('EventForm all-day mode', () {
    testWidgets('is off by default and shows the timed fields', (tester) async {
      await _pumpForm(tester);

      expect(find.text('All-day event'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.byType(EventDurationSelector), findsOneWidget);
    });

    testWidgets('hides the time, duration and zone fields', (tester) async {
      await _pumpForm(tester);

      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();

      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsNothing);
      expect(find.byType(EventDurationSelector), findsNothing);
      expect(find.text('Same date in every time zone'), findsOneWidget);
      expect(find.textContaining('Times in'), findsNothing);
    });

    testWidgets('produces midnight UTC and one whole day', (tester) async {
      final key = await _pumpForm(tester);

      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();

      final values = key.currentState!.currentValues();
      expect(values.allDay, isTrue);
      expect(values.time.isUtc, isTrue);
      expect(
        [values.time.hour, values.time.minute, values.time.second],
        [0, 0, 0],
      );
      expect(values.duration, const Duration(days: 1));
    });

    testWidgets('multi-day asks for an end date but no end time',
        (tester) async {
      final key = await _pumpForm(tester);

      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();

      expect(find.text('End Date'), findsOneWidget);
      expect(find.text('End Time'), findsNothing);
      // Whole days only, so the summary is a day count with no "· 1d" length.
      expect(find.text('2 days'), findsOneWidget);

      final values = key.currentState!.currentValues();
      expect(values.allDay, isTrue);
      expect(values.duration, const Duration(days: 2));
    });

    testWidgets('switching back to timed restores the end time',
        (tester) async {
      final key = await _pumpForm(tester);

      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multi-day event'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();

      expect(find.text('Time'), findsOneWidget);
      expect(find.text('End Time'), findsOneWidget);
      expect(key.currentState!.currentValues().allDay, isFalse);
    });

    testWidgets('editing an all-day event reopens it on its own date',
        (tester) async {
      final key = await _pumpForm(tester, initialEvent: _holiday());

      final allDayBox = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'All-day event'),
      );
      expect(allDayBox.value, isTrue);
      // Dec 24 midnight UTC is Dec 23 in Pago Pago; the form must not shift it.
      expect(find.text('Dec 24, 2026'), findsOneWidget);

      final values = key.currentState!.currentValues();
      expect(values.time, DateTime.utc(2026, 12, 24));
      expect(values.duration, const Duration(days: 1));
      // The authored zone is kept, even though all-day dates ignore it.
      expect(values.timeZone, 'Pacific/Pago_Pago');
    });

    testWidgets('editing a multi-day all-day event keeps its span',
        (tester) async {
      final key = await _pumpForm(tester, initialEvent: _holiday(days: 3));

      final multiDayBox = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Multi-day event'),
      );
      expect(multiDayBox.value, isTrue);
      expect(find.text('Dec 26, 2026'), findsOneWidget);
      expect(find.text('3 days'), findsOneWidget);

      final values = key.currentState!.currentValues();
      expect(values.time, DateTime.utc(2026, 12, 24));
      expect(values.duration, const Duration(days: 3));
    });

    testWidgets('turning all-day off an existing event gives a one-hour event',
        (tester) async {
      final key = await _pumpForm(tester, initialEvent: _holiday());

      await tester.tap(find.text('All-day event'));
      await tester.pumpAndSettle();

      final values = key.currentState!.currentValues();
      expect(values.allDay, isFalse);
      expect(values.duration, DurationConstants.defaultEventDuration);
    });
  });

  group('EventListItem', () {
    Future<void> pumpItem(WidgetTester tester, Event event) async {
      await tester.pumpWidget(
        createTestProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: EventListItem(event: event, calendarName: 'Holidays'),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows "All day" instead of a time and length',
        (tester) async {
      await pumpItem(tester, _holiday());

      expect(find.text('All day'), findsOneWidget);
      expect(find.text('Dec 24'), findsOneWidget);
      expect(find.text('24h'), findsNothing);
    });

    testWidgets('a multi-day all-day event ends on its last date',
        (tester) async {
      await pumpItem(tester, _holiday(days: 3));

      // The stored end is the exclusive midnight of Dec 27; the row must say
      // the 26th.
      expect(find.text('Dec 24 – Dec 26'), findsOneWidget);
      expect(find.text('3 days'), findsOneWidget);
    });
  });
}
