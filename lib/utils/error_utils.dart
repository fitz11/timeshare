// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/data/services/rest_api_auth_service.dart';

/// Converts exceptions to user-friendly error messages.
/// Hides internal implementation details from users.
String formatError(Object error) {
  if (error is AuthException) {
    return error.message;
  }
  if (error is ApiException) {
    return _formatApiError(error);
  }
  if (error is Exception) {
    // Extract message from Exception('message')
    final message = error.toString();
    if (message.startsWith('Exception: ')) {
      return message.substring(11);
    }
    // Log the actual error for debugging
    debugPrint('Unhandled exception: $error');
    return message;
  }
  // Log unknown errors for debugging
  debugPrint('Unknown error type: $error');
  return 'An unexpected error occurred. Please try again.';
}

String _formatApiError(ApiException error) {
  switch (error.statusCode) {
    case ApiConstants.statusBadRequest:
      return error.message.isNotEmpty
          ? error.message
          : 'Invalid request. Please check your input.';
    case ApiConstants.statusUnauthorized:
      return 'Your session has expired. Please sign in again.';
    case ApiConstants.statusForbidden:
      return 'You do not have permission to perform this action.';
    case ApiConstants.statusNotFound:
      return 'The requested item was not found.';
    case ApiConstants.statusConflict:
      return error.message.isNotEmpty
          ? error.message
          : 'A conflict occurred. Please try again.';
    case ApiConstants.statusTooManyRequests:
      return 'Too many requests. Please try again later.';
    case >= ApiConstants.statusServerError:
      return 'Server error. Please try again later.';
    default:
      debugPrint('Unhandled API error code: ${error.statusCode}');
      return error.message.isNotEmpty
          ? error.message
          : 'An error occurred. Please try again.';
  }
}

/// Extracts error message from a JSON response body.
///
/// Handles common DRF (Django REST Framework) error formats:
/// - detail: standard DRF error key
/// - message: common alternative
/// - error: another common key
/// - nonFieldErrors: validation errors (camelCase from djangorestframework-camel-case)
///
/// Returns null if no known error key is found.
String? extractErrorMessageFromJson(String body) {
  try {
    final json = jsonDecode(body);
    if (json is Map) {
      if (json.containsKey('detail')) return json['detail'];
      if (json.containsKey('message')) return json['message'];
      if (json.containsKey('error')) return json['error'];
      if (json.containsKey('nonFieldErrors')) {
        return (json['nonFieldErrors'] as List).join(', ');
      }
    }
  } catch (_) {
    // Not JSON, return null
  }
  return null;
}

/// Creates a fallback error message for a given status code and response body.
///
/// Used when no structured error message is available in the response.
String formatRawErrorMessage(int statusCode, String body) {
  final truncated = body.isEmpty
      ? 'No response body'
      : body.substring(0, body.length.clamp(0, 100));
  return 'HTTP $statusCode: $truncated';
}
