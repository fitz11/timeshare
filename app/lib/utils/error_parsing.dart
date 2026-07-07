// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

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
