import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

const _iterations = 10000;
const _passphrase = 'correct horse battery';

LoyaltyCard _card({
  String? id,
  String store = 'Random Shop',
  String number = '111111',
  String memberId = '',
}) {
  return LoyaltyCard(
    id: id,
    storeName: store,
    memberNumber: number,
    memberId: memberId,
  );
}

Future<List<int>> _encode(List<LoyaltyCard> cards) {
  return CardShareCodec.encode(
    cards,
    _passphrase,
    iterations: _iterations,
    useIsolate: false,
  );
}

Future<List<LoyaltyCard>> _decode(List<int> bytes) {
  return CardShareCodec.decode(bytes, _passphrase, useIsolate: false);
}

Future<SecretKey> _key(List<int> salt, int iterations) {
  return Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: _passphrase, nonce: salt);
}

List<int> get _aad => utf8.encode('loyalty_wallet_share:1');

/// Builds a card file around any payload, the same way the app does, so tests
/// can make files from older or newer versions of the app.
Future<List<int>> _makeFile(Map<String, dynamic> payload) async {
  final salt = List<int>.generate(16, (index) => index + 1);
  final algorithm = AesGcm.with256bits();
  final box = await algorithm.encrypt(
    utf8.encode(jsonEncode(payload)),
    secretKey: await _key(salt, _iterations),
    nonce: algorithm.newNonce(),
    aad: _aad,
  );

  return utf8.encode(
    jsonEncode({
      'format': 'loyalty_wallet_share',
      'version': 1,
      'kdf': 'pbkdf2-hmac-sha256',
      'iterations': _iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    }),
  );
}

/// Opens a file made by the app and returns the data inside it.
Future<Map<String, dynamic>> _readPayload(List<int> bytes) async {
  final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  final clearText = await AesGcm.with256bits().decrypt(
    SecretBox(
      base64Decode(envelope['cipherText'] as String),
      nonce: base64Decode(envelope['nonce'] as String),
      mac: Mac(base64Decode(envelope['mac'] as String)),
    ),
    secretKey: await _key(
      base64Decode(envelope['salt'] as String),
      envelope['iterations'] as int,
    ),
    aad: _aad,
  );

  return jsonDecode(utf8.decode(clearText)) as Map<String, dynamic>;
}

void main() {
  group('card files and IDs', () {
    test('the file carries a format version for the cards inside', () async {
      final payload = await _readPayload(await _encode([_card()]));

      expect(payload['formatVersion'], CardShareCodec.payloadFormatVersion);
      expect(CardShareCodec.payloadFormatVersion, LoyaltyCard.formatVersion);
    });

    test('card IDs survive sharing', () async {
      final cards = await _decode(
        await _encode([
          _card(id: 'id-one', number: '1'),
          _card(id: 'id-two', number: '2'),
        ]),
      );

      expect(cards.map((card) => card.id), ['id-one', 'id-two']);
    });

    test('member numbers survive sharing', () async {
      final cards = await _decode(
        await _encode([_card(number: '1', memberId: 'M-77')]),
      );

      expect(cards.single.memberNumber, '1');
      expect(cards.single.memberId, 'M-77');
    });

    test('an older file without IDs or a version still opens', () async {
      final cards = await _decode(
        await _makeFile({
          'cards': [
            {'storeName': 'Myer', 'memberNumber': '222222'},
          ],
        }),
      );

      expect(cards.single.storeName, 'Myer');
      expect(cards.single.id, hasLength(32));
    });

    test('a file from a newer version of the app is refused', () async {
      final bytes = await _makeFile({
        'formatVersion': CardShareCodec.payloadFormatVersion + 1,
        'cards': <Object>[],
      });

      expect(
        () => _decode(bytes),
        throwsA(
          isA<CardShareException>().having(
            (error) => error.message,
            'message',
            contains('newer version'),
          ),
        ),
      );
    });

    test('a file with a format version that is not a number is refused', () {
      expect(() async {
        await _decode(
          await _makeFile({'formatVersion': 'two', 'cards': <Object>[]}),
        );
      }, throwsA(isA<CardShareException>()));
    });
  });

  group('importing and IDs', () {
    test('importing the same file twice does not make duplicates', () async {
      final bytes = await _encode([
        _card(id: 'id-one', number: '1'),
        _card(id: 'id-two', number: '2'),
      ]);

      final firstPlan = planCardImport(
        existing: const [],
        incoming: await _decode(bytes),
      );
      final secondPlan = planCardImport(
        existing: firstPlan.cardsToAdd,
        incoming: await _decode(bytes),
      );

      expect(firstPlan.cardsToAdd, hasLength(2));
      expect(secondPlan.cardsToAdd, isEmpty);
      expect(secondPlan.duplicates, hasLength(2));
    });

    test('imported cards keep the IDs from the file', () {
      final plan = planCardImport(
        existing: [_card(id: 'mine', number: '9')],
        incoming: [_card(id: 'id-one', number: '1')],
      );

      expect(plan.cardsToAdd.single.id, 'id-one');
    });

    test('an ID already used by another card gets a fresh one', () {
      final plan = planCardImport(
        existing: [_card(id: 'same-id', number: '9')],
        incoming: [_card(id: 'same-id', number: '1')],
      );

      expect(plan.cardsToAdd, hasLength(1));
      expect(plan.cardsToAdd.single.id, isNot('same-id'));
      expect(plan.cardsToAdd.single.id, hasLength(32));
    });

    test('two imported cards with the same ID do not share it', () {
      final plan = planCardImport(
        existing: const [],
        incoming: [
          _card(id: 'same-id', number: '1'),
          _card(id: 'same-id', number: '2'),
        ],
      );

      expect(plan.cardsToAdd, hasLength(2));
      expect(plan.cardsToAdd[0].id, isNot(plan.cardsToAdd[1].id));
    });

    test('imported cards keep their member number', () {
      final plan = planCardImport(
        existing: const [],
        incoming: [_card(number: '1', memberId: ' M-77 ')],
      );

      expect(plan.cardsToAdd.single.memberId, 'M-77');
    });
  });
}
