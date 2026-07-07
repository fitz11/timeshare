// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timeshare/data/exceptions/email_not_verified_exception.dart';
import 'package:timeshare/data/services/auth_service.dart';
import 'package:timeshare/utils/error_parsing.dart';

/// REST API implementation of [AuthService] using OAuth2 Bearer token authentication.
///
/// Handles:
/// - Email/password login and signup
/// - OAuth2 access + refresh token storage
/// - Automatic token refresh on expiry
/// - Auth state broadcasting
/// - Secure credential persistence
class RestApiAuthService implements AuthService {
  final String baseUrl;
  final http.Client _httpClient;
  final SecureStorage _storage;

  String? _accessToken;
  String? _refreshToken;
  String? _userId;
  String? _pendingVerificationEmail;
  Future<bool>? _refreshInFlight;
  final _authStateController = StreamController<AuthState>.broadcast();

  RestApiAuthService({
    required this.baseUrl,
    required SecureStorage storage,
    http.Client? httpClient,
  })  : _storage = storage,
        _httpClient = httpClient ?? http.Client();

  @override
  String? get accessToken => _accessToken;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<AuthState> get authStateStream => _authStateController.stream;

  @override
  String? get pendingVerificationEmail => _pendingVerificationEmail;

  @override
  Future<String> login(String email, String password) async {
    try {
      _authStateController.add(AuthState.loading);
      final (statusCode, responseBody) =
          await _postJsonWithStatus('/api/v1/timeshare/auth/login/', {
        'email': email,
        'password': password,
      });

      if (statusCode == 200) {
        final data = jsonDecode(responseBody);
        if (data is! Map<String, dynamic>) {
          throw AuthException(
              statusCode: 500, message: 'Invalid response format');
        }
        _extractAndStoreTokens(data);

        return _userId!;
      }

      if (statusCode == 403) {
        final data = jsonDecode(responseBody);
        // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
        if (data['emailNotVerified'] == true) {
          _authStateController.add(AuthState.unauthenticated);
          // Auto-send verification email when login blocked due to unverified email
          await resendVerificationEmail(email);
          throw EmailNotVerifiedException(email: email);
        }
      }

      _authStateController.add(AuthState.error);
      throw AuthException(
        statusCode: statusCode,
        message: _extractErrorMessage(responseBody, statusCode),
      );
    } on EmailNotVerifiedException {
      rethrow;
    } on AuthException {
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('Login error (${e.runtimeType}): $e');
      debugPrint('Login stack trace: $stackTrace');
      _authStateController.add(AuthState.error);
      throw AuthException(
        statusCode: 0,
        message: 'Unable to connect to server. Please check your internet connection.',
      );
    }
  }

  @override
  Future<String> signup(
      String email, String password, String displayName) async {
    try {
      _authStateController.add(AuthState.loading);
      final (statusCode, responseBody) =
          await _postJsonWithStatus('/api/v1/timeshare/auth/register/', {
        'email': email,
        'password': password,
        'displayName': displayName,
      });

      if (statusCode == 201) {
        // Registration successful, email verification required
        _pendingVerificationEmail = email;

        // Emit state immediately so UI updates
        _authStateController.add(AuthState.pendingVerification);

        // Persist pending email in background (storage writes can hang on web)
        unawaited(_storage.write(key: _pendingEmailStorageKey, value: email));

        return ''; // No user ID yet - must verify email first
      }

      // Check if signup failed because account exists but is unverified
      if (statusCode == 409) {
        try {
          final data = jsonDecode(responseBody);
          // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
          if (data['emailNotVerified'] == true) {
            _authStateController.add(AuthState.unauthenticated);
            // Auto-send verification email for existing unverified account
            await resendVerificationEmail(email);
            throw EmailNotVerifiedException(email: email);
          }
        } catch (e) {
          if (e is EmailNotVerifiedException) rethrow;
          // JSON parsing failed, fall through to generic error
        }
      }

      _authStateController.add(AuthState.error);
      throw AuthException(
        statusCode: statusCode,
        message: _extractErrorMessage(responseBody, statusCode),
      );
    } on EmailNotVerifiedException {
      rethrow;
    } on AuthException {
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('Signup error (${e.runtimeType}): $e');
      debugPrint('Signup stack trace: $stackTrace');
      _authStateController.add(AuthState.error);
      throw AuthException(
        statusCode: 0,
        message: 'Unable to connect to server. Please check your internet connection.',
      );
    }
  }

  @override
  Future<void> logout() async {
    // Revoke tokens on server (best effort)
    if (_accessToken != null) {
      try {
        await _postJson('/api/v1/timeshare/auth/logout/', {}, authenticated: true);
      } catch (e) {
        // Ignore errors - we're logging out anyway
        debugPrint('Logout API call failed: $e');
      }
    }

    // Clear local state
    _accessToken = null;
    _refreshToken = null;
    _userId = null;
    await _storage.delete(key: _accessTokenStorageKey);
    await _storage.delete(key: _refreshTokenStorageKey);
    await _storage.delete(key: _userIdStorageKey);
    // Clean up legacy storage key from previous API key auth
    await _storage.delete(key: _legacyApiKeyStorageKey);

    _authStateController.add(AuthState.unauthenticated);
  }

  @override
  Future<bool> loadStoredCredentials() async {
    try {
      _authStateController.add(AuthState.loading);
      // Check for pending verification first
      final pendingEmail = await _storage.read(key: _pendingEmailStorageKey);
      if (pendingEmail != null) {
        _pendingVerificationEmail = pendingEmail;
        _authStateController.add(AuthState.pendingVerification);
        return false;
      }

      // Clean up legacy API key storage if present
      final legacyKey = await _storage.read(key: _legacyApiKeyStorageKey);
      if (legacyKey != null) {
        await _storage.delete(key: _legacyApiKeyStorageKey);
      }

      final storedAccessToken = await _storage.read(key: _accessTokenStorageKey);
      final storedRefreshToken = await _storage.read(key: _refreshTokenStorageKey);
      final storedUserId = await _storage.read(key: _userIdStorageKey);

      if (storedAccessToken != null && storedUserId != null) {
        _accessToken = storedAccessToken;
        _refreshToken = storedRefreshToken;
        _userId = storedUserId;

        // Validate the access token is still valid
        final isValid = await _validateAccessToken();
        if (isValid) {
          _authStateController.add(AuthState.authenticated);
          return true;
        }

        // Access token expired/invalid - try refreshing
        if (_refreshToken != null) {
          final refreshed = await refreshAccessToken();
          if (refreshed) {
            _authStateController.add(AuthState.authenticated);
            return true;
          }
        }

        // Both tokens invalid - clear credentials
        await logout();
        return false;
      }

      _authStateController.add(AuthState.unauthenticated);
      return false;
    } catch (e) {
      debugPrint('Failed to load stored credentials: $e');
      _authStateController.add(AuthState.unauthenticated);
      return false;
    }
  }

  /// Validate the current access token by calling a lightweight endpoint.
  ///
  /// Uses a timeout to prevent the app from hanging indefinitely on web
  /// if the server is slow or unreachable.
  Future<bool> _validateAccessToken() async {
    if (_accessToken == null) return false;

    try {
      await _getJson('/api/v1/timeshare/auth/me/', authenticated: true)
          .timeout(const Duration(seconds: 10));
      return true;
    } catch (e) {
      // Timeout, network error, or invalid token - treat as invalid
      return false;
    }
  }

  @override
  Future<bool> refreshAccessToken() {
    // Single-flight: concurrent callers (e.g. a burst of API requests all
    // hitting 401 at once) share one refresh attempt instead of each firing
    // their own and racing to rotate the refresh token.
    return _refreshInFlight ??=
        _tryRefreshToken().whenComplete(() => _refreshInFlight = null);
  }

  /// Attempt to refresh the access token using the refresh token.
  ///
  /// Returns true if refresh succeeded and new tokens were stored.
  Future<bool> _tryRefreshToken() async {
    if (_refreshToken == null) return false;

    try {
      final (statusCode, responseBody) = await _postJsonWithStatus(
        '/api/v1/timeshare/auth/token/refresh/',
        {'refreshToken': _refreshToken},
      );

      if (statusCode == 200) {
        final data = jsonDecode(responseBody);
        if (data is! Map<String, dynamic>) return false;

        final newAccessToken = data['accessToken'] as String?;
        final newRefreshToken = data['refreshToken'] as String?;
        if (newAccessToken == null || newRefreshToken == null) return false;

        _accessToken = newAccessToken;
        _refreshToken = newRefreshToken;

        // Persist new tokens
        await _storage.write(key: _accessTokenStorageKey, value: _accessToken!);
        await _storage.write(key: _refreshTokenStorageKey, value: _refreshToken!);

        return true;
      }
    } catch (e) {
      debugPrint('Token refresh failed: $e');
    }
    return false;
  }

  /// POST JSON to the API.
  Future<String> _postJson(
    String path,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated && _accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }

    final response = await _httpClient.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode >= 400) {
      throw AuthException(
        statusCode: response.statusCode,
        message: _extractErrorMessage(response.body, response.statusCode),
      );
    }

    return response.body;
  }

  /// POST JSON to the API and return both status code and body.
  Future<(int, String)> _postJsonWithStatus(
    String path,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated && _accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }

    final response = await _httpClient.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );

    return (response.statusCode, response.body);
  }

  /// GET JSON from the API.
  Future<String> _getJson(String path, {bool authenticated = false}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (authenticated && _accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }

    final response = await _httpClient.get(uri, headers: headers);

    if (response.statusCode >= 400) {
      throw AuthException(
        statusCode: response.statusCode,
        message: _extractErrorMessage(response.body, response.statusCode),
      );
    }

    return response.body;
  }

  String _extractErrorMessage(String body, int statusCode) {
    // Try to extract message from JSON first
    final jsonMessage = extractErrorMessageFromJson(body);
    if (jsonMessage != null) return jsonMessage;

    // User-friendly messages for common status codes
    return switch (statusCode) {
      400 => 'Invalid request. Please check your input.',
      401 => 'Invalid email or password.',
      403 => 'Access denied.',
      404 => 'Account not found.',
      409 => 'An account with this email already exists.',
      429 => 'Too many attempts. Please try again later.',
      >= 500 => 'Server error. Please try again later.',
      _ => 'An error occurred. Please try again.',
    };
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    if (_accessToken == null) {
      throw AuthException(
        statusCode: 401,
        message: 'Not authenticated',
      );
    }

    await _postJson(
      '/api/v1/timeshare/auth/change-password/',
      {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
      authenticated: true,
    );
  }

  @override
  Future<void> changeEmail(String newEmail, String password) async {
    if (_accessToken == null) {
      throw AuthException(
        statusCode: 401,
        message: 'Not authenticated',
      );
    }

    await _postJson(
      '/api/v1/timeshare/auth/change-email/',
      {
        'newEmail': newEmail,
        'password': password,
      },
      authenticated: true,
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    // This endpoint should always return success to prevent email enumeration
    try {
      await _postJson(
        '/api/v1/timeshare/auth/password-reset/',
        {'email': email},
      );
    } catch (e) {
      // Silently ignore errors to prevent email enumeration
      // The user will see a generic success message regardless
      debugPrint('Password reset request failed (suppressed): $e');
    }
  }

  @override
  Future<String> verifyEmail(String token) async {
    try {
      _authStateController.add(AuthState.loading);
      final response = await _postJson(
        '/api/v1/timeshare/auth/verify-email/',
        {'token': token},
      );

      final data = jsonDecode(response);
      if (data is! Map<String, dynamic>) {
        throw AuthException(statusCode: 500, message: 'Invalid response format');
      }
      _extractAndStoreTokens(data);

      // Clear pending state
      _pendingVerificationEmail = null;

      // Persist pending email deletion in background
      unawaited(_storage.delete(key: _pendingEmailStorageKey));

      return _userId!;
    } catch (e) {
      _authStateController.add(AuthState.error);
      rethrow;
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    try {
      await _postJson(
        '/api/v1/timeshare/auth/resend-verification/',
        {'email': email},
      );
    } catch (e) {
      // Silently ignore errors to prevent email enumeration
      debugPrint('Resend verification request failed (suppressed): $e');
    }
  }

  @override
  void cancelPendingVerification() {
    _pendingVerificationEmail = null;
    _storage.delete(key: _pendingEmailStorageKey);
    _authStateController.add(AuthState.unauthenticated);
  }

  /// Extract tokens and user data from a login/verify-email response.
  ///
  /// Validates required fields, updates internal state, emits authenticated,
  /// and persists credentials to storage in the background.
  void _extractAndStoreTokens(Map<String, dynamic> data) {
    // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
    final accessToken = data['accessToken'] as String?;
    if (accessToken == null) {
      throw AuthException(statusCode: 500, message: 'Missing accessToken');
    }
    final refreshToken = data['refreshToken'] as String?;
    if (refreshToken == null) {
      throw AuthException(statusCode: 500, message: 'Missing refreshToken');
    }
    final user = data['user'] as Map<String, dynamic>?;
    if (user == null) {
      throw AuthException(statusCode: 500, message: 'Missing user data');
    }
    final uid = user['uid'] as String?;
    if (uid == null) {
      throw AuthException(statusCode: 500, message: 'Missing user uid');
    }
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _userId = uid;

    // Emit authenticated state immediately so UI updates
    _authStateController.add(AuthState.authenticated);

    // Persist credentials in background (storage writes can hang on web)
    // Using unawaited to prevent login from hanging if storage is slow
    unawaited(_storage.write(key: _accessTokenStorageKey, value: _accessToken!));
    unawaited(_storage.write(key: _refreshTokenStorageKey, value: _refreshToken!));
    unawaited(_storage.write(key: _userIdStorageKey, value: _userId!));
  }

  /// Dispose of resources.
  void dispose() {
    _authStateController.close();
  }

  // Storage keys
  static const _accessTokenStorageKey = 'timeshare_access_token';
  static const _refreshTokenStorageKey = 'timeshare_refresh_token';
  static const _userIdStorageKey = 'timeshare_user_id';
  static const _pendingEmailStorageKey = 'timeshare_pending_verification_email';
  // Legacy key for migration cleanup
  static const _legacyApiKeyStorageKey = 'timeshare_api_key';
}

/// Exception thrown during authentication.
class AuthException implements Exception {
  final int statusCode;
  final String message;

  AuthException({required this.statusCode, required this.message});

  @override
  String toString() => 'AuthException($statusCode): $message';
}

/// Abstract interface for secure storage.
///
/// This abstraction allows for:
/// - Easy testing with in-memory implementations
/// - Platform-specific secure storage implementations
abstract class SecureStorage {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
  Future<void> deleteAll();
}

/// In-memory implementation for testing.
class InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _storage = {};

  @override
  Future<String?> read({required String key}) async => _storage[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _storage[key] = value;
  }

  @override
  Future<void> delete({required String key}) async {
    _storage.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _storage.clear();
  }
}
