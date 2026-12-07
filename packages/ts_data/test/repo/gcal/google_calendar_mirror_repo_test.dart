// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_domain/ts_domain.dart';

/// A [GoogleAuthService] whose connection state is set directly by the test.
class _StubGoogleAuth implements GoogleAuthService {
  bool connected = true;

  @override
  GoogleCredential? get credential => connected
      ? GoogleCredential(
          accessToken: 'token',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          grantedScopes: GcalConstants.scopes,
        )
      : null;

  @override
  bool get isConnected => connected;

  @override
  Future<GoogleCredential> connect() async => credential!;

  @override
  Future<void> disconnect() async => connected = false;

  @override
  Future<bool> loadStoredCredential() async => connected;

  @override
  Future<String> accessToken() async => 'token';
}

Calendar _calendar({String id = 'cal-1'}) =>
    Calendar(id: id, owner: 'u1', name: 'Holidays');

Event _event({
  required String id,
  int version = 1,
  String name = 'Event',
  DateTime? time,
}) =>
    Event(
      id: id,
      name: name,
      time: time ?? DateTime.utc(2026, 4, 1, 12),
      version: version,
    );

void main() {
  late InMemoryGoogleCalendarApi api;
  late _StubGoogleAuth auth;
  late InMemoryMirrorLinkStore store;
  late GoogleCalendarMirrorRepository repo;

  setUp(() {
    api = InMemoryGoogleCalendarApi();
    auth = _StubGoogleAuth();
    store = InMemoryMirrorLinkStore();
    repo = GoogleCalendarMirrorRepository(api: api, auth: auth, store: store);
  });

  group('enableMirror', () {
    test('creates a secondary Google calendar and stores the link', () async {
      final link = await repo.enableMirror(_calendar());

      expect(link.calendarId, 'cal-1');
      expect(link.googleCalendarId, isNotNull);
      expect(link.isProvisioned, isTrue);
      expect(api.calendarCount, 1);
      expect((await repo.loadLinks())['cal-1']?.googleCalendarId,
          link.googleCalendarId);
    });

    test('re-adopts the existing calendar instead of creating a second', () async {
      final first = await repo.enableMirror(_calendar());
      final second = await repo.enableMirror(_calendar());

      expect(second.googleCalendarId, first.googleCalendarId);
      expect(api.calendarCount, 1);
    });

    test('refuses when no Google account is connected', () async {
      auth.connected = false;

      expect(
        () => repo.enableMirror(_calendar()),
        throwsA(isA<MirrorException>().having(
          (e) => e.failure,
          'failure',
          MirrorFailure.notAuthorized,
        )),
      );
    });
  });

  group('reconcile', () {
    test(
      'mirrors an all-day event as all-day, and a timed edit back again',
      () async {
        final link = await repo.enableMirror(_calendar());
        final holiday = _event(
          id: 'e1',
          time: AllDayDates.start(DateTime.utc(2026, 12, 25)),
        ).copyWith(allDay: true, duration: AllDayDates.duration(2));

        await repo.reconcile(calendar: _calendar(), events: [holiday]);
        final mirrored = api.eventsIn(link.googleCalendarId!).single;

        expect(mirrored.allDay, isTrue);
        expect(mirrored.start, DateTime.utc(2026, 12, 25));
        expect(mirrored.end, DateTime.utc(2026, 12, 27));

        // Turning all-day off bumps the version, so the next pass rewrites the
        // Google event in its timed form.
        final timed = holiday.copyWith(
          allDay: false,
          time: DateTime.utc(2026, 12, 25, 15),
          duration: const Duration(hours: 1),
          version: 2,
        );
        final result = await repo.reconcile(
          calendar: _calendar(),
          events: [timed],
        );
        final updated = api.eventsIn(link.googleCalendarId!).single;

        expect(result.updated, 1);
        expect(updated.allDay, isFalse);
        expect(updated.start, DateTime.utc(2026, 12, 25, 15));
      },
    );

    test('inserts every local event on the first pass', () async {
      final link = await repo.enableMirror(_calendar());

      final result = await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1'), _event(id: 'e2')],
      );

      expect(result.created, 2);
      expect(result.updated, 0);
      expect(result.deleted, 0);
      expect(api.eventsIn(link.googleCalendarId!), hasLength(2));
    });

    test('is idempotent: a second pass with unchanged events writes nothing',
        () async {
      await repo.enableMirror(_calendar());
      final events = [_event(id: 'e1'), _event(id: 'e2')];
      await repo.reconcile(calendar: _calendar(), events: events);

      api.calls.clear();
      final result = await repo.reconcile(calendar: _calendar(), events: events);

      expect(result.unchanged, 2);
      expect(result.totalWrites, 0);
      expect(result.hasChanges, isFalse);
      expect(
        api.calls.where((c) =>
            c == 'insertEvent' || c == 'updateEvent' || c == 'deleteEvent'),
        isEmpty,
      );
    });

    test('updates only the event whose version advanced', () async {
      await repo.enableMirror(_calendar());
      await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1'), _event(id: 'e2')],
      );

      final result = await repo.reconcile(
        calendar: _calendar(),
        events: [
          _event(id: 'e1', version: 2, name: 'Renamed'),
          _event(id: 'e2'),
        ],
      );

      expect(result.updated, 1);
      expect(result.unchanged, 1);
      expect(result.created, 0);
    });

    test('deletes remote events whose local counterpart is gone', () async {
      final link = await repo.enableMirror(_calendar());
      await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1'), _event(id: 'e2')],
      );

      final result = await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      expect(result.deleted, 1);
      expect(api.eventsIn(link.googleCalendarId!), hasLength(1));
      expect(
        api.eventsIn(link.googleCalendarId!).single.timeshareEventId,
        'e1',
      );
    });

    test('empties the mirror when every local event is deleted', () async {
      final link = await repo.enableMirror(_calendar());
      await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1'), _event(id: 'e2')],
      );

      final result =
          await repo.reconcile(calendar: _calendar(), events: []);

      expect(result.deleted, 2);
      expect(api.eventsIn(link.googleCalendarId!), isEmpty);
    });

    test('does not touch events belonging to another Timeshare calendar',
        () async {
      final linkA = await repo.enableMirror(_calendar(id: 'cal-1'));
      // A stray event tagged for a different Timeshare calendar, as could
      // happen if two mirrors were ever pointed at one Google calendar.
      await api.insertEvent(
        googleCalendarId: linkA.googleCalendarId!,
        event: GcalEventMapper.toGCalEvent(
          _event(id: 'other'),
          calendarId: 'cal-2',
        ),
      );

      await repo.reconcile(
        calendar: _calendar(id: 'cal-1'),
        events: [_event(id: 'e1')],
      );

      final survivors = api
          .eventsIn(linkA.googleCalendarId!)
          .map((e) => e.timeshareEventId)
          .toSet();
      expect(survivors, containsAll(['e1', 'other']));
    });

    test('sweeps a duplicate left by an interrupted earlier pass', () async {
      final link = await repo.enableMirror(_calendar());
      final desired =
          GcalEventMapper.toGCalEvent(_event(id: 'e1'), calendarId: 'cal-1');
      // Same Timeshare event inserted twice: what a crash between the insert
      // and its response would leave behind.
      await api.insertEvent(
          googleCalendarId: link.googleCalendarId!, event: desired);
      await api.insertEvent(
          googleCalendarId: link.googleCalendarId!, event: desired);

      final result = await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      expect(result.deleted, 1);
      expect(api.eventsIn(link.googleCalendarId!), hasLength(1));
    });

    test('converges rather than duplicating when a second device syncs first',
        () async {
      // Device A provisions and syncs.
      final link = await repo.enableMirror(_calendar());
      await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      // Device B shares the Google account but starts with an empty local
      // store, so it only knows the calendar link — not the event ids.
      final storeB = InMemoryMirrorLinkStore()
        ..save(GoogleCalendarLink(
          calendarId: 'cal-1',
          googleCalendarId: link.googleCalendarId,
        ));
      final repoB = GoogleCalendarMirrorRepository(
        api: api,
        auth: auth,
        store: storeB,
      );

      final result = await repoB.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      expect(result.created, 0);
      expect(result.unchanged, 1);
      expect(api.eventsIn(link.googleCalendarId!), hasLength(1));
    });

    test('re-provisions when the user deleted the calendar in Google', () async {
      final link = await repo.enableMirror(_calendar());
      await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      api.simulateRemoteCalendarDeletion(link.googleCalendarId!);

      final result = await repo.reconcile(
        calendar: _calendar(),
        events: [_event(id: 'e1')],
      );

      final relinked = (await repo.loadLinks())['cal-1']!;
      expect(relinked.googleCalendarId, isNot(link.googleCalendarId));
      expect(result.created, 1);
      expect(api.eventsIn(relinked.googleCalendarId!), hasLength(1));
    });

    test('marks the link synced and timestamps it on success', () async {
      await repo.enableMirror(_calendar());

      await repo.reconcile(calendar: _calendar(), events: [_event(id: 'e1')]);

      final link = (await repo.loadLinks())['cal-1']!;
      expect(link.status, MirrorStatus.synced);
      expect(link.lastSyncedAt, isNotNull);
      expect(link.lastError, isNull);
    });

    test('records the failure on the link and rethrows', () async {
      await repo.enableMirror(_calendar());
      api.failNextWith = const MirrorException(
        failure: MirrorFailure.rateLimited,
        message: 'Rate Limit Exceeded',
      );

      await expectLater(
        repo.reconcile(calendar: _calendar(), events: [_event(id: 'e1')]),
        throwsA(isA<MirrorException>()
            .having((e) => e.isRetryable, 'isRetryable', isTrue)),
      );

      final link = (await repo.loadLinks())['cal-1']!;
      expect(link.status, MirrorStatus.error);
      expect(link.lastError, 'Rate Limit Exceeded');
    });

    test('refuses to reconcile a calendar that was never enabled', () async {
      expect(
        () => repo.reconcile(calendar: _calendar(), events: []),
        throwsA(isA<MirrorException>().having(
          (e) => e.failure,
          'failure',
          MirrorFailure.calendarMissing,
        )),
      );
    });

    test('refuses when the Google grant was revoked', () async {
      await repo.enableMirror(_calendar());
      auth.connected = false;

      expect(
        () => repo.reconcile(calendar: _calendar(), events: []),
        throwsA(isA<MirrorException>()
            .having((e) => e.requiresReauth, 'requiresReauth', isTrue)),
      );
    });
  });

  group('disableMirror', () {
    test('drops the link and deletes the Google calendar by default', () async {
      await repo.enableMirror(_calendar());

      await repo.disableMirror('cal-1');

      expect(await repo.loadLinks(), isEmpty);
      expect(api.calendarCount, 0);
    });

    test('can opt out while leaving the Google calendar in place', () async {
      await repo.enableMirror(_calendar());

      await repo.disableMirror('cal-1', deleteRemote: false);

      expect(await repo.loadLinks(), isEmpty);
      expect(api.calendarCount, 1);
    });

    test('still clears the link when the remote delete fails', () async {
      await repo.enableMirror(_calendar());
      api.failNextWith = const MirrorException(
        failure: MirrorFailure.transport,
        message: 'network down',
      );

      await repo.disableMirror('cal-1');

      expect(await repo.loadLinks(), isEmpty);
    });
  });

  test('forgetAll clears local links without deleting Google data', () async {
    await repo.enableMirror(_calendar());

    await repo.forgetAll();

    expect(await repo.loadLinks(), isEmpty);
    expect(api.calendarCount, 1);
  });
}
