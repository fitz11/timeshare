// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

/// Parses a JSON array response into a list of model objects.
///
/// Converts JSON string containing an array into typed model objects using
/// the provided [fromJson] factory function.
///
/// Example:
/// ```dart
/// final calendars = parseJsonList(response.body, Calendar.fromJson);
/// ```
List<T> parseJsonList<T>(
  String responseBody,
  T Function(Map<String, dynamic>) fromJson,
) {
  final List<dynamic> data = jsonDecode(responseBody);
  return data.map((json) => fromJson(json)).toList();
}
