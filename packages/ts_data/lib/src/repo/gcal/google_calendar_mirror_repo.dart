// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../../services/gcal/google_auth_service.dart';
import '../../services/gcal/google_calendar_api.dart';
import 'gcal_event_mapper.dart';
import 'google_mirror_repo.dart';
import 'mirror_link_store.dart';

const _tag = 'GoogleMirror';

/// Google Calendar implementation of [GoogleMirrorRepository].
///
/// The reconcile is a **stateless three-way diff**. Rather than remembering
/// what it pushed last time, each pass lists the events Google already holds
/// for this Timeshare calendar (found by the private back-pointer written at
/// insert time) and compares them against the current local events:
///
/// * local, no remote  → insert
/// * local + remote, version differs → update
/// * local + remote, same version    → skip
/// * remote, no local   → delete
///
/// Because the remote copy carries the Timeshare event id and version, the
/// same pass run from a second device converges on the same answer instead of
/// duplicating events — the failure mode a locally-cached id map would have.
class GoogleCalendarMirrorRepository implements GoogleMirrorRepository {
  final GoogleCalendarApi _api;
  final GoogleAuthService _auth;
  final MirrorLinkStore _store;
  final AppLogger _logger;

  GoogleCalendarMirrorRepository({
    required GoogleCalendarApi api,
    required GoogleAuthService auth,
    required MirrorLinkStore store,
    AppLogger? logger,
  })  : _api = api,
        _auth = auth,
        _store = store,
        _logger = logger ?? AppLogger();

  @override
  Future<Map<String, GoogleCalendarLink>> loadLinks() => _store.loadAll();

  @override
  Future<GoogleCalendarLink> enableMirror(Calendar calendar) async {
    _requireConnected();

    final existing = (await _store.loadAll())[calendar.id];

    // Re-adopt an existing Google calendar when we already have a link and it
    // is still there, so toggling off and on does not strand a duplicate.
    if (existing?.googleCalendarId != null) {
      final remote = await _api.getCalendar(existing!.googleCalendarId!);
      if (remote != null) {
        final link = existing.copyWith(
          status: MirrorStatus.pending,
          lastError: null,
        );
        await _store.save(link);
        return link;
      }
    }

    final created = await _api.createCalendar(
      summary: GcalEventMapper.calendarSummary(calendar),
      description: GcalConstants.calendarMarker,
    );
    final link = GoogleCalendarLink(
      calendarId: calendar.id,
      googleCalendarId: created.id,
      status: MirrorStatus.pending,
    );
    await _store.save(link);
    _logger.info(
      'Provisioned Google calendar ${created.id} for ${calendar.id}',
      tag: _tag,
    );
    return link;
  }

  @override
  Future<void> disableMirror(String calendarId, {bool deleteRemote = true}) async {
    final link = (await _store.loadAll())[calendarId];
    // Drop the local link first: if the remote delete fails, the user has still
    // opted out, and a stale Google calendar is recoverable by hand whereas a
    // link the UI cannot clear is not.
    await _store.remove(calendarId);

    if (!deleteRemote || link?.googleCalendarId == null) return;
    try {
      await _api.deleteCalendar(link!.googleCalendarId!);
    } on MirrorException catch (e) {
      _logger.warning(
        'Could not delete mirrored calendar for $calendarId: ${e.message}',
        tag: _tag,
      );
    }
  }

  @override
  Future<MirrorSyncResult> reconcile({
    required Calendar calendar,
    required List<Event> events,
  }) async {
    _requireConnected();

    final stored = (await _store.loadAll())[calendar.id];
    if (stored == null) {
      throw MirrorException(
        failure: MirrorFailure.calendarMissing,
        message: 'Calendar ${calendar.id} is not mirrored.',
      );
    }
    // Bound to a fresh non-nullable local: `link` is reassigned by
    // re-provisioning below, which would otherwise discard the null promotion.
    var link = stored;

    await _store.save(link.copyWith(status: MirrorStatus.syncing));

    // Everything that can talk to Google lives inside this try, the existence
    // probe included: a failure there is just as much a failed pass as one
    // during the diff, and must land on the link so the UI can show it.
    try {
      // The user may have deleted the mirrored calendar directly in Google.
      // Re-provision rather than failing every pass from here on.
      if (link.googleCalendarId == null ||
          await _api.getCalendar(link.googleCalendarId!) == null) {
        link = await _reprovision(calendar);
      }

      final result = await _diffAndApply(
        calendar: calendar,
        events: events,
        googleCalendarId: link.googleCalendarId!,
      );
      await _store.save(link.copyWith(
        status: MirrorStatus.synced,
        lastSyncedAt: DateTime.now(),
        lastError: null,
      ));
      return result;
    } on MirrorException catch (e) {
      await _store.save(link.copyWith(
        status: MirrorStatus.error,
        lastError: e.message,
      ));
      rethrow;
    }
  }

  @override
  Future<void> forgetAll() => _store.clear();

  // ---- internals ----

  Future<GoogleCalendarLink> _reprovision(Calendar calendar) async {
    _logger.warning(
      'Mirrored calendar for ${calendar.id} is gone; re-creating',
      tag: _tag,
    );
    final created = await _api.createCalendar(
      summary: GcalEventMapper.calendarSummary(calendar),
      description: GcalConstants.calendarMarker,
    );
    final link = GoogleCalendarLink(
      calendarId: calendar.id,
      googleCalendarId: created.id,
      status: MirrorStatus.pending,
    );
    await _store.save(link);
    return link;
  }

  Future<MirrorSyncResult> _diffAndApply({
    required Calendar calendar,
    required List<Event> events,
    required String googleCalendarId,
  }) async {
    final remote = await _api.listMirroredEvents(
      googleCalendarId: googleCalendarId,
      timeshareCalendarId: calendar.id,
    );

    // Index remote events by the Timeshare id they carry. Anything without a
    // back-pointer, or a duplicate of one we have already seen, is treated as
    // orphaned and swept below — that is how a half-finished earlier pass
    // (insert succeeded, app killed before the response was recorded) heals.
    final remoteByLocalId = <String, GCalEvent>{};
    final orphans = <GCalEvent>[];
    for (final candidate in remote) {
      final localId = candidate.timeshareEventId;
      if (localId == null || candidate.id == null) continue;
      if (remoteByLocalId.containsKey(localId)) {
        orphans.add(candidate);
      } else {
        remoteByLocalId[localId] = candidate;
      }
    }

    var created = 0;
    var updated = 0;
    var unchanged = 0;

    for (final event in events) {
      final desired = GcalEventMapper.toGCalEvent(event, calendarId: calendar.id);
      final match = remoteByLocalId.remove(event.id);

      if (match == null) {
        await _api.insertEvent(
          googleCalendarId: googleCalendarId,
          event: desired,
        );
        created++;
      } else if (GcalEventMapper.isUpToDate(event, match)) {
        unchanged++;
      } else {
        await _api.updateEvent(
          googleCalendarId: googleCalendarId,
          googleEventId: match.id!,
          event: desired,
        );
        updated++;
      }
    }

    // Whatever is left in the map has no local counterpart: it was deleted in
    // Timeshare (possibly on another device) while this mirror was offline.
    final stale = [...remoteByLocalId.values, ...orphans];
    for (final leftover in stale) {
      await _api.deleteEvent(
        googleCalendarId: googleCalendarId,
        googleEventId: leftover.id!,
      );
    }

    return MirrorSyncResult(
      calendarId: calendar.id,
      created: created,
      updated: updated,
      deleted: stale.length,
      unchanged: unchanged,
    );
  }

  void _requireConnected() {
    if (!_auth.isConnected) {
      throw const MirrorException(
        failure: MirrorFailure.notAuthorized,
        message: 'Connect a Google account to mirror calendars.',
      );
    }
  }
}
