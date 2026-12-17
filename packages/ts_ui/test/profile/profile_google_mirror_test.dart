// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_state/ts_state.dart';
import 'package:ts_test_support/ts_test_support.dart';
import 'package:ts_ui/ts_ui.dart';

/// A signed-in Google account, so an enabled card has something to show
/// without touching platform secure storage.
class _ConnectedGoogleAuth implements GoogleAuthService {
  @override
  GoogleCredential? get credential => GoogleCredential(
        accessToken: 'token',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        grantedScopes: GcalConstants.scopes,
      );

  @override
  bool get isConnected => true;

  @override
  Future<GoogleCredential> connect() async => credential!;

  @override
  Future<void> disconnect() async {}

  @override
  Future<bool> loadStoredCredential() async => true;

  @override
  Future<String> accessToken() async => 'token';
}

Future<void> _pumpProfile(WidgetTester tester, {required bool enabled}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final auth = _ConnectedGoogleAuth();
  final api = InMemoryGoogleCalendarApi();
  final store = InMemoryMirrorLinkStore();

  await tester.pumpWidget(
    createTestProviderScope(
      overrides: [
        googleMirrorEnabledProvider.overrideWithValue(enabled),
        // A fixed list instead of the repository's 30s polling stream, whose
        // timer would outlive the test.
        calendarsProvider.overrideWithValue(const AsyncData([])),
        googleAuthServiceProvider.overrideWithValue(auth),
        googleCalendarApiProvider.overrideWithValue(api),
        mirrorLinkStoreProvider.overrideWithValue(store),
        googleMirrorRepositoryProvider.overrideWithValue(
          GoogleCalendarMirrorRepository(api: api, auth: auth, store: store),
        ),
      ],
      // The real theme: the profile reads its SemanticColors extension.
      child: MaterialApp(
        theme: buildTheme(lightColorScheme, Brightness.light),
        home: const Scaffold(body: ProfilePage()),
      ),
    ),
  );
  // Let the mocked current-user and calendar loads land. Not pumpAndSettle:
  // the loading spinner animates forever if a load never completes, and the
  // assertion below would then fail with a clearer message than a timeout.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(TimeZones.initialize);

  test('Google mirroring is off unless a build turns it on', () {
    // Real Google sign-in does not exist yet; shipping this on would put a
    // Connect button in production that can only fail.
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(googleMirrorEnabledProvider), isFalse);
  });

  group('ProfilePage Google Calendar card', () {
    testWidgets('is hidden by default', (tester) async {
      await _pumpProfile(tester, enabled: false);

      // Proves the profile itself rendered, so the absence below is real.
      expect(find.text('Default Time Zone'), findsOneWidget);
      expect(find.byType(GoogleMirrorCard), findsNothing);
    });

    testWidgets('is shown when mirroring is enabled', (tester) async {
      await _pumpProfile(tester, enabled: true);

      expect(find.byType(GoogleMirrorCard), findsOneWidget);
    });
  });
}
