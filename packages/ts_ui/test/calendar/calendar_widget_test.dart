// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_state/ts_state.dart';
import 'package:ts_test_support/ts_test_support.dart';
import 'package:ts_ui/ts_ui.dart';

/// `table_calendar` still builds on the legacy `package:flutter/material.dart`
/// (its header chevrons are legacy `InkWell`s), so these tests pin down that it
/// renders and responds inside the app's `material_ui` widget tree.
Future<ProviderContainer> _pumpCalendar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    createTestProviderScope(
      child: MaterialApp(
        theme: buildTheme(lightColorScheme, Brightness.light),
        home: const Scaffold(body: CalendarWidget(eventsMap: {})),
      ),
    ),
  );
  await tester.pump();
  return ProviderScope.containerOf(tester.element(find.byType(CalendarWidget)));
}

void main() {
  setUpAll(TimeZones.initialize);

  testWidgets('renders the month grid without errors', (tester) async {
    await _pumpCalendar(tester);

    expect(find.byType(TableCalendar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the header chevron pages to the next month', (tester) async {
    final container = await _pumpCalendar(tester);
    final before = container.read(focusedDayProvider);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final after = container.read(focusedDayProvider);
    expect(
      (after.year - before.year) * DateTime.monthsPerYear +
          after.month -
          before.month,
      1,
    );
  });

  testWidgets('tapping a day selects it', (tester) async {
    final container = await _pumpCalendar(tester);

    await tester.tap(find.text('15').first);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(container.read(selectedDayProvider)?.day, 15);
  });
}
