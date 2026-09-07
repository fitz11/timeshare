// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';
import '../rest_api_auth_service.dart';

/// Device-local user preferences.
///
/// The default time zone lives here rather than on [AppUser] because the
/// Timeshare API has no field for it: adding one needs a Django model change,
/// a migration and an API bump. Keeping it local means the preference does not
/// follow the user between devices — an accepted limitation for now, and the
/// reason this is an interface, so a server-backed implementation can replace
/// it without touching the providers or UI above.
abstract class UserPreferences {
  /// The user's chosen IANA zone, or null if they have never set one.
  Future<String?> readDefaultTimeZone();

  /// Stores [zoneName] as the user's default zone.
  Future<void> writeDefaultTimeZone(String zoneName);

  /// Clears all stored preferences, for sign-out.
  Future<void> clear();
}

/// [UserPreferences] backed by the platform's secure storage.
///
/// Secure storage is not strictly required for a time zone, but it is the only
/// key-value store the app already depends on; adding `shared_preferences`
/// purely for this would be a new dependency for no benefit.
class SecureStorageUserPreferences implements UserPreferences {
  final SecureStorage _storage;

  SecureStorageUserPreferences({required SecureStorage storage})
      : _storage = storage;

  @override
  Future<String?> readDefaultTimeZone() async {
    final stored = await _storage.read(
      key: TimeZoneConstants.defaultZoneStorageKey,
    );
    if (stored == null || stored.isEmpty) return null;
    // A zone that no longer resolves (dropped or renamed between tzdata
    // releases) is treated as unset so the user falls back to the default
    // rather than to a zone that silently behaves as UTC.
    return TimeZones.isValid(stored) ? stored : null;
  }

  @override
  Future<void> writeDefaultTimeZone(String zoneName) => _storage.write(
        key: TimeZoneConstants.defaultZoneStorageKey,
        value: zoneName,
      );

  @override
  Future<void> clear() =>
      _storage.delete(key: TimeZoneConstants.defaultZoneStorageKey);
}

/// Non-persistent [UserPreferences] for tests and mock mode.
class InMemoryUserPreferences implements UserPreferences {
  String? _defaultTimeZone;

  InMemoryUserPreferences({String? defaultTimeZone})
      : _defaultTimeZone = defaultTimeZone;

  @override
  Future<String?> readDefaultTimeZone() async => _defaultTimeZone;

  @override
  Future<void> writeDefaultTimeZone(String zoneName) async =>
      _defaultTimeZone = zoneName;

  @override
  Future<void> clear() async => _defaultTimeZone = null;
}
