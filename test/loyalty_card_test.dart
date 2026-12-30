import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/loyalty_barcode_format.dart';

void main() {
  group('LoyaltyCard', () {
    test('converts LoyaltyCard to JSON', () {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeFormat: LoyaltyBarcodeFormat.qrCode,
        notes: 'This is my main Flybuys card.',
      );

      final json = card.toJson();

      expect(json['storeName'], 'Flybuys');
      expect(json['memberNumber'], '123456');
      expect(json['barcodeFormat'], 'qrCode');
      expect(json['notes'], 'This is my main Flybuys card.');
    });

    test('does not write the removed barcodeNumber and cardColor fields', () {
      final json = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
      ).toJson();

      expect(json.containsKey('barcodeNumber'), isFalse);
      expect(json.containsKey('cardColor'), isFalse);
    });

    test('creates LoyaltyCard from JSON', () {
      final json = {
        'storeName': 'Myer',
        'memberNumber': '333333',
        'notes': 'Use this card during sales.',
      };

      final card = LoyaltyCard.fromJson(json);

      expect(card.storeName, 'Myer');
      expect(card.memberNumber, '333333');
      expect(card.notes, 'Use this card during sales.');
    });

    test('still reads older files that have barcodeNumber and cardColor', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'IKEA',
        'memberNumber': '111111',
        'barcodeNumber': '999999',
        'cardColor': 0xFF0058A3,
        'notes': 'Family card.',
      });

      expect(card.storeName, 'IKEA');
      expect(card.memberNumber, '111111');
      expect(card.notes, 'Family card.');
    });

    test('ignores the old fields even when they hold odd values', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'IKEA',
        'memberNumber': '111111',
        'barcodeNumber': 12,
        'cardColor': 'red',
      });

      expect(card.memberNumber, '111111');
    });

    test('a card saved now can be read back unchanged', () {
      final original = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeFormat: LoyaltyBarcodeFormat.ean13,
        notes: 'Keep safe.',
        logoDomain: 'flybuys.com.au',
        customColor: 0xFF1565C0,
      );

      final copy = LoyaltyCard.fromJson(original.toJson());

      expect(copy.storeName, original.storeName);
      expect(copy.memberNumber, original.memberNumber);
      expect(copy.barcodeFormat, original.barcodeFormat);
      expect(copy.notes, original.notes);
      expect(copy.logoDomain, original.logoDomain);
      expect(copy.customColor, original.customColor);
    });

    test('uses empty notes if notes are missing', () {
      final json = {'storeName': 'Flybuys', 'memberNumber': '123456'};

      final card = LoyaltyCard.fromJson(json);

      expect(card.notes, '');
    });

    test('restores the saved barcode format', () {
      final card = LoyaltyCard.fromJson({
        'storeName': 'Flybuys',
        'memberNumber': '123456',
        'barcodeFormat': 'ean13',
      });

      expect(card.barcodeFormat, LoyaltyBarcodeFormat.ean13);
    });

    test('round trips a custom colour and omits it when not set', () {
      final withColour = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        customColor: 0xFF1565C0,
      );
      final withoutColour = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
      );

      expect(withColour.toJson()['customColor'], 0xFF1565C0);
      expect(withoutColour.toJson().containsKey('customColor'), isFalse);
      expect(LoyaltyCard.fromJson(withColour.toJson()).customColor, 0xFF1565C0);
      expect(LoyaltyCard.fromJson(withoutColour.toJson()).customColor, isNull);
    });

    test('displayColor prefers the custom colour over the brand colour', () {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        customColor: 0xFF6A1B9A,
      );

      expect(card.displayColor, const Color(0xFF6A1B9A));
    });

    test('rejects a custom colour that is not a number', () {
      expect(
        () => LoyaltyCard.fromJson({
          'storeName': 'Flybuys',
          'memberNumber': '123456',
          'customColor': 'blue',
        }),
        throwsFormatException,
      );
    });

    test('rejects malformed required fields', () {
      expect(
        () => LoyaltyCard.fromJson({
          'storeName': 'Flybuys',
          'memberNumber': 123456,
        }),
        throwsFormatException,
      );
    });
  });
}
