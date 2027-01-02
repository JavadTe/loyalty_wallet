import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_barcode_format.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

// A low iteration count keeps the tests fast. The app uses
// CardShareCodec.defaultIterations.
const _testIterations = 10000;
const _passphrase = 'correct horse battery';

LoyaltyCard _card({
  String storeName = 'Flybuys',
  String memberNumber = '4006381333931',
  LoyaltyBarcodeFormat format = LoyaltyBarcodeFormat.ean13,
  String notes = '',
}) {
  return LoyaltyCard(
    storeName: storeName,
    memberNumber: memberNumber,
    barcodeFormat: format,
    notes: notes,
  );
}

Future<List<int>> _encode(List<LoyaltyCard> cards) {
  return CardShareCodec.encode(
    cards,
    _passphrase,
    iterations: _testIterations,
    useIsolate: false,
  );
}

Future<List<LoyaltyCard>> _decode(List<int> bytes, [String? passphrase]) {
  return CardShareCodec.decode(
    bytes,
    passphrase ?? _passphrase,
    useIsolate: false,
  );
}

void main() {
  group('CardShareCodec', () {
    test('round trips cards, formats and notes', () async {
      final bytes = await _encode([
        _card(notes: 'Main card'),
        _card(
          storeName: 'Myer',
          memberNumber: 'AB-123',
          format: LoyaltyBarcodeFormat.qrCode,
        ),
      ]);

      final cards = await _decode(bytes);

      expect(cards, hasLength(2));
      expect(cards[0].storeName, 'Flybuys');
      expect(cards[0].memberNumber, '4006381333931');
      expect(cards[0].barcodeFormat, LoyaltyBarcodeFormat.ean13);
      expect(cards[0].notes, 'Main card');
      expect(cards[1].memberNumber, 'AB-123');
      expect(cards[1].barcodeFormat, LoyaltyBarcodeFormat.qrCode);
    });

    test(
      'does not contain card details or the passphrase in plain text',
      () async {
        final bytes = await _encode([_card(notes: 'private note')]);
        final text = utf8.decode(bytes);

        expect(text, isNot(contains('4006381333931')));
        expect(text, isNot(contains('Flybuys')));
        expect(text, isNot(contains('private note')));
        expect(text, isNot(contains(_passphrase)));
      },
    );

    test('produces a different file each time for the same cards', () async {
      final first = await _encode([_card()]);
      final second = await _encode([_card()]);

      expect(utf8.decode(first), isNot(utf8.decode(second)));
    });

    test('rejects a wrong passphrase', () async {
      final bytes = await _encode([_card()]);

      expect(
        () => _decode(bytes, 'not the right one'),
        throwsA(
          isA<CardShareException>().having(
            (error) => error.message,
            'message',
            contains('Wrong passphrase'),
          ),
        ),
      );
    });

    test('rejects a file that was changed after encryption', () async {
      final bytes = await _encode([_card()]);
      final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final cipherText = base64Decode(envelope['cipherText'] as String);
      cipherText[0] = cipherText[0] ^ 1;
      envelope['cipherText'] = base64Encode(cipherText);

      expect(
        () => _decode(utf8.encode(jsonEncode(envelope))),
        throwsA(isA<CardShareException>()),
      );
    });

    test('rejects files that are not card files', () async {
      expect(
        () => _decode(utf8.encode('hello')),
        throwsA(isA<CardShareException>()),
      );
      expect(
        () => _decode(utf8.encode(jsonEncode({'format': 'something_else'}))),
        throwsA(isA<CardShareException>()),
      );
      expect(() => _decode(<int>[]), throwsA(isA<CardShareException>()));
    });

    test('rejects unreasonable key-derivation settings', () async {
      final bytes = await _encode([_card()]);
      final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

      for (final iterations in [1, 999999999]) {
        envelope['iterations'] = iterations;

        expect(
          () => _decode(utf8.encode(jsonEncode(envelope))),
          throwsA(isA<CardShareException>()),
        );
      }
    });

    test('new files use the stronger settings', () {
      expect(CardShareCodec.defaultIterations, 600000);
      expect(CardShareCodec.minPassphraseLength, 12);
    });

    test('a passphrase of 11 characters is refused, 12 is accepted', () async {
      expect(
        () => CardShareCodec.encode(
          [_card()],
          'elevenchars',
          iterations: _testIterations,
          useIsolate: false,
        ),
        throwsA(isA<CardShareException>()),
      );

      final bytes = await CardShareCodec.encode(
        [_card()],
        'twelve chars',
        iterations: _testIterations,
        useIsolate: false,
      );

      expect(await _decode(bytes, 'twelve chars'), hasLength(1));
    });

    test('a file made with the earlier 200,000 rounds still opens', () async {
      final bytes = await CardShareCodec.encode(
        [_card()],
        _passphrase,
        iterations: 200000,
        useIsolate: false,
      );
      final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

      expect(envelope['iterations'], 200000);
      expect(await _decode(bytes), hasLength(1));
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('rejects a passphrase that is too short', () async {
      expect(
        () => CardShareCodec.encode(
          [_card()],
          'short',
          iterations: _testIterations,
          useIsolate: false,
        ),
        throwsA(isA<CardShareException>()),
      );
    });
  });

  group('planCardImport', () {
    test('adds new cards and skips numbers that already exist', () {
      final plan = planCardImport(
        existing: [_card(memberNumber: '111111')],
        incoming: [
          _card(memberNumber: '111111'),
          _card(storeName: 'Myer', memberNumber: '222222'),
        ],
      );

      expect(plan.cardsToAdd.map((card) => card.memberNumber), ['222222']);
      expect(plan.duplicates.map((card) => card.memberNumber), ['111111']);
    });

    test('skips repeats inside the same file', () {
      final plan = planCardImport(
        existing: const [],
        incoming: [
          _card(memberNumber: '333333'),
          _card(storeName: 'Myer', memberNumber: '333333'),
        ],
      );

      expect(plan.cardsToAdd, hasLength(1));
      expect(plan.duplicates, hasLength(1));
    });

    test('ignores cards without a member number or store name', () {
      final plan = planCardImport(
        existing: const [],
        incoming: [
          _card(memberNumber: '   '),
          _card(storeName: '  ', memberNumber: '444444'),
        ],
      );

      expect(plan.cardsToAdd, isEmpty);
      expect(plan.duplicates, isEmpty);
    });

    test('does not change the existing cards', () {
      final existing = [_card(memberNumber: '555555', notes: 'mine')];

      planCardImport(
        existing: existing,
        incoming: [_card(memberNumber: '555555', notes: 'theirs')],
      );

      expect(existing.single.notes, 'mine');
    });
  });
}
