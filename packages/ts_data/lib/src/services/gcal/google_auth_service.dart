// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../rest_api_auth_service.dart';

/// An OAuth grant for the user's Google account.
///
/// Only the access token is used at request time; [refreshToken] is kept so a
/// long-lived mirror survives the ~1h access-token lifetime without another
/// consent prompt.
class GoogleCredential {
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAt;

  /// Which Google account the grant belongs to, shown in the UI so the user can
  /// tell *where* their events are being mirrored.
  final String? accountEmail;

  /// Scopes Google actually granted, which may be narrower than those asked
  /// for — the user can untick individual scopes on the consent screen.
  final List<String> grantedScopes;

  const GoogleCredential({
    required this.accessToken,
    required this.expiresAt,
    this.refreshToken,
    this.accountEmail,
    this.grantedScopes = const [],
  });

  /// Treats a credential within [skew] of expiry as already expired so a
  /// request is not fired with a token that dies mid-flight.
  bool isExpired({Duration skew = const Duration(minutes: 1)}) =>
      DateTime.now().add(skew).isAfter(expiresAt);

  /// Whether the grant covers writing to app-created calendars. A user who
  /// unticked the calendar scope leaves us authenticated but useless.
  bool get canMirror => grantedScopes.contains(GcalConstants.scopeAppCreated);

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
        'accountEmail': accountEmail,
        'grantedScopes': grantedScopes,
      };

  factory GoogleCredential.fromJson(Map<String, dynamic> json) =>
      GoogleCredential(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String?,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        accountEmail: json['accountEmail'] as String?,
        grantedScopes:
            (json['grantedScopes'] as List<dynamic>? ?? const []).cast<String>(),
      );
}

/// Obtains and refreshes the Google OAuth grant used for calendar mirroring.
///
/// Deliberately separate from [AuthService]: signing out of Google must not
/// sign the user out of Timeshare, and a revoked Google grant must degrade to
/// "mirror off", never to "logged out".
abstract class GoogleAuthService {
  /// The cached grant, or null when no Google account is connected.
  GoogleCredential? get credential;

  /// Whether a usable, calendar-scoped grant is currently held.
  bool get isConnected;

  /// Runs the interactive consent flow and stores the resulting grant.
  /// Throws [MirrorException] with [MirrorFailure.notAuthorized] if the user
  /// cancels or declines the calendar scope.
  Future<GoogleCredential> connect();

  /// Revokes the grant with Google and clears local state.
  Future<void> disconnect();

  /// Restores a previously stored grant on app start.
  /// Returns true if a usable grant was recovered.
  Future<bool> loadStoredCredential();

  /// Returns a non-expired access token, refreshing if needed.
  /// Throws [MirrorException] with [MirrorFailure.notAuthorized] when the grant
  /// is missing or can no longer be refreshed.
  Future<String> accessToken();
}

/// A [GoogleAuthService] that takes its grant from an already-obtained token
/// instead of running an interactive flow.
///
/// This is the prototype's stand-in for a real sign-in plugin. It exists so the
/// mirroring engine can be exercised end-to-end against the live Google API —
/// with a token from the OAuth playground or a `--dart-define` — before the
/// platform OAuth setup (client ids, redirect URIs, consent screen) is done.
/// It performs **no** refresh: once the injected token expires, mirroring
/// reports [MirrorFailure.notAuthorized] until a new one is supplied.
class StaticTokenGoogleAuthService implements GoogleAuthService {
  final SecureStorage _storage;
  GoogleCredential? _credential;

  StaticTokenGoogleAuthService({required SecureStorage storage})
      : _storage = storage;

  /// Injects a token obtained out of band. [ttl] mirrors Google's default
  /// access-token lifetime.
  Future<GoogleCredential> adoptToken(
    String accessToken, {
    String? accountEmail,
    Duration ttl = const Duration(hours: 1),
    List<String> grantedScopes = GcalConstants.scopes,
  }) async {
    final credential = GoogleCredential(
      accessToken: accessToken,
      expiresAt: DateTime.now().add(ttl),
      accountEmail: accountEmail,
      grantedScopes: grantedScopes,
    );
    _credential = credential;
    await _storage.write(
      key: GcalConstants.credentialStorageKey,
      value: jsonEncode(credential.toJson()),
    );
    return credential;
  }

  @override
  GoogleCredential? get credential => _credential;

  @override
  bool get isConnected {
    final c = _credential;
    return c != null && !c.isExpired() && c.canMirror;
  }

  @override
  Future<GoogleCredential> connect() async {
    final c = _credential;
    if (c == null) {
      throw const MirrorException(
        failure: MirrorFailure.notAuthorized,
        message: 'No Google token supplied. Call adoptToken() first, or swap '
            'in the interactive GoogleAuthService implementation.',
      );
    }
    return c;
  }

  @override
  Future<void> disconnect() async {
    _credential = null;
    await _storage.delete(key: GcalConstants.credentialStorageKey);
  }

  @override
  Future<bool> loadStoredCredential() async {
    final raw = await _storage.read(key: GcalConstants.credentialStorageKey);
    if (raw == null) return false;
    try {
      _credential = GoogleCredential.fromJson(jsonDecode(raw));
    } catch (_) {
      // A credential we cannot parse is worse than none: drop it so the user
      // is prompted to reconnect rather than hitting decode errors forever.
      await _storage.delete(key: GcalConstants.credentialStorageKey);
      return false;
    }
    return isConnected;
  }

  @override
  Future<String> accessToken() async {
    final c = _credential;
    if (c == null) {
      throw const MirrorException(
        failure: MirrorFailure.notAuthorized,
        message: 'No Google account connected.',
      );
    }
    if (c.isExpired()) {
      throw const MirrorException(
        failure: MirrorFailure.notAuthorized,
        message: 'Google session expired. Reconnect your Google account.',
      );
    }
    return c.accessToken;
  }
}
