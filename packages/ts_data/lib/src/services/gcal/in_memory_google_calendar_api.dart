// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'google_calendar_api.dart';

/// In-memory [GoogleCalendarApi] that behaves like the real one.
///
/// Backs both the offline mock entry point and the mirroring tests, so the
/// reconcile logic is exercised against realistic semantics — server-assigned
/// ids, `privateExtendedProperty` filtering, missing-calendar errors — without
/// a network or Google credentials.
class InMemoryGoogleCalendarApi implements GoogleCalendarApi {
  final Map<String, GCalCalendar> _calendars = {};
  final Map<String, Map<String, GCalEvent>> _events = {};

  var _nextCalendarId = 0;
  var _nextEventId = 0;

  /// Every call made, in order, for assertions like "the second pass wrote
  /// nothing".
  final List<String> calls = [];

  /// When set, the next matching call throws instead of succeeding. Used to
  /// test partial-failure recovery.
  MirrorException? failNextWith;

  /// Read-only view of a calendar's events, for test assertions.
  List<GCalEvent> eventsIn(String googleCalendarId) =>
      _events[googleCalendarId]?.values.toList() ?? const [];

  int get calendarCount => _calendars.length;

  void _record(String call) {
    calls.add(call);
    final failure = failNextWith;
    if (failure != null) {
      failNextWith = null;
      throw failure;
    }
  }

  @override
  Future<GCalCalendar> createCalendar({
    required String summary,
    String? description,
  }) async {
    _record('createCalendar');
    final id = 'gcal-${_nextCalendarId++}@group.calendar.google.com';
    final calendar =
        GCalCalendar(id: id, summary: summary, description: description);
    _calendars[id] = calendar;
    _events[id] = {};
    return calendar;
  }

  @override
  Future<GCalCalendar?> getCalendar(String googleCalendarId) async {
    _record('getCalendar');
    return _calendars[googleCalendarId];
  }

  @override
  Future<void> deleteCalendar(String googleCalendarId) async {
    _record('deleteCalendar');
    _calendars.remove(googleCalendarId);
    _events.remove(googleCalendarId);
  }

  /// Simulates the user deleting the mirrored calendar in Google's own UI.
  void simulateRemoteCalendarDeletion(String googleCalendarId) {
    _calendars.remove(googleCalendarId);
    _events.remove(googleCalendarId);
  }

  @override
  Future<List<GCalEvent>> listMirroredEvents({
    required String googleCalendarId,
    required String timeshareCalendarId,
  }) async {
    _record('listMirroredEvents');
    final events = _events[googleCalendarId];
    if (events == null) throw _missing(googleCalendarId);
    return events.values
        .where((e) =>
            e.privateProperties[GcalConstants.propCalendarId] ==
            timeshareCalendarId)
        .toList();
  }

  @override
  Future<GCalEvent> insertEvent({
    required String googleCalendarId,
    required GCalEvent event,
  }) async {
    _record('insertEvent');
    final events = _events[googleCalendarId];
    if (events == null) throw _missing(googleCalendarId);
    final stored = _withId(event, 'gevent-${_nextEventId++}');
    events[stored.id!] = stored;
    return stored;
  }

  @override
  Future<GCalEvent> updateEvent({
    required String googleCalendarId,
    required String googleEventId,
    required GCalEvent event,
  }) async {
    _record('updateEvent');
    final events = _events[googleCalendarId];
    if (events == null || !events.containsKey(googleEventId)) {
      throw _missing(googleEventId);
    }
    final stored = _withId(event, googleEventId);
    events[googleEventId] = stored;
    return stored;
  }

  @override
  Future<void> deleteEvent({
    required String googleCalendarId,
    required String googleEventId,
  }) async {
    _record('deleteEvent');
    _events[googleCalendarId]?.remove(googleEventId);
  }

  GCalEvent _withId(GCalEvent event, String id) => GCalEvent(
        id: id,
        summary: event.summary,
        description: event.description,
        start: event.start,
        end: event.end,
        allDay: event.allDay,
        timeZone: event.timeZone,
        recurrence: event.recurrence,
        privateProperties: event.privateProperties,
      );

  MirrorException _missing(String what) => MirrorException(
        failure: MirrorFailure.calendarMissing,
        message: 'Not found: $what',
        statusCode: ApiConstants.statusNotFound,
      );
}
