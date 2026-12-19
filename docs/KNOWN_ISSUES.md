# Known Issues

Bugs that are understood but not yet fixed. Remove an entry when its fix lands.

## The first optimistic create or update in a session fails with a type error

**Found:** 2026-12-19, in the mock web build (`lib/main_mock.dart`, `--wasm`), while copying an event.
**Status:** open. Root cause found and a one-line fix confirmed (below); not yet applied.
**Severity:** high. In a fresh session the first optimistic add or edit fails, which covers copying an
event (the app's core feature), creating an event or calendar, and editing an event.

### Symptom

Select an event to enter copy mode, then tap a date. The copy is not saved and a snackbar shows:

```
Failed to copy event: Runtime type check failed (details omitted due to --omit-error-details)
```

Seen in both the desktop and phone layouts. The same call on the Dart VM gives the full error:

```
type 'List<Event>' is not a subtype of type 'List<Never>?' of 'pending'
#0  OptimisticState.copyWith          (ts_state/src/shared/optimistic_notifier.dart:17)
#1  OptimisticNotifier.updatePending  (ts_state/src/shared/optimistic_notifier.dart:52)
#2  OptimisticNotifier.mutate         (ts_state/src/shared/optimistic_notifier.dart:87)
#3  CalendarMutations.addEventOptimistic (ts_state/src/cal/calendar_mutations.dart:74)
```

### Cause

`OptimisticNotifier<T>.build()` in `packages/ts_state/lib/src/shared/optimistic_notifier.dart` returns

```dart
return const OptimisticState();
```

A `const` expression cannot use the type parameter `T`, so Dart infers `OptimisticState<Never>`. That
still type-checks as an `OptimisticState<T>`, because generic classes are covariant, but the object's
real type argument is `Never`. The first `state.copyWith(pending: [...])` then passes a `List<Event>`
(or `List<Calendar>`) to a parameter whose runtime type is `List<Never>?`. The covariance check fails
with a `TypeError`. `OptimisticEvents.build()` calls `super.build()`, so it starts out the same way.

The state only gets a correct type argument when something assigns a freshly constructed
`OptimisticState` (for example `OptimisticEvents._retireConfirmed`, after a delete is confirmed).
Until then, every `addPending`, `updatePending` and `replacePending` call throws.

Affected paths: `CalendarMutations.addEventOptimistic` (copying and creating events),
`updateEventOptimistic`, `addCalendarOptimistic` and the calendar `mutate` path.

### Why it may not have shown up before

The `const` dates from 94eb253 (2026-01-19). dart2js release builds omit implicit covariance checks,
so a JS web build never throws here. dart2wasm and native AOT (Android/iOS) keep the checks. Web
builds default to WASM since 2cc4ee3 (2026-07-07), and production serves `main.dart.wasm`, so the live
web app is likely affected in browsers that run the WASM build (WasmGC support; older browsers fall back
to JS and wouldn't see it). The production web app was not tested directly.

### Reproduce

- **App:** `./scripts/run-mock.sh` (or a `--wasm` mock build), select "Lunch with Alex", tap another date.
- **Test (Dart VM):** build a `ProviderContainer` overriding `authServiceProvider` (a `MockAuthService`
  with `setMockUser`) and `calendarRepositoryProvider` (`RestApiRepository` over a seeded
  `MockApiClient`), then call
  `container.read(calendarMutationsProvider.notifier).addEventOptimistic(...)` with a copy of a seeded
  event. It throws the `TypeError` above.

The repository layer on its own (`RestApiRepository.addEvent`) works; the failure is only in the
optimistic state.

### Fix

Construct the initial state with its type argument and without `const`:

```dart
@override
OptimisticState<T> build() {
  ref.keepAlive();
  return OptimisticState<T>();
}
```

With this change the reproduction test passes and the copied event is saved. Add that test to
`packages/ts_state/test/` with the fix so a regression is caught on the VM. The existing
`optimistic_updates_test.dart` covers the models' version fields, not the notifier.
