import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_import_review.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

// These tests build card files the way a careless or hostile sender might, and
// check that the app copes: nothing crashes, nothing unsafe reaches the
// Review screen, and nothing in the wallet changes unless the person chooses.

const _iterations = 10000;
const _passphrase = 'correct horse battery';

Map<String, dynamic> _envelope() {
  return {
    'format': 'loyalty_wallet_share',
    'version': 1,
    'kdf': 'pbkdf2-hmac-sha256',
    'iterations': _iterations,
  };
}

Future<Map<String, dynamic>> _makeEnvelope(Object payload) async {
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

  return {
    ..._envelope(),
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'cipherText': base64Encode(box.cipherText),
    'mac': base64Encode(box.mac.bytes),
  };
}

Future<List<int>> _makeFile(Object payload) async {
  return utf8.encode(jsonEncode(await _makeEnvelope(payload)));
}

Map<String, dynamic> _payload(List<Object?> cards) {
  return {'formatVersion': 2, 'cards': cards};
}

/// The whole path a received file takes before the Review screen.
Future<ImportReview> _receive(
  Object payload, {
  List<LoyaltyCard> existing = const [],
}) async {
  final file = await _makeFile(payload);
  final decoded = await CardShareCodec.decodeDetailed(
    file,
    _passphrase,
    useIsolate: false,
  );

  return buildImportReview(
    existing: existing,
    incoming: decoded.cards,
    skipped: decoded.skipped,
  );
}

Matcher _cardFileError([String? text]) {
  return throwsA(
    isA<CardShareException>().having(
      (e) => e.message,
      'message',
      text == null ? isNotEmpty : contains(text),
    ),
  );
}

void main() {
  group('a file that is damaged or built wrongly', () {
    test('the wrong passphrase is refused', () async {
      final file = await _makeFile(_payload([]));

      expect(
        CardShareCodec.decodeDetailed(
          file,
          'not the passphrase',
          useIsolate: false,
        ),
        _cardFileError('Wrong passphrase'),
      );
    });

    test('a changed byte in the encrypted part is refused', () async {
      final envelope = await _makeEnvelope(_payload([]));
      final cipher = base64Decode(envelope['cipherText'] as String);

      cipher[0] = cipher[0] ^ 0xff;
      envelope['cipherText'] = base64Encode(cipher);

      expect(
        CardShareCodec.decodeDetailed(
          utf8.encode(jsonEncode(envelope)),
          _passphrase,
          useIsolate: false,
        ),
        _cardFileError('damaged'),
      );
    });

    test('a huge iteration count is refused before any work is done', () async {
      final envelope = await _makeEnvelope(_payload([]));

      envelope['iterations'] = 2000000000;

      expect(
        CardShareCodec.decodeDetailed(
          utf8.encode(jsonEncode(envelope)),
          _passphrase,
          useIsolate: false,
        ),
        _cardFileError('not a Loyalty Wallet card file'),
      );
    });

    test('missing or wrongly typed fields are refused', () async {
      final envelope = await _makeEnvelope(_payload([]));

      envelope['salt'] = 12345;

      expect(
        CardShareCodec.decodeDetailed(
          utf8.encode(jsonEncode(envelope)),
          _passphrase,
          useIsolate: false,
        ),
        _cardFileError('not a Loyalty Wallet card file'),
      );
    });

    test('a card list that is not a list is refused', () async {
      final file = await _makeFile({'formatVersion': 2, 'cards': 'nope'});

      expect(
        CardShareCodec.decodeDetailed(file, _passphrase, useIsolate: false),
        _cardFileError('not a Loyalty Wallet card file'),
      );
    });

    test('contents that are not an object are refused', () async {
      final file = await _makeFile([1, 2, 3]);

      expect(
        CardShareCodec.decodeDetailed(file, _passphrase, useIsolate: false),
        _cardFileError('not a Loyalty Wallet card file'),
      );
    });

    test('entries that are not cards are skipped and counted', () async {
      final review = await _receive(
        _payload([
          LoyaltyCard(storeName: 'Shop A', memberNumber: '1').toJson(),
          5,
          'text',
          null,
          [1, 2],
          {'storeName': 'No number'},
        ]),
      );

      expect(review.entries, hasLength(1));
      expect(review.invalidCount, 5);
    });
  });

  group('a card with hostile content', () {
    Future<LoyaltyCard> receiveOne(Map<String, dynamic> card) async {
      final review = await _receive(_payload([card]));

      expect(review.entries, hasLength(1));

      return review.entries.single.incoming;
    }

    test('hidden and direction-flipping characters are removed', () async {
      final card = await receiveOne({
        'storeName': 'Zzqx\u202E\u200B\u0000 Wvyk',
        'memberNumber': '12\u200B34\u202E56',
        'notes': 'Hello\u202E\u2066 there\u0007',
      });

      expect(card.storeName, 'Zzqx Wvyk');
      expect(card.memberNumber, '123456');
      expect(card.notes, 'Hello there');
    });

    test('a huge name and huge notes are cut short', () async {
      final card = await receiveOne({
        'storeName': 'A' * 10000,
        'memberNumber': '123456',
        'notes': 'N' * 1000000,
      });

      expect(
        card.storeName.length,
        lessThanOrEqualTo(ImportLimits.maxStoreName),
      );
      expect(card.notes.length, lessThanOrEqualTo(ImportLimits.maxNotes));
    });

    test('a number that is too long is refused, not cut', () async {
      final review = await _receive(
        _payload([
          {'storeName': 'Shop', 'memberNumber': '9' * 65},
          {'storeName': 'Shop', 'memberNumber': '123', 'memberId': '8' * 65},
        ]),
      );

      expect(review.entries, isEmpty);
      expect(review.invalidCount, 2);
    });

    test('script and web text stays as plain text', () async {
      final card = await receiveOne({
        'storeName': '<script>alert(1)</script>',
        'memberNumber': '123456',
        'notes': '<img src=x onerror=alert(1)> http://evil.example/steal',
      });

      expect(card.storeName, '<script>alert(1)</script>');
      expect(card.notes, contains('<img'));
    });

    test(
      'a logo address that is not a plain website name is dropped',
      () async {
        for (final bad in [
          'javascript:alert(1)',
          'file:///etc/passwd',
          'http://127.0.0.1:8080/x',
          '../../secret',
          'evil.com\nhost: other.com',
          'a b.com',
        ]) {
          final card = await receiveOne({
            'storeName': 'Shop',
            'memberNumber': '123456',
            'logoDomain': bad,
          });

          expect(card.logoDomain, isNot(contains(':')), reason: bad);
          expect(card.logoDomain, isNot(contains('/')), reason: bad);
          expect(card.logoDomain, isNot(contains('\n')), reason: bad);
          expect(card.logoDomain, isNot(contains(' ')), reason: bad);
        }
      },
    );

    test('an odd ID is replaced', () async {
      for (final bad in ['../../etc/passwd', 'a b', 'x' * 500, '<b>']) {
        final card = await receiveOne({
          'id': bad,
          'storeName': 'Shop',
          'memberNumber': '123456',
        });

        expect(card.id, matches(RegExp(r'^[A-Za-z0-9_-]{1,64}$')), reason: bad);
        expect(card.id, isNot(bad));
      }
    });

    test('a see-through colour is made solid', () async {
      final card = await receiveOne({
        'storeName': 'Shop',
        'memberNumber': '123456',
        'customColor': 0x00FFFFFF,
      });

      expect(card.customColor, 0xFFFFFFFF);
    });

    test(
      'a look-alike name with hidden characters matches the real store',
      () async {
        final review = await _receive(
          _payload([
            {'storeName': 'Fly\u200Bbuys', 'memberNumber': '999999'},
          ]),
          existing: [LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456')],
        );

        expect(review.entries.single.kind, ImportKind.sameStore);
      },
    );
  });

  group('what the file can and cannot change', () {
    test('nothing changes unless the person chooses', () async {
      final existing = [
        LoyaltyCard(
          storeName: 'Flybuys',
          memberNumber: '123456',
          notes: 'mine',
        ),
      ];
      final review = await _receive(
        _payload([
          {'storeName': 'Flybuys', 'memberNumber': '999999', 'notes': 'theirs'},
        ]),
        existing: existing,
      );

      final outcome = applyImportReview(existing, review);

      expect(outcome.added, 0);
      expect(outcome.updated, 0);
      expect(outcome.cards.single.memberNumber, '123456');
      expect(outcome.cards.single.notes, 'mine');
    });

    test('an update never replaces the notes', () async {
      final existing = [
        LoyaltyCard(
          storeName: 'Flybuys',
          memberNumber: '123456',
          notes: 'mine',
        ),
      ];
      final review = await _receive(
        _payload([
          {'storeName': 'Flybuys', 'memberNumber': '999999', 'notes': 'theirs'},
        ]),
        existing: existing,
      );

      review.entries.single.choice = SameStoreChoice.update;

      final outcome = applyImportReview(existing, review);

      expect(outcome.cards.single.memberNumber, '999999');
      expect(outcome.cards.single.notes, 'mine');
    });

    test('a card that reuses a number in the wallet is not offered', () async {
      final existing = [
        LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456'),
      ];
      final review = await _receive(
        _payload([
          {'storeName': 'Other Shop', 'memberNumber': '123456'},
        ]),
        existing: existing,
      );

      expect(review.entries.single.kind, ImportKind.alreadyHave);
      expect(review.hasChoices, isFalse);
    });

    test('the same number twice in the file is offered once', () async {
      final review = await _receive(
        _payload([
          {'storeName': 'Shop A', 'memberNumber': '555'},
          {'storeName': 'Shop B', 'memberNumber': '555'},
        ]),
      );

      expect(review.newCards, hasLength(1));
      expect(review.alreadyHave, hasLength(1));
    });

    test('cards that share an ID still get their own IDs', () async {
      final existing = [
        LoyaltyCard(
          id: 'same-id',
          storeName: 'Flybuys',
          memberNumber: '123456',
        ),
      ];
      final review = await _receive(
        _payload([
          {'id': 'same-id', 'storeName': 'Shop A', 'memberNumber': '1'},
          {'id': 'same-id', 'storeName': 'Shop B', 'memberNumber': '2'},
          {'id': 'same-id', 'storeName': 'Shop C', 'memberNumber': '3'},
        ]),
        existing: existing,
      );

      final outcome = applyImportReview(existing, review);
      final ids = outcome.cards.map((card) => card.id).toList();
      final numbers = outcome.cards.map((card) => card.memberNumber).toList();

      expect(outcome.cards, hasLength(4));
      expect(ids.toSet(), hasLength(4));
      expect(numbers.toSet(), hasLength(4));
      expect(outcome.cards.first.id, 'same-id');
    });

    test('a file of only bad cards offers nothing', () async {
      final review = await _receive(
        _payload([
          {'storeName': '', 'memberNumber': '1'},
          {'storeName': 'Shop', 'memberNumber': '   '},
          {'storeName': '\u200B\u200B', 'memberNumber': '2'},
        ]),
      );

      expect(review.hasChoices, isFalse);
      expect(review.invalidCount, 3);
    });
  });
}
