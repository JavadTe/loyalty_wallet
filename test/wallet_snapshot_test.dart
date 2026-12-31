import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/wallet_snapshot.dart';

LoyaltyCard _card(String id, String number) {
  return LoyaltyCard(id: id, storeName: 'Flybuys', memberNumber: number);
}

void main() {
  group('WalletSnapshot', () {
    test('starts at version 0 and the time is in UTC', () {
      final snapshot = WalletSnapshot(cards: [_card('a', '1')]);

      expect(snapshot.version, 0);
      expect(snapshot.updatedAt.isUtc, isTrue);
    });

    test('next goes up by one and carries the new cards and time', () {
      final first = WalletSnapshot(
        cards: [_card('a', '1')],
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      final later = DateTime.utc(2026, 2, 1);

      final second = first.next([_card('a', '1'), _card('b', '2')], now: later);

      expect(second.version, 1);
      expect(second.cards, hasLength(2));
      expect(second.updatedAt, later);
      expect(second.isNewerThan(first), isTrue);
      expect(first.isNewerThan(second), isFalse);
      expect(first.isNewerThan(first), isFalse);
    });

    test('the card list cannot be changed afterwards', () {
      final snapshot = WalletSnapshot(cards: [_card('a', '1')]);

      expect(() => snapshot.cards.add(_card('b', '2')), throwsUnsupportedError);
    });

    test('round trips through JSON with IDs, version and time', () {
      final original = WalletSnapshot(
        cards: [_card('a', '1'), _card('b', '2')],
        version: 5,
        updatedAt: DateTime.utc(2026, 3, 4, 5, 6, 7),
      );

      final copy = WalletSnapshot.fromJson(original.toJson());

      expect(copy.version, 5);
      expect(copy.updatedAt, DateTime.utc(2026, 3, 4, 5, 6, 7));
      expect(copy.cards.map((card) => card.id), ['a', 'b']);
      expect(copy.cards.map((card) => card.memberNumber), ['1', '2']);
      expect(original.toJson()['formatVersion'], WalletSnapshot.formatVersion);
    });

    test('a snapshot with no version or time reads as version 0', () {
      final snapshot = WalletSnapshot.fromJson({
        'cards': [
          {'storeName': 'Flybuys', 'memberNumber': '1'},
        ],
      });

      expect(snapshot.version, 0);
      expect(snapshot.cards.single.id, hasLength(32));
    });

    test('a snapshot from a newer app is refused', () {
      expect(
        () => WalletSnapshot.fromJson({
          'formatVersion': WalletSnapshot.formatVersion + 1,
          'cards': <Object>[],
        }),
        throwsFormatException,
      );
    });

    test('one bad card makes the whole snapshot fail', () {
      expect(
        () => WalletSnapshot.fromJson({
          'cards': [
            {'storeName': 'Flybuys', 'memberNumber': '1'},
            {'storeName': 'Myer', 'memberNumber': 2},
          ],
        }),
        throwsFormatException,
      );
    });

    test('rejects cards that are not a list', () {
      expect(
        () => WalletSnapshot.fromJson({'cards': 'nope'}),
        throwsFormatException,
      );
    });

    test('rejects a card entry that is not an object', () {
      expect(
        () => WalletSnapshot.fromJson({
          'cards': ['nope'],
        }),
        throwsFormatException,
      );
    });

    test('rejects a negative or non-numeric version', () {
      expect(
        () => WalletSnapshot.fromJson({'version': -1, 'cards': <Object>[]}),
        throwsFormatException,
      );
      expect(
        () => WalletSnapshot.fromJson({'version': '3', 'cards': <Object>[]}),
        throwsFormatException,
      );
    });

    test('rejects a time that is not a date', () {
      expect(
        () => WalletSnapshot.fromJson({
          'updatedAt': 'yesterday-ish',
          'cards': <Object>[],
        }),
        throwsFormatException,
      );
    });
  });
}
