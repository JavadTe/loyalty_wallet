import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_id.dart';

void main() {
  group('generateCardId', () {
    test('makes 32 lowercase hex characters', () {
      final id = generateCardId();

      expect(id, hasLength(32));
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(id), isTrue);
    });

    test('makes a different ID each time', () {
      final ids = {for (var i = 0; i < 200; i++) generateCardId()};

      expect(ids, hasLength(200));
    });

    test('is predictable when given a seeded random source', () {
      expect(generateCardId(Random(7)), generateCardId(Random(7)));
      expect(generateCardId(Random(7)), isNot(generateCardId(Random(8))));
    });
  });
}
