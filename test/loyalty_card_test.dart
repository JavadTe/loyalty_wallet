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
        barcodeNumber: '123456',
        barcodeFormat: LoyaltyBarcodeFormat.qrCode,
        cardColor: 0xFF0288D1,
        notes: 'This is my main Flybuys card.',
      );

      final json = card.toJson();

      expect(json['storeName'], 'Flybuys');
      expect(json['memberNumber'], '123456');
      expect(json['barcodeNumber'], '123456');
      expect(json['barcodeFormat'], 'qrCode');
      expect(json['cardColor'], 0xFF0288D1);
      expect(json['notes'], 'This is my main Flybuys card.');
    });

    test('creates LoyaltyCard from JSON', () {
      final json = {
        'storeName': 'Myer',
        'memberNumber': '333333',
        'barcodeNumber': '333333',
        'cardColor': 0xFF000000,
        'notes': 'Use this card during sales.',
      };

      final card = LoyaltyCard.fromJson(json);

      expect(card.storeName, 'Myer');
      expect(card.memberNumber, '333333');
      expect(card.barcodeNumber, '333333');
      expect(card.cardColor, 0xFF000000);
      expect(card.notes, 'Use this card during sales.');
    });

    test('uses member number as barcode number', () {
      final json = {
        'storeName': 'IKEA',
        'memberNumber': '111111',
        'barcodeNumber': '999999',
        'cardColor': 0xFF0058A3,
      };

      final card = LoyaltyCard.fromJson(json);

      expect(card.memberNumber, '111111');
      expect(card.barcodeNumber, '111111');
    });

    test('uses default colour if cardColor is missing', () {
      final json = {'storeName': 'Unknown Store', 'memberNumber': '222222'};

      final card = LoyaltyCard.fromJson(json);

      expect(card.cardColor, 0xFF222222);
    });

    test('uses empty notes if notes are missing', () {
      final json = {
        'storeName': 'Flybuys',
        'memberNumber': '123456',
        'cardColor': 0xFF0288D1,
      };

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
        barcodeNumber: '123456',
        cardColor: 0xFF222222,
        customColor: 0xFF1565C0,
      );
      final withoutColour = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeNumber: '123456',
        cardColor: 0xFF222222,
      );

      expect(withColour.toJson()['customColor'], 0xFF1565C0);
      expect(withoutColour.toJson().containsKey('customColor'), isFalse);
      expect(
        LoyaltyCard.fromJson(withColour.toJson()).customColor,
        0xFF1565C0,
      );
      expect(LoyaltyCard.fromJson(withoutColour.toJson()).customColor, isNull);
    });

    test('displayColor prefers the custom colour over the brand colour', () {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeNumber: '123456',
        cardColor: 0xFF222222,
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
