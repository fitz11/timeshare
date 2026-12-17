// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_data/ts_data.dart';

/// Whether this build offers Google Calendar mirroring at all.
///
/// Off by default because real Google sign-in does not exist yet: the wired
/// [StaticTokenGoogleAuthService] only accepts a token handed to it, so in a
/// production build the Connect button could only fail. Mock mode turns it on,
/// since there the whole feature runs against an in-memory Google API. Flip the
/// default once an interactive sign-in replaces the static-token service (see
/// docs/GOOGLE_CALENDAR_MIRRORING.md §4.1).
final googleMirrorEnabledProvider = Provider<bool>((ref) => false);

/// Google OAuth grant used for calendar mirroring.
///
/// The prototype wires the token-injection implementation; swapping in an
/// interactive one is a change to this single provider.
final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return StaticTokenGoogleAuthService(storage: FlutterSecureStorageImpl());
});

/// Persistence for the per-calendar mirror links.
final mirrorLinkStoreProvider = Provider<MirrorLinkStore>((ref) {
  return SecureStorageMirrorLinkStore(storage: FlutterSecureStorageImpl());
});

/// The Google Calendar v3 client.
final googleCalendarApiProvider = Provider<GoogleCalendarApi>((ref) {
  return HttpGoogleCalendarApi(auth: ref.watch(googleAuthServiceProvider));
});

/// Mirroring repository — the one seam the UI and controller talk to.
///
/// Moving mirroring to the Django backend later replaces this provider with a
/// REST-backed implementation; nothing above it changes.
final googleMirrorRepositoryProvider = Provider<GoogleMirrorRepository>((ref) {
  return GoogleCalendarMirrorRepository(
    api: ref.watch(googleCalendarApiProvider),
    auth: ref.watch(googleAuthServiceProvider),
    store: ref.watch(mirrorLinkStoreProvider),
  );
});

/// Whether a usable Google grant is currently held.
final googleAccountConnectedProvider = Provider<bool>((ref) {
  return ref.watch(googleAuthServiceProvider).isConnected;
});

/// The connected Google account's email, for display.
final googleAccountEmailProvider = Provider<String?>((ref) {
  return ref.watch(googleAuthServiceProvider).credential?.accountEmail;
});
