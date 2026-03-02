import 'package:flutter_test/flutter_test.dart';
import 'package:timeshare/data/converters/set_converter.dart';

void main() {
  const converter = SetConverter();

  group('SetConverter', () {
    test('roundtrip preserves set', () {
      final original = {'user1', 'user2', 'user3'};
      final json = converter.toJson(original);
      final restored = converter.fromJson(json);
      expect(restored, original);

      // Empty set roundtrip
      final emptyJson = converter.toJson(<String>{});
      expect(converter.fromJson(emptyJson), <String>{});
    });

    test('removes duplicates from input list', () {
      final list = ['a', 'b', 'a', 'c', 'b'];
      final set = converter.fromJson(list);
      expect(set, {'a', 'b', 'c'});
      expect(set.length, 3);
    });

    test('handles null and dynamic list input', () {
      expect(converter.fromJson(null), <String>{});

      final dynamicList = <dynamic>['item1', 'item2'];
      expect(converter.fromJson(dynamicList), {'item1', 'item2'});
    });
  });
}
