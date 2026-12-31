import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

const _iterations = 10000;
const _passphrase = 'correct horse battery';

Future<List<int>> _makeFile(Map<String, dynamic> payload) async {
  final salt = List<int>.generate(16, (index) => index + 1);
  final algorithm = AesGcm.with256bits();
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: _passphrase, nonce: salt);
  final box = await algorithm.encrypt(
    utf8.encode(jsonEncode(payload)),
    secretKey: key,
    nonce: algorithm.newNonce(),
    aad: utf8.encode('loyalty_wallet_share:1'),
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

void main() {
  test('a file with too many cards is refused', () async {
    final cards = [
      for (var i = 0; i < CardShareCodec.maxCards + 1; i++)
        LoyaltyCard(storeName: 'Shop $i', memberNumber: '$i').toJson(),
    ];
    final file = await _makeFile({'formatVersion': 2, 'cards': cards});

    expect(
      CardShareCodec.decode(file, _passphrase, useIsolate: false),
      throwsA(
        isA<CardShareException>().having(
          (e) => e.message,
          'message',
          contains('too many cards'),
        ),
      ),
    );
  });

  test('a file at the limit is accepted', () async {
    final cards = [
      for (var i = 0; i < CardShareCodec.maxCards; i++)
        LoyaltyCard(storeName: 'Shop $i', memberNumber: '$i').toJson(),
    ];
    final file = await _makeFile({'formatVersion': 2, 'cards': cards});

    final decoded = await CardShareCodec.decode(
      file,
      _passphrase,
      useIsolate: false,
    );

    expect(decoded, hasLength(CardShareCodec.maxCards));
  });

  test('decodeDetailed counts the cards it could not read', () async {
    final file = await _makeFile({
      'formatVersion': 2,
      'cards': [
        LoyaltyCard(storeName: 'Shop A', memberNumber: '1').toJson(),
        {'storeName': 5, 'memberNumber': '2'},
        {'storeName': 'Shop C'},
      ],
    });

    final result = await CardShareCodec.decodeDetailed(
      file,
      _passphrase,
      useIsolate: false,
    );

    expect(result.cards, hasLength(1));
    expect(result.skipped, 2);
  });
}
