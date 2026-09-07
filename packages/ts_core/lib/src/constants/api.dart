// SPDX-License-Identifier: AGPL-3.0-or-later

/// HTTP status codes and API-related constants.
abstract class ApiConstants {
  /// HTTP 400 Bad Request.
  static const int statusBadRequest = 400;

  /// HTTP 401 Unauthorized.
  static const int statusUnauthorized = 401;

  /// HTTP 403 Forbidden.
  static const int statusForbidden = 403;

  /// HTTP 404 Not Found.
  static const int statusNotFound = 404;

  /// HTTP 409 Conflict.
  static const int statusConflict = 409;

  /// HTTP 410 Gone (Google Calendar returns this for deleted resources).
  static const int statusGone = 410;

  /// HTTP 429 Too Many Requests.
  static const int statusTooManyRequests = 429;

  /// HTTP 500 Internal Server Error.
  static const int statusServerError = 500;

  /// Time window in seconds for API call tracking.
  static const int apiWindowSeconds = 60;

  /// Maximum API calls allowed per window.
  static const int maxCallsPerWindow = 50;

  /// Maximum jitter in milliseconds added to polling intervals.
  static const int maxJitterMs = 5000;
}
