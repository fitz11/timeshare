// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'google_auth_service.dart';
import 'google_calendar_api.dart';

/// REST implementation of [GoogleCalendarApi] over the Calendar v3 endpoints.
///
/// Mirrors the structure of [HttpApiClient]: one private `_request` choke point
/// that attaches the bearer token, times the call, and turns HTTP failures into
/// domain [MirrorException]s so no `http` type escapes this file.
class HttpGoogleCalendarApi implements GoogleCalendarApi {
  final GoogleAuthService _auth;
  final http.Client _httpClient;
  final AppLogger _logger;
  final String _baseUrl;

  HttpGoogleCalendarApi({
    required GoogleAuthService auth,
    http.Client? httpClient,
    AppLogger? logger,
    String baseUrl = GcalConstants.apiBaseUrl,
  })  : _auth = auth,
        _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? AppLogger(),
        _baseUrl = baseUrl;

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) {
    return _logger.logApiCall(
      'GCAL $method ${path.split('?').first}',
      () => _requestInner(method, path, body: body, query: query),
    );
  }

  Future<Map<String, dynamic>?> _requestInner(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final token = await _auth.accessToken();
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final encoded = body == null ? null : jsonEncode(body);

    late final http.Response response;
    try {
      response = switch (method) {
        'GET' => await _httpClient.get(uri, headers: headers),
        'POST' => await _httpClient.post(uri, headers: headers, body: encoded),
        'PUT' => await _httpClient.put(uri, headers: headers, body: encoded),
        'DELETE' => await _httpClient.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported HTTP method: $method'),
      };
    } on Exception catch (e) {
      throw MirrorException(
        failure: MirrorFailure.transport,
        message: 'Could not reach Google Calendar: $e',
      );
    }

    if (response.statusCode >= 400) throw _toMirrorException(response);
    if (response.body.isEmpty) return null;
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Maps Google's error shape onto [MirrorFailure] so callers can decide
  /// between "retry later", "ask the user to reconnect", and "the mirrored
  /// calendar is gone, re-provision it".
  MirrorException _toMirrorException(http.Response response) {
    final status = response.statusCode;
    final message = _extractGoogleError(response.body) ?? 'HTTP $status';

    final failure = switch (status) {
      ApiConstants.statusUnauthorized => MirrorFailure.notAuthorized,
      ApiConstants.statusTooManyRequests => MirrorFailure.rateLimited,
      ApiConstants.statusNotFound || ApiConstants.statusGone =>
        MirrorFailure.calendarMissing,
      // 403 is overloaded: it covers both quota exhaustion (retryable) and a
      // genuinely insufficient grant (needs re-consent).
      ApiConstants.statusForbidden =>
        _looksLikeQuota(response.body) ? MirrorFailure.rateLimited : MirrorFailure.notAuthorized,
      _ => MirrorFailure.transport,
    };

    return MirrorException(
      failure: failure,
      message: message,
      statusCode: status,
    );
  }

  bool _looksLikeQuota(String body) {
    final lower = body.toLowerCase();
    return lower.contains('ratelimitexceeded') ||
        lower.contains('quotaexceeded') ||
        lower.contains('userratelimitexceeded');
  }

  String? _extractGoogleError(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) return error['message'] as String?;
        if (error is String) return decoded['error_description'] as String? ?? error;
      }
    } catch (_) {
      // Non-JSON error body (an HTML 502 page, say); fall through to null so
      // the caller reports the status code instead of dumping markup.
    }
    return null;
  }

  // ---- Calendars ----

  @override
  Future<GCalCalendar> createCalendar({
    required String summary,
    String? description,
  }) async {
    final json = await _request('POST', '/calendars', body: {
      'summary': summary,
      'description': ?description,
    });
    return GCalCalendar.fromJson(json!);
  }

  @override
  Future<GCalCalendar?> getCalendar(String googleCalendarId) async {
    try {
      final json =
          await _request('GET', '/calendars/${Uri.encodeComponent(googleCalendarId)}');
      return json == null ? null : GCalCalendar.fromJson(json);
    } on MirrorException catch (e) {
      if (e.failure == MirrorFailure.calendarMissing) return null;
      rethrow;
    }
  }

  @override
  Future<void> deleteCalendar(String googleCalendarId) async {
    try {
      await _request('DELETE', '/calendars/${Uri.encodeComponent(googleCalendarId)}');
    } on MirrorException catch (e) {
      // Already gone is the desired end state, not a failure.
      if (e.failure != MirrorFailure.calendarMissing) rethrow;
    }
  }

  // ---- Events ----

  @override
  Future<List<GCalEvent>> listMirroredEvents({
    required String googleCalendarId,
    required String timeshareCalendarId,
  }) async {
    final events = <GCalEvent>[];
    String? pageToken;
    var pages = 0;

    do {
      final json = await _request(
        'GET',
        '/calendars/${Uri.encodeComponent(googleCalendarId)}/events',
        query: {
          'privateExtendedProperty':
              '${GcalConstants.propCalendarId}=$timeshareCalendarId',
          'maxResults': '${GcalConstants.listPageSize}',
          // Expanding recurrence would return one entry per occurrence; the
          // mirror stores recurring events as a single master event, so leave
          // singleEvents off and read the masters.
          'singleEvents': 'false',
          'showDeleted': 'false',
          'pageToken': ?pageToken,
        },
      );

      final items = json?['items'] as List<dynamic>? ?? const [];
      events.addAll(items.map((e) => GCalEvent.fromJson(e as Map<String, dynamic>)));
      pageToken = json?['nextPageToken'] as String?;
      pages++;
    } while (pageToken != null && pages < GcalConstants.maxListPages);

    return events;
  }

  @override
  Future<GCalEvent> insertEvent({
    required String googleCalendarId,
    required GCalEvent event,
  }) async {
    final json = await _request(
      'POST',
      '/calendars/${Uri.encodeComponent(googleCalendarId)}/events',
      body: event.toJson(),
    );
    return GCalEvent.fromJson(json!);
  }

  @override
  Future<GCalEvent> updateEvent({
    required String googleCalendarId,
    required String googleEventId,
    required GCalEvent event,
  }) async {
    final json = await _request(
      'PUT',
      '/calendars/${Uri.encodeComponent(googleCalendarId)}'
      '/events/${Uri.encodeComponent(googleEventId)}',
      body: event.toJson(),
    );
    return GCalEvent.fromJson(json!);
  }

  @override
  Future<void> deleteEvent({
    required String googleCalendarId,
    required String googleEventId,
  }) async {
    try {
      await _request(
        'DELETE',
        '/calendars/${Uri.encodeComponent(googleCalendarId)}'
        '/events/${Uri.encodeComponent(googleEventId)}',
      );
    } on MirrorException catch (e) {
      if (e.failure != MirrorFailure.calendarMissing) rethrow;
    }
  }
}
