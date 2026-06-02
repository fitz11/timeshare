// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/exceptions/conflict_exception.dart';
import 'package:timeshare/data/models/calendar/calendar.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/data/repo/calendar_repo.dart';
import 'package:timeshare/data/repo/mixins/polling_mixin.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/utils/json_utils.dart';

/// REST API implementation of [CalendarRepository].
///
/// Designed to work with a Django REST Framework backend.
/// Uses polling for stream-based watch methods since REST doesn't support
/// real-time updates natively.
class RestApiRepository with PollingMixin implements CalendarRepository {
  final ApiClient _client;
  final Duration _pollIntervalOverride;

  RestApiRepository({
    required ApiClient client,
    Duration pollInterval = AppDurations.pollingInterval,
  })  : _client = client,
        _pollIntervalOverride = pollInterval;

  @override
  Duration get pollInterval => _pollIntervalOverride;

  // ============ Calendar Operations ============

  @override
  Stream<List<Calendar>> watchAllAvailableCalendars({String? uid}) {
    return createListPollingStream(
      fetchData: () => getAllAvailableCalendars(uid: uid),
      errorLogMessage: 'Calendar polling error (continuing)',
    );
  }

  @override
  Future<List<Calendar>> getAllAvailableCalendars({String? uid}) async {
    final response = await _client.get('/api/v1/timeshare/calendars/');
    return parseJsonList(response.body, Calendar.fromJson);
  }

  @override
  Future<void> createCalendar(Calendar calendar) async {
    // API only expects 'name' field for calendar creation
    await _client.post(
      '/api/v1/timeshare/calendars/',
      body: jsonEncode({'name': calendar.name}),
    );
  }

  @override
  Future<Calendar?> getCalendarById(String calendarId) async {
    try {
      final response = await _client.get('/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/');
      return Calendar.fromJson(jsonDecode(response.body));
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<void> shareCalendar(
    String calendarId,
    String targetUid,
    bool share,
  ) async {
    // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
    await _client.post(
      '/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/share/',
      body: jsonEncode({'targetUid': targetUid, 'share': share}),
    );
  }

  @override
  Future<void> deleteCalendar(String calendarId) async {
    await _client.delete('/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/');
  }

  @override
  Future<Calendar> updateCalendar(Calendar calendar) async {
    try {
      final response = await _client.put(
        '/api/v1/timeshare/calendars/${Uri.encodeComponent(calendar.id)}/',
        body: jsonEncode(calendar.toJson()),
      );
      return Calendar.fromJson(jsonDecode(response.body));
    } on ApiException catch (e) {
      if (e.statusCode == 409 && e.body != null) {
        final serverData = jsonDecode(e.body!);
        final serverCalendar = Calendar.fromJson(serverData['data'] ?? serverData);
        throw ConflictException(
          message: 'Calendar was modified by another user',
          localVersion: calendar.version,
          serverVersion: serverCalendar.version,
          serverData: serverCalendar,
        );
      }
      rethrow;
    }
  }

  // ============ Event Operations ============

  @override
  Stream<List<Event>> watchEventsForCalendar(String calendarId) {
    return createListPollingStream(
      fetchData: () => getEventsForCalendar(calendarId),
      errorLogMessage: 'Event polling error for calendar $calendarId (continuing)',
    );
  }

  @override
  Stream<List<Event>> watchEventsForCalendars(List<String> calendarIds) async* {
    if (calendarIds.isEmpty) {
      yield [];
      return;
    }

    yield* createListPollingStream(
      fetchData: () => _fetchEventsForMultipleCalendars(calendarIds),
      errorLogMessage: 'Events polling error for calendars (continuing)',
    );
  }

  Future<List<Event>> _fetchEventsForMultipleCalendars(List<String> calendarIds) async {
    // Fetch all calendars' events concurrently rather than serially so total
    // latency is one round-trip, not the sum across every selected calendar.
    final results = await Future.wait(calendarIds.map(getEventsForCalendar));
    return results.expand((events) => events).toList();
  }

  @override
  Future<List<Event>> getEventsForCalendar(String calendarId) async {
    final response = await _client.get('/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/events/');
    final List<dynamic> data = jsonDecode(response.body);
    return data.map((json) {
      // Inject calendarId since it's not stored in event data
      json['calendarId'] = calendarId;
      return Event.fromJson(json);
    }).toList();
  }

  @override
  Future<Event> addEvent(String calendarId, Event event) async {
    final response = await _client.post(
      '/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/events/',
      body: jsonEncode(event.toJson()),
    );
    final json = jsonDecode(response.body);
    json['calendarId'] = calendarId;
    return Event.fromJson(json);
  }

  @override
  Future<Event> updateEvent(String calendarId, Event event) async {
    try {
      final response = await _client.put(
        '/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/events/${Uri.encodeComponent(event.id)}/',
        body: jsonEncode(event.toJson()),
      );
      final json = jsonDecode(response.body);
      json['calendarId'] = calendarId;
      return Event.fromJson(json);
    } on ApiException catch (e) {
      if (e.statusCode == 409 && e.body != null) {
        final serverData = jsonDecode(e.body!);
        final eventJson = serverData['data'] ?? serverData;
        eventJson['calendarId'] = calendarId;
        final serverEvent = Event.fromJson(eventJson);
        throw ConflictException(
          message: 'Event was modified by another user',
          localVersion: event.version,
          serverVersion: serverEvent.version,
          serverData: serverEvent,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteEvent(String calendarId, String eventId) async {
    await _client.delete('/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/events/${Uri.encodeComponent(eventId)}/');
  }

  @override
  Future<void> deleteAllEventsForCalendar(String calendarId) async {
    await _client.delete('/api/v1/timeshare/calendars/${Uri.encodeComponent(calendarId)}/events/clear/');
  }
}
