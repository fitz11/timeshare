// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ts_data/ts_data.dart';

const _baseUrl = 'http://test.local';

/// Builds an [HttpApiClient] wired to a [MockClient] whose handler is [onCall].
/// [token] is read fresh on every request (so a refresh can rotate it), and
/// [onRefresh] records how many times the transparent refresh fired.
({HttpApiClient client, List<http.Request> requests}) _build({
  required String? Function() token,
  Future<bool> Function()? onRefresh,
  required http.Response Function(http.Request req) onCall,
}) {
  final requests = <http.Request>[];
  final mock = MockClient((request) async {
    requests.add(request);
    return onCall(request);
  });
  final client = HttpApiClient(
    baseUrl: _baseUrl,
    getAccessToken: token,
    onRefresh: onRefresh,
    httpClient: mock,
  );
  return (client: client, requests: requests);
}

void main() {
  group('header injection', () {
    test('adds Authorization: Bearer when a token is present', () async {
      final h = _build(
        token: () => 'tok-1',
        onCall: (req) => http.Response('{}', 200),
      );
      await h.client.get('/things');
      expect(h.requests.single.headers['Authorization'], 'Bearer tok-1');
      expect(h.requests.single.headers['Content-Type'], contains('application/json'));
    });

    test('omits Authorization when there is no token', () async {
      final h = _build(
        token: () => null,
        onCall: (req) => http.Response('{}', 200),
      );
      await h.client.get('/things');
      expect(h.requests.single.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('401 refresh-and-retry', () {
    test('refreshes once and replays the request with the new token', () async {
      var token = 'stale';
      var refreshCount = 0;
      final h = _build(
        token: () => token,
        onRefresh: () async {
          refreshCount++;
          token = 'fresh';
          return true;
        },
        onCall: (req) {
          // Old token is rejected; replay with the rotated token succeeds.
          if (req.headers['Authorization'] == 'Bearer fresh') {
            return http.Response('{"ok":true}', 200);
          }
          return http.Response('{"detail":"expired"}', 401);
        },
      );

      final res = await h.client.get('/things');

      expect(res.statusCode, 200);
      expect(refreshCount, 1);
      expect(h.requests.length, 2); // original + one replay
      expect(h.requests.last.headers['Authorization'], 'Bearer fresh');
    });

    test('surfaces the 401 when the refresh fails, without retrying', () async {
      var refreshCount = 0;
      final h = _build(
        token: () => 'stale',
        onRefresh: () async {
          refreshCount++;
          return false;
        },
        onCall: (req) => http.Response('{"detail":"expired"}', 401),
      );

      await expectLater(
        h.client.get('/things'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(refreshCount, 1);
      expect(h.requests.length, 1); // no replay
    });

    test('retries at most once even if the replay also 401s', () async {
      var refreshCount = 0;
      final h = _build(
        token: () => 'tok',
        onRefresh: () async {
          refreshCount++;
          return true;
        },
        onCall: (req) => http.Response('{"detail":"expired"}', 401),
      );

      await expectLater(
        h.client.get('/things'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(refreshCount, 1);
      expect(h.requests.length, 2); // original + single replay, then gives up
    });

    test('does not attempt a refresh when there is no token', () async {
      var refreshCount = 0;
      final h = _build(
        token: () => null,
        onRefresh: () async {
          refreshCount++;
          return true;
        },
        onCall: (req) => http.Response('{"detail":"unauth"}', 401),
      );

      await expectLater(h.client.get('/things'), throwsA(isA<ApiException>()));
      expect(refreshCount, 0);
    });

    test('does not refresh on a successful response', () async {
      var refreshCount = 0;
      final h = _build(
        token: () => 'tok',
        onRefresh: () async {
          refreshCount++;
          return true;
        },
        onCall: (req) => http.Response('{"ok":true}', 200),
      );

      await h.client.get('/things');
      expect(refreshCount, 0);
    });
  });
}
