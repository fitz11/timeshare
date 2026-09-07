// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';

/// Device-local preference storage.
final userPreferencesProvider = Provider<UserPreferences>((ref) {
  return SecureStorageUserPreferences(storage: FlutterSecureStorageImpl());
});

/// The user's default IANA time zone.
///
/// Exposed as a plain [String] rather than an `AsyncValue` so every caller —
/// the event form, the event list, the mirror — can read a usable zone
/// synchronously. It starts at [TimeZoneConstants.defaultZone] and is replaced
/// once the stored preference loads, which is why the initial value must be a
/// sensible default rather than a null or a sentinel.
class DefaultTimeZone extends Notifier<String> {
  UserPreferences get _preferences => ref.read(userPreferencesProvider);

  /// Set once the user picks a zone in this session.
  ///
  /// The startup [load] is asynchronous, so a user who changes their zone in
  /// the first moments after launch would otherwise have the in-flight read
  /// land afterwards and silently revert them.
  bool _chosenByUser = false;

  @override
  String build() {
    ref.keepAlive();
    // Kick off the load; the state updates in place when it lands.
    Future.microtask(load);
    return TimeZoneConstants.defaultZone;
  }

  /// Reads the stored zone, leaving the default in place if none is set.
  Future<void> load() async {
    final stored = await _preferences.readDefaultTimeZone();
    // An explicit choice made while this read was in flight wins over it.
    if (_chosenByUser || stored == null) return;
    state = stored;
  }

  /// Persists [zoneName] as the user's default zone.
  ///
  /// Rejects a zone the tz database does not know rather than storing a value
  /// that would silently behave as UTC everywhere it is used.
  Future<void> set(String zoneName) async {
    if (!TimeZones.isValid(zoneName)) return;
    _chosenByUser = true;
    state = zoneName;
    await _preferences.writeDefaultTimeZone(zoneName);
  }

  /// Restores the built-in default and forgets the stored preference.
  Future<void> reset() async {
    _chosenByUser = true;
    state = TimeZoneConstants.defaultZone;
    await _preferences.clear();
  }
}

final defaultTimeZoneProvider = NotifierProvider<DefaultTimeZone, String>(
  DefaultTimeZone.new,
);

/// The zones offered in the picker, with any zone the user has already chosen
/// folded in so a value set on another device is never dropped from the list.
final timeZoneOptionsProvider = Provider<List<String>>((ref) {
  final current = ref.watch(defaultTimeZoneProvider);
  const common = TimeZoneConstants.commonZones;
  if (common.contains(current)) return common;
  return [current, ...common];
});
