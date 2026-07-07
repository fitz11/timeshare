// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/data/services/rest_api_auth_service.dart';
import 'package:timeshare/utils/error_formatter.dart';

void main() {
  group('formatError - AuthException', () {
    test('formats auth exception with message', () {
      final error = AuthException(statusCode: 401, message: 'Invalid credentials');
      expect(formatError(error), 'Invalid credentials');

      final error2 = AuthException(statusCode: 403, message: 'Account has been disabled');
      expect(formatError(error2), 'Account has been disabled');
    });
  });

  group('formatError - ApiException', () {
    test('formats 400 with and without message', () {
      expect(
        formatError(ApiException(statusCode: 400, message: 'Invalid email format')),
        'Invalid email format',
      );
      expect(
        formatError(ApiException(statusCode: 400, message: '')),
        'Invalid request. Please check your input.',
      );
    });

    test('formats auth-related status codes', () {
      expect(
        formatError(ApiException(statusCode: 401, message: 'Unauthorized')),
        'Your session has expired. Please sign in again.',
      );
      expect(
        formatError(ApiException(statusCode: 403, message: 'Forbidden')),
        'You do not have permission to perform this action.',
      );
    });

    test('formats 404 error', () {
      expect(
        formatError(ApiException(statusCode: 404, message: 'Not found')),
        'The requested item was not found.',
      );
    });

    test('formats 409 with and without message', () {
      expect(
        formatError(ApiException(statusCode: 409, message: 'Email already exists')),
        'Email already exists',
      );
      expect(
        formatError(ApiException(statusCode: 409, message: '')),
        'A conflict occurred. Please try again.',
      );
    });

    test('formats rate limit and server errors', () {
      expect(
        formatError(ApiException(statusCode: 429, message: 'Rate limited')),
        'Too many requests. Please try again later.',
      );
      for (final code in [500, 502, 503]) {
        expect(
          formatError(ApiException(statusCode: code, message: 'error')),
          'Server error. Please try again later.',
        );
      }
    });

    test('formats unknown status code with and without message', () {
      expect(
        formatError(ApiException(statusCode: 418, message: "I'm a teapot")),
        "I'm a teapot",
      );
      expect(
        formatError(ApiException(statusCode: 418, message: '')),
        'An error occurred. Please try again.',
      );
    });
  });

  group('formatError - Exception', () {
    test('extracts message from Exception types', () {
      expect(formatError(Exception('Custom error message')), 'Custom error message');
      expect(formatError(FormatException('Bad format')).contains('Bad format'), true);
    });
  });

  group('formatError - Unknown errors', () {
    test('returns generic message for non-exception types', () {
      const expected = 'An unexpected error occurred. Please try again.';
      expect(formatError('A plain string error'), expected);
      expect(formatError(404), expected);
      expect(formatError({'error': 'test'}), expected);
    });
  });
}
