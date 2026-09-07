// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../../services/rest_api_auth_service.dart';

/// Persists which Timeshare calendars are mirrored, and to which Google
/// calendar.
///
/// Only the *calendar-level* links live here. Per-event id mappings are
/// deliberately not stored: they are recovered from Google's private extended
/// properties on every pass, so a reinstall, a second device, or a cleared
/// cache costs one extra list call rather than a duplicated calendar.
abstract class MirrorLinkStore {
  Future<Map<String, GoogleCalendarLink>> loadAll();
  Future<void> save(GoogleCalendarLink link);
  Future<void> remove(String calendarId);
  Future<void> clear();
}

/// [MirrorLinkStore] backed by the platform's secure storage.
///
/// Reuses the same [SecureStorage] seam as the auth service. Note that
/// `RestApiAuthService.logout()` deletes its own keys individually rather than
/// calling `deleteAll()`, so signing out does **not** clear these links — the
/// logout path must call `MirrorController.forgetAll()` explicitly.
class SecureStorageMirrorLinkStore implements MirrorLinkStore {
  final SecureStorage _storage;

  SecureStorageMirrorLinkStore({required SecureStorage storage})
      : _storage = storage;

  @override
  Future<Map<String, GoogleCalendarLink>> loadAll() async {
    final raw = await _storage.read(key: GcalConstants.linkStorageKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (id, json) => MapEntry(
          id,
          GoogleCalendarLink.fromJson(json as Map<String, dynamic>),
        ),
      );
    } catch (_) {
      // Corrupt state must not brick the app. Losing the links only means the
      // next opt-in re-discovers or re-creates the Google calendar.
      await _storage.delete(key: GcalConstants.linkStorageKey);
      return {};
    }
  }

  @override
  Future<void> save(GoogleCalendarLink link) async {
    final links = await loadAll();
    links[link.calendarId] = link;
    await _write(links);
  }

  @override
  Future<void> remove(String calendarId) async {
    final links = await loadAll();
    links.remove(calendarId);
    await _write(links);
  }

  @override
  Future<void> clear() =>
      _storage.delete(key: GcalConstants.linkStorageKey);

  Future<void> _write(Map<String, GoogleCalendarLink> links) => _storage.write(
        key: GcalConstants.linkStorageKey,
        value: jsonEncode(links.map((id, link) => MapEntry(id, link.toJson()))),
      );
}

/// Non-persistent [MirrorLinkStore] for tests and mock mode.
class InMemoryMirrorLinkStore implements MirrorLinkStore {
  final Map<String, GoogleCalendarLink> _links = {};

  @override
  Future<Map<String, GoogleCalendarLink>> loadAll() async =>
      Map.of(_links);

  @override
  Future<void> save(GoogleCalendarLink link) async =>
      _links[link.calendarId] = link;

  @override
  Future<void> remove(String calendarId) async => _links.remove(calendarId);

  @override
  Future<void> clear() async => _links.clear();
}
