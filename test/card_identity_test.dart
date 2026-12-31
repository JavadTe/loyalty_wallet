import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

void main() {
  group('card ID', () {
    test('a new card gets its own random ID', () {
      final a = LoyaltyCard(storeName: 'Flybuys', memberNumber: '1');
      final b = LoyaltyCard(storeName: 'Flybuys', memberNumber: '1');

      expect(a.id, hasLength(32));
      expect(a.id, isNot(b.id));
    });

    test('keeps an ID that is given', () {
      final card = LoyaltyCard(
        id: 'my-card-id',
        storeName: 'Flybuys',
        memberNumber: '1',
      );

      expect(card.id, 'my-card-id');
    });

    test('a blank ID is replaced with a new one', () {
      final card = LoyaltyCard(
        id: '   ',
        storeName: 'Flybuys',
        memberNumber: '1',
      );

      expect(card.id, hasLength(32));
    });

    test('is saved with a format version and read back unchanged', () {
      final original = LoyaltyCard(
        id: 'stable-id',
        storeName: 'Flybuys',
        memberNumber: '123456',
      );

      final json = original.toJson();

      expect(json['id'], 'stable-id');
      expect(json['formatVersion'], LoyaltyCard.formatVersion);
      expect(LoyaltyCard.formatVersion, 2);
      expect(LoyaltyCard.fromJson(json).id, 'stable-id');
    });

    test('a card from older data without an ID gets one', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'Myer',
        'memberNumber': '333333',
      });

      expect(card.id, hasLength(32));
    });

    test('older data without a format version still loads', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'Myer',
        'memberNumber': '333333',
        'barcodeNumber': '333333',
        'cardColor': 0xFF111111,
      });

      expect(card.storeName, 'Myer');
    });

    test('format version 1 still loads', () {
      final card = LoyaltyCard.fromJson({
        'formatVersion': 1,
        'storeName': 'Myer',
        'memberNumber': '333333',
      });

      expect(card.memberNumber, '333333');
    });

    test('data from a newer version of the app is refused', () {
      expect(
        () => LoyaltyCard.fromJson({
          'formatVersion': LoyaltyCard.formatVersion + 1,
          'storeName': 'Myer',
          'memberNumber': '333333',
        }),
        throwsFormatException,
      );
    });

    test('a format version that is not a number is refused', () {
      expect(
        () => LoyaltyCard.fromJson({
          'formatVersion': '2',
          'storeName': 'Myer',
          'memberNumber': '333333',
        }),
        throwsFormatException,
      );
    });

    test('an ID that is not text is refused', () {
      expect(
        () => LoyaltyCard.fromJson({
          'id': 12,
          'storeName': 'Myer',
          'memberNumber': '333333',
        }),
        throwsFormatException,
      );
    });

    test('copyWith keeps the ID and changes only the notes', () {
      final original = LoyaltyCard(
        id: 'stable-id',
        storeName: 'Flybuys',
        memberNumber: '123456',
        memberId: 'M-1',
        notes: 'old',
        customColor: 0xFF1565C0,
      );

      final copy = original.copyWith(notes: 'new');

      expect(copy.id, 'stable-id');
      expect(copy.notes, 'new');
      expect(copy.memberNumber, '123456');
      expect(copy.memberId, 'M-1');
      expect(copy.customColor, 0xFF1565C0);
    });

    test('copyWith can give a card a new ID', () {
      final original = LoyaltyCard(
        id: 'stable-id',
        storeName: 'Flybuys',
        memberNumber: '123456',
      );

      expect(original.copyWith(id: 'other').id, 'other');
      expect(original.copyWith(id: 'other').notes, original.notes);
    });
  });

  group('member number', () {
    test('is empty by default and left out of the saved data', () {
      final card = LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456');

      expect(card.memberId, '');
      expect(card.toJson().containsKey('memberId'), isFalse);
    });

    test('is saved and read back', () {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        memberId: 'M-77',
      );

      expect(card.toJson()['memberId'], 'M-77');
      expect(LoyaltyCard.fromJson(card.toJson()).memberId, 'M-77');
    });

    test('the card number stays the number used for the barcode', () {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        memberId: 'M-77',
      );

      expect(card.cardNumber, '123456');
      expect(card.toJson()['memberNumber'], '123456');
    });

    test('older data without a member number loads with none', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'Flybuys',
        'memberNumber': '123456',
      });

      expect(card.memberId, '');
    });

    test('a member number that is not text is refused', () {
      expect(
        () => LoyaltyCard.fromJson({
          'storeName': 'Flybuys',
          'memberNumber': '123456',
          'memberId': 77,
        }),
        throwsFormatException,
      );
    });
  });
}
