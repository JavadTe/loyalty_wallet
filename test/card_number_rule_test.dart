import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

LoyaltyCard _card(String store, String number) {
  return LoyaltyCard(storeName: store, memberNumber: number);
}

void main() {
  group('findCardUsingNumber', () {
    final flybuys = _card('Flybuys', '123456');
    final coles = _card('Coles', '999999');

    test('finds the card with the same number', () {
      expect(findCardUsingNumber([flybuys, coles], '123456'), flybuys);
    });

    test('ignores spaces around the number', () {
      expect(findCardUsingNumber([flybuys, coles], '  123456 '), flybuys);
    });

    test('returns null when the number is unused', () {
      expect(findCardUsingNumber([flybuys, coles], '555555'), isNull);
    });

    test('a blank number never matches', () {
      expect(findCardUsingNumber([_card('Blank', '')], '   '), isNull);
    });

    test('skips the card being edited', () {
      expect(
        findCardUsingNumber([flybuys, coles], '123456', ignoreCard: flybuys),
        isNull,
      );
    });

    test('still finds another card when editing', () {
      expect(
        findCardUsingNumber([flybuys, coles], '123456', ignoreCard: coles),
        flybuys,
      );
    });

    test('the member number is not checked', () {
      final withMemberNumber = LoyaltyCard(
        storeName: 'Myer',
        memberNumber: '777777',
        memberId: '123456',
      );

      expect(findCardUsingNumber([withMemberNumber], '123456'), isNull);
    });
  });

  group('duplicateCardNumberMessage', () {
    test('names the store that already uses the number', () {
      expect(
        duplicateCardNumberMessage(_card('Flybuys', '123456')),
        'This card number is already used by Flybuys.',
      );
    });

    test('falls back when the store name is blank', () {
      expect(
        duplicateCardNumberMessage(_card('  ', '123456')),
        'This card number is already used by another card.',
      );
    });
  });

  group('import', () {
    test('skips a number that exists at a different store', () {
      final plan = planCardImport(
        existing: [_card('Flybuys', '123456')],
        incoming: [_card('Coles', '123456'), _card('Coles', '654321')],
      );

      expect(plan.duplicates.map((card) => card.storeName), ['Coles']);
      expect(plan.duplicates.single.memberNumber, '123456');
      expect(plan.cardsToAdd.map((card) => card.memberNumber), ['654321']);
    });
  });

  group('in the app', () {
    Future<MemoryCardStore> open(
      WidgetTester tester,
      List<LoyaltyCard> cards,
    ) async {
      final store = MemoryCardStore(
        cards: [for (final card in cards) jsonEncode(card.toJson())],
      );

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: store,
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: MemorySettingsStore(),
        ),
      );
      await tester.pumpAndSettle();

      return store;
    }

    testWidgets('the add form shows the message and keeps what was typed', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AddCardScreen(
            cardNumberCheck: (number) =>
                number == '123456' ? 'This card number is already used.' : null,
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).at(0), 'Coles');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(find.text('This card number is already used.'), findsOneWidget);
      expect(find.byType(AddCardScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        'Coles',
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        '123456',
      );

      // The list scrolled to show the message, so find the field by its text.
      await tester.enterText(
        find.widgetWithText(TextField, '123456'),
        '654321',
      );
      // The old message fades out, so wait for the animation to finish.
      await tester.pumpAndSettle();

      expect(find.text('This card number is already used.'), findsNothing);
    });

    testWidgets('adding a card for another store with a used number is '
        'refused and names the store', (tester) async {
      final store = await open(tester, [_card('Flybuys', '123456')]);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Coles');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(
        find.text('This card number is already used by Flybuys.'),
        findsOneWidget,
      );
      // The form stays open with what was typed, so the number can be fixed.
      expect(find.byType(AddCardScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        'Coles',
      );
      expect(store.cards, hasLength(1));
    });

    testWidgets('editing a card to use a number from another store is '
        'refused and names the store', (tester) async {
      final store = await open(tester, [
        _card('Flybuys', '123456'),
        _card('Zed Shop', '999999'),
      ]);

      await tester.tap(find.byType(LoyaltyCardTile).at(1));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      expect(
        find.text('This card number is already used by Flybuys.'),
        findsOneWidget,
      );
      expect(find.byType(AddCardScreen), findsOneWidget);

      final numbers = [
        for (final saved in store.cards)
          (jsonDecode(saved) as Map<String, dynamic>)['memberNumber'],
      ];

      expect(numbers, unorderedEquals(['123456', '999999']));
    });
  });
}
