// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/models/friend_request/friend_request.dart';

void main() {
  group('FriendRequest', () {
    test('constructs with required fields and defaults', () {
      final now = DateTime.now();
      final expires = now.add(const Duration(days: 30));

      final request = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: now,
        expiresAt: expires,
      );

      expect(request.id, equals('req-1'));
      expect(request.fromUid, equals('user-1'));
      expect(request.toUid, equals('user-2'));
      expect(request.status, equals(FriendRequestStatus.pending));
    });

    test('includes denormalized display fields', () {
      final request = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 30)),
        fromDisplayName: 'Alice',
        fromEmail: 'alice@example.com',
        toDisplayName: 'Bob',
        toEmail: 'bob@example.com',
      );

      expect(request.fromDisplayName, equals('Alice'));
      expect(request.fromEmail, equals('alice@example.com'));
      expect(request.toDisplayName, equals('Bob'));
      expect(request.toEmail, equals('bob@example.com'));
    });
  });

  group('FriendRequest expiration', () {
    test('isExpired returns correct values', () {
      final valid = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );

      expect(valid.isExpired, isFalse);
      expect(valid.timeUntilExpiry.isNegative, isFalse);

      final expired = FriendRequest(
        id: 'req-2',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: DateTime.now().subtract(const Duration(days: 31)),
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(expired.isExpired, isTrue);
    });

    test('daysUntilExpiry calculates correctly', () {
      final request = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 15)),
      );

      expect(request.daysUntilExpiry, inInclusiveRange(14, 15));
    });
  });

  group('FriendRequest isPendingAndValid', () {
    test('returns true only for pending non-expired request', () {
      final valid = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        status: FriendRequestStatus.pending,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );
      expect(valid.isPendingAndValid, isTrue);

      final accepted = valid.copyWith(status: FriendRequestStatus.accepted);
      expect(accepted.isPendingAndValid, isFalse);

      final declined = valid.copyWith(status: FriendRequestStatus.declined);
      expect(declined.isPendingAndValid, isFalse);
    });

    test('returns false for expired pending request', () {
      final request = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        status: FriendRequestStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(days: 31)),
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(request.isPendingAndValid, isFalse);
    });
  });

  group('FriendRequest JSON serialization', () {
    test('roundtrip serialization', () {
      final now = DateTime.now().toUtc();
      final expires = now.add(const Duration(days: 30));

      final request = FriendRequest(
        id: 'req-1',
        fromUid: 'user-1',
        toUid: 'user-2',
        status: FriendRequestStatus.pending,
        createdAt: now,
        expiresAt: expires,
        fromDisplayName: 'Alice',
      );

      final json = request.toJson();
      expect(json['id'], equals('req-1'));
      expect(json['fromUser'], equals('user-1'));
      expect(json['toUser'], equals('user-2'));
      expect(json['status'], equals('pending'));
      expect(json['fromDisplayName'], equals('Alice'));

      final restored = FriendRequest.fromJson(json);
      expect(restored.id, equals('req-1'));
      expect(restored.fromUid, equals('user-1'));
      expect(restored.status, equals(FriendRequestStatus.pending));
      expect(restored.fromDisplayName, equals('Alice'));
    });

    test('deserializes all status enum values', () {
      final now = DateTime.now().toUtc();
      final expires = now.add(const Duration(days: 30));

      Map<String, dynamic> makeJson(String id, String status) => {
            'id': id,
            'fromUser': 'user-1',
            'toUser': 'user-2',
            'status': status,
            'createdAt': now.toIso8601String(),
            'expiresAt': expires.toIso8601String(),
          };

      expect(
        FriendRequest.fromJson(makeJson('r1', 'pending')).status,
        equals(FriendRequestStatus.pending),
      );
      expect(
        FriendRequest.fromJson(makeJson('r2', 'accepted')).status,
        equals(FriendRequestStatus.accepted),
      );
      expect(
        FriendRequest.fromJson(makeJson('r3', 'declined')).status,
        equals(FriendRequestStatus.declined),
      );
    });
  });
}
