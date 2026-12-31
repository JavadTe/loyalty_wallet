import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_import_review.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

LoyaltyCard _card({
  String? id,
  String store = 'Random Shop',
  String number = '111111',
  String memberId = '',
  String notes = '',
  String logoDomain = '',
  int? colour,
}) {
  return LoyaltyCard(
    id: id,
    storeName: store,
    memberNumber: number,
    memberId: memberId,
    notes: notes,
    logoDomain: logoDomain,
    customColor: colour,
  );
}

void main() {
  group('sanitiseImportedCard', () {
    test('keeps an ordinary card as it is', () {
      final card = sanitiseImportedCard(
        _card(id: 'abc-123', number: '123456', notes: 'Line one\nLine two'),
      );

      expect(card, isNotNull);
      expect(card!.id, 'abc-123');
      expect(card.storeName, 'Random Shop');
      expect(card.memberNumber, '123456');
      expect(card.notes, 'Line one\nLine two');
    });

    test('removes control and direction-changing characters', () {
      final card = sanitiseImportedCard(
        _card(
          store: 'Random\u202E Shop\u0000',
          number: '12\u200B34\u0007',
          memberId: 'M\u2066-1',
          notes: 'Hello\u202Eworld\u0000',
        ),
      );

      expect(card!.storeName, 'Random Shop');
      expect(card.memberNumber, '1234');
      expect(card.memberId, 'M-1');
      expect(card.notes, 'Helloworld');
    });

    test('collapses spaces and line breaks in names and numbers', () {
      final card = sanitiseImportedCard(
        _card(store: '  Random \n  Shop  ', number: ' 12 34 '),
      );

      expect(card!.storeName, 'Random Shop');
      expect(card.memberNumber, '12 34');
    });

    test('cuts a long store name and long notes short', () {
      final card = sanitiseImportedCard(
        _card(store: 'S' * 200, notes: 'n' * 5000),
      );

      expect(card!.storeName.length, ImportLimits.maxStoreName);
      expect(card.notes.length, ImportLimits.maxNotes);
    });

    test('refuses a card number that is too long instead of cutting it', () {
      expect(sanitiseImportedCard(_card(number: '1' * 65)), isNull);
      expect(sanitiseImportedCard(_card(number: '1' * 64)), isNotNull);
    });

    test('refuses a member number that is too long', () {
      expect(sanitiseImportedCard(_card(memberId: 'M' * 65)), isNull);
    });

    test('refuses a card with nothing left after cleaning', () {
      expect(sanitiseImportedCard(_card(store: '\u202E\u0000')), isNull);
      expect(sanitiseImportedCard(_card(number: '\u200B  ')), isNull);
    });

    test('gives a card with an odd ID a fresh one', () {
      final card = sanitiseImportedCard(
        _card(id: '../../etc/passwd; DROP TABLE'),
      );

      expect(card!.id, isNot(contains('/')));
      expect(card.id, matches(RegExp(r'^[A-Za-z0-9_-]{1,64}$')));
    });

    test('drops a logo address that is not a plain website name', () {
      expect(
        sanitiseImportedCard(
          _card(logoDomain: 'javascript:alert(1)'),
        )!.logoDomain,
        '',
      );
      expect(
        sanitiseImportedCard(
          _card(logoDomain: 'bad domain<script>'),
        )!.logoDomain,
        '',
      );
      expect(
        sanitiseImportedCard(
          _card(logoDomain: 'https://www.example.com.au/path?x=1'),
        )!.logoDomain,
        'example.com.au',
      );
    });

    test('makes a custom colour fully opaque', () {
      expect(
        sanitiseImportedCard(_card(colour: 0x00FF0000))!.customColor,
        0xFFFF0000,
      );
      expect(sanitiseImportedCard(_card())!.customColor, isNull);
    });
  });

  group('buildImportReview', () {
    test('a store the wallet does not have is a new card', () {
      final review = buildImportReview(
        existing: [_card(store: 'Shop A', number: '111111')],
        incoming: [_card(store: 'Shop B', number: '222222')],
      );

      expect(review.newCards, hasLength(1));
      expect(review.sameStore, isEmpty);
      expect(review.alreadyHave, isEmpty);
    });

    test('a number the wallet already uses is not offered again', () {
      final review = buildImportReview(
        existing: [_card(store: 'Shop A', number: '111111')],
        incoming: [_card(store: 'Shop B', number: '111111')],
      );

      expect(review.alreadyHave, hasLength(1));
      expect(review.alreadyHave.single.existing!.storeName, 'Shop A');
      expect(review.hasChoices, isFalse);
    });

    test('the same store with a different number needs a choice', () {
      final mine = _card(store: 'Random Shop', number: '111111');
      final review = buildImportReview(
        existing: [mine],
        incoming: [_card(store: 'random  SHOP', number: '222222')],
      );

      expect(review.sameStore, hasLength(1));
      expect(review.sameStore.single.existing, mine);
      expect(review.sameStore.single.canUpdate, isTrue);
      expect(review.hasChoices, isTrue);
    });

    test('only one received card may update a given card', () {
      final review = buildImportReview(
        existing: [_card(number: '111111')],
        incoming: [
          _card(number: '222222'),
          _card(number: '333333'),
        ],
      );

      expect(review.sameStore.map((e) => e.canUpdate), [true, false]);
    });

    test('a number repeated inside the file is only offered once', () {
      final review = buildImportReview(
        existing: const [],
        incoming: [
          _card(store: 'Shop A', number: '555555'),
          _card(store: 'Shop B', number: '555555'),
        ],
      );

      expect(review.newCards, hasLength(1));
      expect(review.alreadyHave, hasLength(1));
    });

    test('counts entries that were not valid', () {
      final review = buildImportReview(
        existing: const [],
        incoming: [
          _card(number: '1' * 100),
          _card(number: '777777'),
        ],
        skipped: 2,
      );

      expect(review.invalidCount, 3);
      expect(review.newCards, hasLength(1));
    });

    test('new cards start selected and same-store cards start on skip', () {
      final review = buildImportReview(
        existing: [_card(store: 'Shop A', number: '111111')],
        incoming: [
          _card(store: 'Shop B', number: '222222'),
          _card(store: 'Shop A', number: '333333'),
        ],
      );

      expect(review.newCards.single.include, isTrue);
      expect(review.sameStore.single.choice, SameStoreChoice.skip);
      expect(review.addCount, 1);
      expect(review.updateCount, 0);
    });

    test('does not change the cards the wallet already has', () {
      final existing = [_card(number: '111111', notes: 'mine')];

      buildImportReview(
        existing: existing,
        incoming: [_card(number: '222222', notes: 'theirs')],
      );

      expect(existing.single.notes, 'mine');
      expect(existing.single.memberNumber, '111111');
    });
  });

  group('applyImportReview', () {
    test('adds the selected new cards only', () {
      final review = buildImportReview(
        existing: const [],
        incoming: [
          _card(store: 'Shop A', number: '111111'),
          _card(store: 'Shop B', number: '222222'),
        ],
      );
      review.newCards.last.include = false;

      final outcome = applyImportReview(const [], review);

      expect(outcome.cards.map((c) => c.storeName), ['Shop A']);
      expect(outcome.added, 1);
      expect(outcome.updated, 0);
    });

    test('update replaces the number and keeps ID, notes and colour', () {
      final mine = _card(
        id: 'mine-1',
        number: '111111',
        notes: 'my notes',
        colour: 0xFF123456,
      );
      final review = buildImportReview(
        existing: [mine],
        incoming: [_card(number: '222222', memberId: 'M-9')],
      );
      review.sameStore.single.choice = SameStoreChoice.update;

      final outcome = applyImportReview([mine], review);

      expect(outcome.cards, hasLength(1));
      expect(outcome.updated, 1);
      expect(outcome.added, 0);

      final updated = outcome.cards.single;

      expect(updated.id, 'mine-1');
      expect(updated.memberNumber, '222222');
      expect(updated.memberId, 'M-9');
      expect(updated.notes, 'my notes');
      expect(updated.customColor, 0xFF123456);
    });

    test('update keeps the old member number when none was sent', () {
      final mine = _card(number: '111111', memberId: 'OLD');
      final review = buildImportReview(
        existing: [mine],
        incoming: [_card(number: '222222')],
      );
      review.sameStore.single.choice = SameStoreChoice.update;

      expect(applyImportReview([mine], review).cards.single.memberId, 'OLD');
    });

    test('keep both adds the card and leaves the old one alone', () {
      final mine = _card(id: 'mine-1', number: '111111');
      final review = buildImportReview(
        existing: [mine],
        incoming: [_card(number: '222222')],
      );
      review.sameStore.single.choice = SameStoreChoice.keepBoth;

      final outcome = applyImportReview([mine], review);

      expect(outcome.cards.map((c) => c.memberNumber), ['111111', '222222']);
      expect(outcome.added, 1);
      expect(outcome.updated, 0);
    });

    test('skip changes nothing', () {
      final mine = _card(number: '111111');
      final review = buildImportReview(
        existing: [mine],
        incoming: [_card(number: '222222')],
      );

      final outcome = applyImportReview([mine], review);

      expect(outcome.cards, [mine]);
      expect(outcome.added, 0);
      expect(outcome.updated, 0);
    });

    test('an update that is not offered is ignored', () {
      final mine = _card(number: '111111');
      final review = buildImportReview(
        existing: [mine],
        incoming: [
          _card(number: '222222'),
          _card(number: '333333'),
        ],
      );
      review.sameStore.first.choice = SameStoreChoice.update;
      review.sameStore.last.choice = SameStoreChoice.update;

      final outcome = applyImportReview([mine], review);

      expect(outcome.updated, 1);
      expect(outcome.cards.single.memberNumber, '222222');
    });

    test('does not change the list it was given', () {
      final mine = _card(number: '111111');
      final existing = [mine];
      final review = buildImportReview(
        existing: existing,
        incoming: [_card(store: 'Shop B', number: '222222')],
      );

      applyImportReview(existing, review);

      expect(existing, [mine]);
    });

    test('keeps every card number and ID unique', () {
      final existing = [
        _card(id: 'same-id', store: 'Shop A', number: '111111'),
      ];
      final review = buildImportReview(
        existing: existing,
        incoming: [
          _card(id: 'same-id', store: 'Shop B', number: '222222'),
          _card(id: 'other', store: 'Shop A', number: '333333'),
        ],
      );
      review.sameStore.single.choice = SameStoreChoice.keepBoth;

      final cards = applyImportReview(existing, review).cards;

      expect(cards, hasLength(3));
      expect(cards.map((c) => c.id).toSet(), hasLength(3));
      expect(cards.map((c) => c.memberNumber).toSet(), hasLength(3));
    });
  });
}
