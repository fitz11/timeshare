import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/models/user/app_user.dart';

void main() {
  group('AppUser', () {
    test('constructs with defaults and all fields', () {
      final minimal = AppUser(
        uid: 'user123',
        email: 'test@example.com',
        displayName: 'Test User',
        joinedAt: DateTime(2024, 1, 15),
      );

      expect(minimal.uid, 'user123');
      expect(minimal.email, 'test@example.com');
      expect(minimal.displayName, 'Test User');
      expect(minimal.isAdmin, false);
      expect(minimal.friends, isEmpty);
      expect(minimal.photoUrl, isNull);

      final full = AppUser(
        uid: 'admin123',
        email: 'admin@example.com',
        displayName: 'Admin User',
        photoUrl: 'https://example.com/photo.jpg',
        isAdmin: true,
        joinedAt: DateTime(2024, 1, 1),
        friends: ['friend1', 'friend2'],
      );

      expect(full.photoUrl, 'https://example.com/photo.jpg');
      expect(full.isAdmin, true);
      expect(full.friends, ['friend1', 'friend2']);
    });

    test('copyWith updates fields and preserves others', () {
      final original = AppUser(
        uid: 'user123',
        email: 'test@example.com',
        displayName: 'Original Name',
        joinedAt: DateTime(2024, 1, 15),
        friends: ['friend1'],
      );

      final updated = original.copyWith(
        displayName: 'New Name',
        friends: ['friend1', 'friend2'],
      );

      expect(updated.displayName, 'New Name');
      expect(updated.friends, ['friend1', 'friend2']);
      expect(updated.uid, original.uid);
      expect(updated.email, original.email);
    });

    test('equality compares all fields', () {
      final user1 = AppUser(
        uid: 'user123',
        email: 'test@example.com',
        displayName: 'Test User',
        joinedAt: DateTime(2024, 1, 15),
      );

      final user2 = AppUser(
        uid: 'user123',
        email: 'test@example.com',
        displayName: 'Test User',
        joinedAt: DateTime(2024, 1, 15),
      );

      final different = AppUser(
        uid: 'user456',
        email: 'test@example.com',
        displayName: 'Test User',
        joinedAt: DateTime(2024, 1, 15),
      );

      expect(user1, user2);
      expect(user1, isNot(different));
    });

    test('JSON serialization roundtrip', () {
      final user = AppUser(
        uid: 'user123',
        email: 'test@example.com',
        displayName: 'Test User',
        isAdmin: true,
        joinedAt: DateTime.utc(2024, 1, 15),
        friends: ['friend1'],
      );

      final json = user.toJson();
      expect(json['uid'], 'user123');
      expect(json['email'], 'test@example.com');
      expect(json['isAdmin'], true);
      expect(json['friends'], ['friend1']);

      final fromJson = AppUser.fromJson({
        'uid': 'user123',
        'email': 'test@example.com',
        'displayName': 'From JSON',
        'photoUrl': null,
        'isAdmin': false,
        'dateJoined': DateTime.utc(2024, 1, 15),
        'friends': <String>[],
      });

      expect(fromJson.uid, 'user123');
      expect(fromJson.displayName, 'From JSON');
    });
  });
}
