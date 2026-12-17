// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';

/// Minimal [CalendarRepository] that only answers the one call the mirror
/// controller makes; every other member is unreachable in these tests.
class _StubCalendarRepo implements CalendarRepository {
  final Map<String, List<Event>> eventsByCalendar;
  _StubCalendarRepo(this.eventsByCalendar);

  @override
  Future<List<Event>> getEventsForCalendar(String calendarId) async =>
      eventsByCalendar[calendarId] ?? const [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} not stubbed');
}

class _StubGoogleAuth implements GoogleAuthService {
  bool connected = true;
  int connectCalls = 0;
  int disconnectCalls = 0;

  @override
  GoogleCredential? get credential => connected
      ? GoogleCredential(
          accessToken: 'token',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          accountEmail: 'user@example.com',
          grantedScopes: GcalConstants.scopes,
        )
      : null;

  @override
  bool get isConnected => connected;

  @override
  Future<GoogleCredential> connect() async {
    connectCalls++;
    connected = true;
    return credential!;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    connected = false;
  }

  @override
  Future<bool> loadStoredCredential() async => connected;

  @override
  Future<String> accessToken() async => 'token';
}

Calendar _calendar({String id = 'cal-1'}) =>
    Calendar(id: id, owner: 'u1', name: 'Trips');

Event _event({required String id, int version = 1}) => Event(
      id: id,
      name: 'Event $id',
      time: DateTime.utc(2026, 7, 1, 10),
      version: version,
    );

void main() {
  late InMemoryGoogleCalendarApi api;
  late _StubGoogleAuth auth;
  late InMemoryMirrorLinkStore store;
  late _StubCalendarRepo calendarRepo;
  late ProviderContainer container;

  MirrorController controller() =>
      container.read(mirrorControllerProvider.notifier);
  MirrorState state() => container.read(mirrorControllerProvider);

  setUp(() {
    api = InMemoryGoogleCalendarApi();
    auth = _StubGoogleAuth();
    store = InMemoryMirrorLinkStore();
    calendarRepo = _StubCalendarRepo({
      'cal-1': [_event(id: 'e1'), _event(id: 'e2')],
    });

    container = ProviderContainer(
      overrides: [
        googleAuthServiceProvider.overrideWithValue(auth),
        googleCalendarApiProvider.overrideWithValue(api),
        mirrorLinkStoreProvider.overrideWithValue(store),
        calendarRepositoryProvider.overrideWithValue(calendarRepo),
        googleMirrorRepositoryProvider.overrideWithValue(
          GoogleCalendarMirrorRepository(api: api, auth: auth, store: store),
        ),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('starts with nothing mirrored', () {
    expect(state().links, isEmpty);
    expect(state().isMirrored('cal-1'), isFalse);
    expect(state().statusFor('cal-1'), MirrorStatus.off);
  });

  test('enableMirror provisions and performs the first sync', () async {
    await controller().enableMirror(_calendar());

    expect(state().isMirrored('cal-1'), isTrue);
    expect(state().statusFor('cal-1'), MirrorStatus.synced);
    expect(state().error, isNull);
    expect(state().busy, isFalse);

    final googleCalendarId = state().links['cal-1']!.googleCalendarId!;
    expect(api.eventsIn(googleCalendarId), hasLength(2));
  });

  test('disableMirror clears the link and removes the Google calendar',
      () async {
    await controller().enableMirror(_calendar());

    await controller().disableMirror('cal-1');

    expect(state().isMirrored('cal-1'), isFalse);
    expect(api.calendarCount, 0);
  });

  test('syncCalendar is a no-op for a calendar that is not mirrored', () async {
    api.calls.clear();

    await controller().syncCalendar(_calendar());

    expect(api.calls, isEmpty);
  });

  test('syncCalendar pushes newly added events', () async {
    await controller().enableMirror(_calendar());
    final googleCalendarId = state().links['cal-1']!.googleCalendarId!;
    calendarRepo.eventsByCalendar['cal-1'] = [
      _event(id: 'e1'),
      _event(id: 'e2'),
      _event(id: 'e3'),
    ];

    await controller().syncCalendar(_calendar());

    expect(api.eventsIn(googleCalendarId), hasLength(3));
    expect(state().statusFor('cal-1'), MirrorStatus.synced);
  });

  test('syncCalendar removes events deleted in Timeshare', () async {
    await controller().enableMirror(_calendar());
    final googleCalendarId = state().links['cal-1']!.googleCalendarId!;
    calendarRepo.eventsByCalendar['cal-1'] = [_event(id: 'e1')];

    await controller().syncCalendar(_calendar());

    expect(api.eventsIn(googleCalendarId), hasLength(1));
  });

  test('a mirror failure surfaces as state, never as a thrown exception',
      () async {
    await controller().enableMirror(_calendar());
    api.failNextWith = const MirrorException(
      failure: MirrorFailure.rateLimited,
      message: 'Rate Limit Exceeded',
    );

    // Must not throw: a Google outage cannot be allowed to break Timeshare.
    await controller().syncCalendar(_calendar());

    expect(state().error, 'Rate Limit Exceeded');
    expect(state().busy, isFalse);
    expect(state().statusFor('cal-1'), MirrorStatus.error);
  });

  test('a later successful sync clears the previous error', () async {
    await controller().enableMirror(_calendar());
    api.failNextWith = const MirrorException(
      failure: MirrorFailure.transport,
      message: 'network down',
    );
    await controller().syncCalendar(_calendar());
    expect(state().error, isNotNull);

    await controller().syncCalendar(_calendar());

    expect(state().error, isNull);
    expect(state().statusFor('cal-1'), MirrorStatus.synced);
  });

  test('enabling without a connected account reports, but does not throw',
      () async {
    auth.connected = false;

    await controller().enableMirror(_calendar());

    expect(state().isMirrored('cal-1'), isFalse);
    expect(state().error, isNotNull);
  });

  test('syncAll skips entirely when no Google account is connected', () async {
    auth.connected = false;
    api.calls.clear();

    await controller().syncAll([_calendar()]);

    expect(api.calls, isEmpty);
  });

  test('syncAll only touches calendars that opted in', () async {
    await controller().enableMirror(_calendar(id: 'cal-1'));
    api.calls.clear();

    await controller().syncAll([_calendar(id: 'cal-1'), _calendar(id: 'cal-2')]);

    expect(api.calls, contains('listMirroredEvents'));
    expect(state().isMirrored('cal-2'), isFalse);
  });

  test('disconnecting keeps links so reconnecting resumes the same mirrors',
      () async {
    await controller().enableMirror(_calendar());
    final googleCalendarId = state().links['cal-1']!.googleCalendarId;

    await controller().disconnectGoogleAccount();
    await controller().connectGoogleAccount();

    expect(auth.disconnectCalls, 1);
    expect(auth.connectCalls, 1);
    expect(state().links['cal-1']?.googleCalendarId, googleCalendarId);
    expect(api.calendarCount, 1);
  });

  test('forgetAll drops local state but leaves Google data alone', () async {
    await controller().enableMirror(_calendar());

    await controller().forgetAll();

    expect(state().links, isEmpty);
    expect(api.calendarCount, 1);
  });

  group('mirrorAutoSyncProvider', () {
    /// A container like the shared one, plus a fixed calendar list and the
    /// feature flag under test.
    ProviderContainer autoSyncContainer({required bool enabled}) {
      final scoped = ProviderContainer(
        overrides: [
          googleMirrorEnabledProvider.overrideWithValue(enabled),
          calendarsProvider.overrideWithValue(AsyncData([_calendar()])),
          googleAuthServiceProvider.overrideWithValue(auth),
          googleCalendarApiProvider.overrideWithValue(api),
          mirrorLinkStoreProvider.overrideWithValue(store),
          calendarRepositoryProvider.overrideWithValue(calendarRepo),
          googleMirrorRepositoryProvider.overrideWithValue(
            GoogleCalendarMirrorRepository(api: api, auth: auth, store: store),
          ),
        ],
      );
      addTearDown(scoped.dispose);
      return scoped;
    }

    Future<void> mirrorThenAutoSync(ProviderContainer scoped) async {
      await scoped
          .read(mirrorControllerProvider.notifier)
          .enableMirror(_calendar());
      api.calls.clear();
      scoped.read(mirrorAutoSyncProvider);
      await pumpEventQueue();
    }

    test('syncs a connected, mirrored calendar when enabled', () async {
      await mirrorThenAutoSync(autoSyncContainer(enabled: true));

      expect(api.calls, isNotEmpty);
    });

    test('does nothing when mirroring is disabled for the build', () async {
      // Even with a connected account and an opted-in calendar — e.g. a
      // credential left in storage by a development session.
      await mirrorThenAutoSync(autoSyncContainer(enabled: false));

      expect(api.calls, isEmpty);
    });
  });

  group('auto-sync throttling', () {
    test('throttles a second automatic pass within the interval', () async {
      await controller().enableMirror(_calendar());
      await controller().syncAll([_calendar()]);
      api.calls.clear();

      await controller().syncAll([_calendar()]);

      expect(api.calls, isEmpty);
    });

    test('a user-initiated sync bypasses the throttle', () async {
      await controller().enableMirror(_calendar());
      await controller().syncAll([_calendar()]);
      api.calls.clear();

      await controller().syncAll([_calendar()], force: true);

      expect(api.calls, contains('listMirroredEvents'));
    });
  });

  test('restore reloads links persisted by an earlier session', () async {
    await store.save(const GoogleCalendarLink(
      calendarId: 'cal-1',
      googleCalendarId: 'gcal-existing',
      status: MirrorStatus.synced,
    ));

    await controller().restore();

    expect(state().isMirrored('cal-1'), isTrue);
    expect(state().statusFor('cal-1'), MirrorStatus.synced);
  });
}
