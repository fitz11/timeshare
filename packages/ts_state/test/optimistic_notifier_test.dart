// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';
import 'package:ts_test_support/ts_test_support.dart';

/// Regression tests for the initial optimistic state's type argument.
///
/// `OptimisticNotifier.build()` used to return `const OptimisticState()`, an
/// `OptimisticState<Never>`. The first `copyWith(pending: ...)` then failed the
/// runtime covariance check (`List<Event>` is not a `List<Never>?`), so the
/// first optimistic create or update of a session threw on the VM, WASM and
/// native AOT. dart2js omits those checks, which hid the bug in JS web builds.
void main() {
  Event testEvent() => Event(
    id: TestData.testEventId,
    name: 'Copied Event',
    time: DateTime.now(),
  );

  group('OptimisticNotifier initial state', () {
    test('carries the notifier type argument', () {
      final container = createTestContainer();
      addTearDown(container.dispose);

      expect(
        container.read(optimisticEventsProvider),
        isA<OptimisticState<Event>>().having(
          (s) => s.pending,
          'pending',
          isA<List<Event>>(),
        ),
      );
      expect(
        container.read(optimisticCalendarsProvider).pending,
        isA<List<Calendar>>(),
      );
    });

    test('accepts the first pending event', () {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final event = testEvent();
      container.read(optimisticEventsProvider.notifier).addPending(event);

      expect(container.read(optimisticEventsProvider).pending, [event]);
    });

    test('accepts the first pending calendar', () {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final calendar = Calendar(
        id: TestData.testCalendarId,
        owner: TestData.testUserId,
        name: 'Test Calendar',
      );
      container.read(optimisticCalendarsProvider.notifier).addPending(calendar);

      expect(container.read(optimisticCalendarsProvider).pending, [calendar]);
    });
  });

  group('CalendarMutations', () {
    test('first addEventOptimistic of a session saves the event', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final saved = await container
          .read(calendarMutationsProvider.notifier)
          .addEventOptimistic(
            calendarId: TestData.testCalendarId,
            event: testEvent().copyWith(id: ''),
          );

      expect(saved.id, 'new-event-id');
    });

    test('first updateEventOptimistic of a session saves the event', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final saved = await container
          .read(calendarMutationsProvider.notifier)
          .updateEventOptimistic(
            calendarId: TestData.testCalendarId,
            event: testEvent(),
          );

      expect(saved.name, 'Updated Event');
    });
  });
}
