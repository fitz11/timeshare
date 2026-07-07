// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_domain/ts_domain.dart';

const _baseUrl = 'http://test.local';

/// Records every request and dispatches a response based on the last path
/// segment of the URL (e.g. 'login', 'refresh', 'me').
///
/// Each handler entry receives the [http.Request] and returns an
/// [http.Response]. A per-segment call counter is exposed via [callsFor].
class _FakeApi {
  _FakeApi(this._handlers);

  final Map<String, http.Response Function(http.Request req)> _handlers;
  final List<http.Request> requests = [];
  final Map<String, int> _calls = {};

  int callsFor(String segment) => _calls[segment] ?? 0;

  http.Client get client => MockClient((request) async {
        requests.add(request);
        // Path looks like /api/v1/timeshare/auth/<segment>/ — grab <segment>.
        final segments = request.url.pathSegments.where((s) => s.isNotEmpty).toList();
        final segment = segments.isEmpty ? '' : segments.last;
        _calls[segment] = (_calls[segment] ?? 0) + 1;
        final handler = _handlers[segment];
        if (handler == null) {
          return http.Response('{"detail":"unrouted: $segment"}', 404);
        }
        return handler(request);
      });
}

http.Response _json(int status, Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

RestApiAuthService _service(_FakeApi api, {InMemorySecureStorage? storage}) =>
    RestApiAuthService(
      baseUrl: _baseUrl,
      storage: storage ?? InMemorySecureStorage(),
      httpClient: api.client,
    );

Map<String, dynamic> _tokenBundle({
  String access = 'access-1',
  String refresh = 'refresh-1',
  String uid = 'user-123',
}) =>
    {
      'accessToken': access,
      'refreshToken': refresh,
      'user': {'uid': uid},
    };

void main() {
  group('login', () {
    test('stores tokens, exposes user id, and emits authenticated', () async {
      final api = _FakeApi({
        'login': (req) => _json(200, _tokenBundle()),
      });
      final storage = InMemorySecureStorage();
      final svc = _service(api, storage: storage);

      final states = <AuthState>[];
      final sub = svc.authStateStream.listen(states.add);

      final uid = await svc.login('a@b.com', 'pw');
      await pumpEventQueue(); // let the broadcast stream deliver queued states

      expect(uid, 'user-123');
      expect(svc.accessToken, 'access-1');
      expect(svc.currentUserId, 'user-123');
      expect(states, containsAllInOrder([AuthState.loading, AuthState.authenticated]));

      // Credentials are persisted for the next launch.
      expect(await storage.read(key: 'timeshare_access_token'), 'access-1');
      expect(await storage.read(key: 'timeshare_refresh_token'), 'refresh-1');
      expect(await storage.read(key: 'timeshare_user_id'), 'user-123');

      // Login is an unauthenticated request: no Authorization header, correct body.
      final loginReq = api.requests.single;
      expect(loginReq.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(loginReq.body),
          {'email': 'a@b.com', 'password': 'pw'});

      await sub.cancel();
    });

    test('403 emailNotVerified auto-resends and throws EmailNotVerifiedException',
        () async {
      final api = _FakeApi({
        'login': (req) => _json(403, {'emailNotVerified': true}),
        'resend-verification': (req) => _json(200, {'detail': 'ok'}),
      });
      final svc = _service(api);

      await expectLater(
        svc.login('a@b.com', 'pw'),
        throwsA(isA<EmailNotVerifiedException>()
            .having((e) => e.email, 'email', 'a@b.com')),
      );
      // It proactively resends the verification email.
      expect(api.callsFor('resend-verification'), 1);
    });

    test('401 invalid credentials throws AuthException and emits error', () async {
      final api = _FakeApi({
        'login': (req) => _json(401, {'detail': 'Invalid credentials'}),
      });
      final svc = _service(api);

      final states = <AuthState>[];
      final sub = svc.authStateStream.listen(states.add);

      await expectLater(
        svc.login('a@b.com', 'pw'),
        throwsA(isA<AuthException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      await pumpEventQueue(); // let the broadcast stream deliver queued states
      expect(states, contains(AuthState.error));

      await sub.cancel();
    });
  });

  group('signup', () {
    test('201 moves to pendingVerification and persists pending email', () async {
      final api = _FakeApi({
        'register': (req) => _json(201, {'message': 'ok', 'email': 'a@b.com'}),
      });
      final storage = InMemorySecureStorage();
      final svc = _service(api, storage: storage);

      final result = await svc.signup('a@b.com', 'pw', 'Alice');

      expect(result, ''); // No uid until email is verified.
      expect(svc.pendingVerificationEmail, 'a@b.com');
      expect(await storage.read(key: 'timeshare_pending_verification_email'),
          'a@b.com');
      expect(jsonDecode(api.requests.single.body),
          {'email': 'a@b.com', 'password': 'pw', 'displayName': 'Alice'});
    });
  });

  group('refreshAccessToken', () {
    test('rotates both tokens and persists them', () async {
      final api = _FakeApi({
        'login': (req) => _json(200, _tokenBundle()),
        'refresh': (req) => _json(
            200, {'accessToken': 'access-2', 'refreshToken': 'refresh-2'}),
      });
      final storage = InMemorySecureStorage();
      final svc = _service(api, storage: storage);
      await svc.login('a@b.com', 'pw');

      final ok = await svc.refreshAccessToken();

      expect(ok, isTrue);
      expect(svc.accessToken, 'access-2');
      expect(await storage.read(key: 'timeshare_access_token'), 'access-2');
      expect(await storage.read(key: 'timeshare_refresh_token'), 'refresh-2');
      // The refresh request carries the *old* refresh token.
      final refreshReq =
          api.requests.firstWhere((r) => r.url.path.endsWith('/refresh/'));
      expect(jsonDecode(refreshReq.body), {'refreshToken': 'refresh-1'});
    });

    test('is single-flight: concurrent callers share one network refresh',
        () async {
      final api = _FakeApi({
        'login': (req) => _json(200, _tokenBundle()),
        'refresh': (req) => _json(
            200, {'accessToken': 'access-2', 'refreshToken': 'refresh-2'}),
      });
      final svc = _service(api);
      await svc.login('a@b.com', 'pw');

      // Fire two refreshes without awaiting between them so the second one
      // observes the first still in flight.
      final results =
          await Future.wait([svc.refreshAccessToken(), svc.refreshAccessToken()]);

      expect(results, [true, true]);
      expect(api.callsFor('refresh'), 1);
    });

    test('returns false and leaves tokens untouched when refresh is rejected',
        () async {
      final api = _FakeApi({
        'login': (req) => _json(200, _tokenBundle()),
        'refresh': (req) => _json(401, {'detail': 'Invalid refresh token'}),
      });
      final svc = _service(api);
      await svc.login('a@b.com', 'pw');

      final ok = await svc.refreshAccessToken();

      expect(ok, isFalse);
      expect(svc.accessToken, 'access-1'); // unchanged
    });
  });

  group('loadStoredCredentials', () {
    InMemorySecureStorage seeded() => InMemorySecureStorage()
      ..write(key: 'timeshare_access_token', value: 'access-1')
      ..write(key: 'timeshare_refresh_token', value: 'refresh-1')
      ..write(key: 'timeshare_user_id', value: 'user-123');

    test('returns true and authenticates when the access token validates',
        () async {
      final api = _FakeApi({
        'me': (req) => _json(200, {'uid': 'user-123'}),
      });
      final svc = _service(api, storage: seeded());

      final ok = await svc.loadStoredCredentials();

      expect(ok, isTrue);
      expect(svc.currentUserId, 'user-123');
      // Validation hits /me/ with the stored bearer token.
      expect(api.requests.single.headers['Authorization'], 'Bearer access-1');
    });

    test('refreshes when the stored access token is expired', () async {
      final api = _FakeApi({
        'me': (req) => _json(401, {'detail': 'expired'}),
        'refresh': (req) => _json(
            200, {'accessToken': 'access-2', 'refreshToken': 'refresh-2'}),
      });
      final svc = _service(api, storage: seeded());

      final ok = await svc.loadStoredCredentials();

      expect(ok, isTrue);
      expect(svc.accessToken, 'access-2');
    });

    test('logs out and clears storage when both tokens are invalid', () async {
      final api = _FakeApi({
        'me': (req) => _json(401, {'detail': 'expired'}),
        'refresh': (req) => _json(401, {'detail': 'revoked'}),
        'logout': (req) => _json(200, {'success': true}),
      });
      final storage = seeded();
      final svc = _service(api, storage: storage);

      final ok = await svc.loadStoredCredentials();

      expect(ok, isFalse);
      expect(await storage.read(key: 'timeshare_access_token'), isNull);
      expect(await storage.read(key: 'timeshare_user_id'), isNull);
    });
  });

  group('logout', () {
    test('revokes on the server and clears local state', () async {
      final api = _FakeApi({
        'login': (req) => _json(200, _tokenBundle()),
        'logout': (req) => _json(200, {'success': true}),
      });
      final storage = InMemorySecureStorage();
      final svc = _service(api, storage: storage);
      await svc.login('a@b.com', 'pw');

      await svc.logout();

      expect(svc.accessToken, isNull);
      expect(svc.currentUserId, isNull);
      expect(await storage.read(key: 'timeshare_access_token'), isNull);
      // The revoke call carried the bearer token.
      final logoutReq =
          api.requests.firstWhere((r) => r.url.path.endsWith('/logout/'));
      expect(logoutReq.headers['Authorization'], 'Bearer access-1');
    });
  });
}
