// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:http/http.dart' as http;
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/services/logging/app_logger.dart';
import 'package:timeshare/utils/error_parsing.dart';

/// Exception thrown when an API request fails.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? body;

  ApiException({
    required this.statusCode,
    required this.message,
    this.body,
  });

  /// Returns true if this is an authentication error (invalid/expired token).
  bool get isAuthError => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Response from an API request.
class ApiResponse {
  final int statusCode;
  final String body;
  final Map<String, String> headers;

  ApiResponse({
    required this.statusCode,
    required this.body,
    required this.headers,
  });
}

/// Abstract HTTP client for REST API communication.
///
/// This abstraction allows for:
/// - Easy testing with mock implementations
/// - Centralized authentication header injection
/// - Consistent error handling
/// - Base URL configuration
abstract class ApiClient {
  Future<ApiResponse> get(String path);
  Future<ApiResponse> post(String path, {String? body});
  Future<ApiResponse> put(String path, {String? body});
  Future<ApiResponse> patch(String path, {String? body});
  Future<ApiResponse> delete(String path);
}

/// Callback type for retrieving the current access token.
typedef AccessTokenProvider = String? Function();

/// Callback type for refreshing an expired access token.
/// Returns true if a new access token was obtained.
typedef TokenRefresher = Future<bool> Function();

/// HTTP implementation of [ApiClient] using package:http.
///
/// Handles:
/// - OAuth2 Bearer token authentication via Authorization header
/// - JSON content-type headers
/// - Base URL prefixing
/// - Error response parsing
///
/// Uses package:http which works on all platforms (web, mobile, desktop).
class HttpApiClient implements ApiClient {
  final String baseUrl;
  final http.Client _httpClient;
  final AccessTokenProvider _getAccessToken;
  final TokenRefresher? _onRefresh;
  final AppLogger _logger;

  HttpApiClient({
    required this.baseUrl,
    required AccessTokenProvider getAccessToken,
    TokenRefresher? onRefresh,
    http.Client? httpClient,
    AppLogger? logger,
  })  : _getAccessToken = getAccessToken,
        _onRefresh = onRefresh,
        _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? AppLogger();

  Map<String, String> get _defaultHeaders => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Map<String, String> _buildHeaders() {
    final headers = Map<String, String>.from(_defaultHeaders);
    final accessToken = _getAccessToken();
    if (accessToken != null) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    return headers;
  }

  /// Times and rate-tracks every request at this single choke point that all
  /// repositories funnel through. This replaces the former per-repository
  /// `Logged*` decorator classes; the label is the endpoint itself.
  Future<ApiResponse> _request(
    String method,
    String path, {
    String? body,
  }) {
    // Drop the query string from the tracking label so search-as-you-type
    // (?email=…) collapses to one entry instead of one per keystroke.
    final label = '$method ${path.split('?').first}';
    return _logger.logApiCall(
      label,
      () => _requestInner(method, path, body: body),
    );
  }

  Future<ApiResponse> _requestInner(
    String method,
    String path, {
    String? body,
    bool isRetry = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    var response = await _send(method, uri, body);

    // If the access token expired mid-session, transparently refresh it once
    // and replay the request. Without this, an expired token leaves the app
    // stuck on 401s (reads silently stall, writes fail) until a restart.
    if (response.statusCode == ApiConstants.statusUnauthorized &&
        !isRetry &&
        _onRefresh != null &&
        _getAccessToken() != null) {
      final refreshed = await _onRefresh();
      if (refreshed) {
        return _requestInner(method, path, body: body, isRetry: true);
      }
    }

    final responseBody = response.body;
    final responseHeaders = response.headers;

    // Check for errors
    if (response.statusCode >= 400) {
      throw ApiException(
        statusCode: response.statusCode,
        message: _extractErrorMessage(responseBody, response.statusCode),
        body: responseBody,
      );
    }

    return ApiResponse(
      statusCode: response.statusCode,
      body: responseBody,
      headers: responseHeaders,
    );
  }

  Future<http.Response> _send(String method, Uri uri, String? body) async {
    final headers = _buildHeaders();
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: body);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: body);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: body);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers);
      default:
        throw ArgumentError('Unsupported HTTP method: $method');
    }
  }

  String _extractErrorMessage(String body, int statusCode) {
    return extractErrorMessageFromJson(body) ??
        formatRawErrorMessage(statusCode, body);
  }

  @override
  Future<ApiResponse> get(String path) => _request('GET', path);

  @override
  Future<ApiResponse> post(String path, {String? body}) =>
      _request('POST', path, body: body);

  @override
  Future<ApiResponse> put(String path, {String? body}) =>
      _request('PUT', path, body: body);

  @override
  Future<ApiResponse> patch(String path, {String? body}) =>
      _request('PATCH', path, body: body);

  @override
  Future<ApiResponse> delete(String path) => _request('DELETE', path);
}
