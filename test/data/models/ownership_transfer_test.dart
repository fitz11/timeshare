// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/models/ownership_transfer/ownership_transfer_request.dart';

void main() {
  group('OwnershipTransferRequest', () {
    test('constructs with required fields and defaults', () {
      final now = DateTime.now();

      final request = OwnershipTransferRequest(
        id: 'transfer-1',
        calendarId: 'cal-1',
        calendarName: 'My Calendar',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: now,
      );

      expect(request.id, equals('transfer-1'));
      expect(request.calendarId, equals('cal-1'));
      expect(request.calendarName, equals('My Calendar'));
      expect(request.fromUid, equals('user-1'));
      expect(request.toUid, equals('user-2'));
      expect(request.status, equals(TransferStatus.pending));
    });

    test('includes denormalized display fields', () {
      final request = OwnershipTransferRequest(
        id: 'transfer-1',
        calendarId: 'cal-1',
        calendarName: 'My Calendar',
        fromUid: 'user-1',
        toUid: 'user-2',
        createdAt: DateTime.now(),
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

  group('OwnershipTransferRequest isPending', () {
    test('returns true only for pending status', () {
      OwnershipTransferRequest makeRequest(TransferStatus status) =>
          OwnershipTransferRequest(
            id: 'transfer-1',
            calendarId: 'cal-1',
            calendarName: 'My Calendar',
            fromUid: 'user-1',
            toUid: 'user-2',
            status: status,
            createdAt: DateTime.now(),
          );

      expect(makeRequest(TransferStatus.pending).isPending, isTrue);
      expect(makeRequest(TransferStatus.accepted).isPending, isFalse);
      expect(makeRequest(TransferStatus.declined).isPending, isFalse);
      expect(makeRequest(TransferStatus.cancelled).isPending, isFalse);
    });
  });

  group('OwnershipTransferRequest JSON serialization', () {
    test('roundtrip serialization', () {
      final now = DateTime.now().toUtc();

      final request = OwnershipTransferRequest(
        id: 'transfer-1',
        calendarId: 'cal-1',
        calendarName: 'My Calendar',
        fromUid: 'user-1',
        toUid: 'user-2',
        status: TransferStatus.pending,
        createdAt: now,
        fromDisplayName: 'Alice',
      );

      final json = request.toJson();
      expect(json['id'], equals('transfer-1'));
      expect(json['calendar'], equals('cal-1'));
      expect(json['calendarName'], equals('My Calendar'));
      expect(json['fromUser'], equals('user-1'));
      expect(json['status'], equals('pending'));
      expect(json['fromDisplayName'], equals('Alice'));

      final restored = OwnershipTransferRequest.fromJson(json);
      expect(restored.id, equals('transfer-1'));
      expect(restored.calendarId, equals('cal-1'));
      expect(restored.fromUid, equals('user-1'));
      expect(restored.status, equals(TransferStatus.pending));
      expect(restored.fromDisplayName, equals('Alice'));
    });

    test('deserializes all status enum values', () {
      final now = DateTime.now().toUtc();

      Map<String, dynamic> makeJson(String id, String status) => {
            'id': id,
            'calendar': 'cal-1',
            'calendarName': 'Calendar',
            'fromUser': 'u1',
            'toUser': 'u2',
            'status': status,
            'createdAt': now.toIso8601String(),
          };

      expect(
        OwnershipTransferRequest.fromJson(makeJson('t1', 'pending')).status,
        equals(TransferStatus.pending),
      );
      expect(
        OwnershipTransferRequest.fromJson(makeJson('t2', 'accepted')).status,
        equals(TransferStatus.accepted),
      );
      expect(
        OwnershipTransferRequest.fromJson(makeJson('t3', 'declined')).status,
        equals(TransferStatus.declined),
      );
      expect(
        OwnershipTransferRequest.fromJson(makeJson('t4', 'cancelled')).status,
        equals(TransferStatus.cancelled),
      );
    });
  });
}
