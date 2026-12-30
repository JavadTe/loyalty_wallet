import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/card_storage.dart';
import 'package:loyalty_wallet/loyalty_barcode_format.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_card_store.dart';

class _UnreadableCardStore implements CardStore {
  int writeCount = 0;

  @override
  Future<List<String>> readCardStrings() async {
    throw StateError('Test read failure');
  }

  @override
  Future<void> writeCardStrings(List<String> cards) async {
    writeCount++;
  }
}

class _FlakyCardStore implements CardStore {
  bool failReads = true;
  final List<String> cards;

  _FlakyCardStore(this.cards);

  @override
  Future<List<String>> readCardStrings() async {
    if (failReads) {
      throw StateError('Test read failure');
    }
    return List<String>.of(cards);
  }

  @override
  Future<void> writeCardStrings(List<String> cards) async {}
}

Future<void> _addCardThroughUi(
  WidgetTester tester, {
  required String store,
  required String number,
}) async {
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();

  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), store);
  await tester.enterText(fields.at(1), number);
  await tester.scrollUntilVisible(
    find.text('Save Card'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Save Card'));
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>?> _openAddCardScreen(
  WidgetTester tester, {
  LoyaltyCard? existingCard,
}) async {
  Map<String, dynamic>? result;

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddCardScreen(existingCard: existingCard),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          );
        },
      ),
    ),
  );

  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();

  return result;
}

void main() {
  group('storage safety', () {
    testWidgets('does not write when saved cards could not be read', (
      tester,
    ) async {
      final store = _UnreadableCardStore();

      await tester.pumpWidget(LoyaltyWalletApp(cardStore: store));
      await tester.pumpAndSettle();

      expect(find.textContaining('Could not read saved cards'), findsOneWidget);

      await _addCardThroughUi(tester, store: 'Flybuys', number: '123456');

      expect(store.writeCount, 0);
      expect(find.text('Could not save the card. Try again.'), findsOneWidget);
    });

    testWidgets('Try again loads the cards once storage works', (tester) async {
      final store = _FlakyCardStore([
        jsonEncode({'storeName': 'Flybuys', 'memberNumber': '111111'}),
      ]);

      await tester.pumpWidget(LoyaltyWalletApp(cardStore: store));
      await tester.pumpAndSettle();

      expect(find.byType(LoyaltyCardTile), findsNothing);

      store.failReads = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(LoyaltyCardTile), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('keeps damaged records when a card is added', (tester) async {
      const damagedRecord = 'this is not valid card json';
      final store = MemoryCardStore(
        cards: [
          jsonEncode({
            'storeName': 'Flybuys',
            'memberNumber': '111111',
            'barcodeFormat': 'code128',
          }),
          damagedRecord,
        ],
      );

      await tester.pumpWidget(LoyaltyWalletApp(cardStore: store));
      await tester.pumpAndSettle();

      expect(find.textContaining('damaged card record'), findsOneWidget);

      await _addCardThroughUi(tester, store: 'Myer', number: '222222');

      expect(store.cards, contains(damagedRecord));
      expect(store.cards, hasLength(3));
    });
  });

  group('AddCardScreen number field', () {
    testWidgets('accepts letters and symbols', (tester) async {
      await _openAddCardScreen(tester);

      final numberField = tester.widget<TextField>(
        find.byType(TextField).at(1),
      );
      expect(numberField.keyboardType, TextInputType.text);
    });

    testWidgets('keeps the saved barcode format when the number is unchanged', (
      tester,
    ) async {
      Map<String, dynamic>? result;
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '4006381333931',
        barcodeNumber: '4006381333931',
        barcodeFormat: LoyaltyBarcodeFormat.ean13,
        cardColor: 0xFF0055A6,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.push<Map<String, dynamic>>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddCardScreen(existingCard: card),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Re-enter the same number, as happens when a user taps and retypes it.
      await tester.enterText(find.byType(TextField).at(1), '4006381333931');
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      expect(result!['barcodeFormat'], 'ean13');
    });

    testWidgets('falls back to Code 128 when the number no longer fits', (
      tester,
    ) async {
      Map<String, dynamic>? result;
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '4006381333931',
        barcodeNumber: '4006381333931',
        barcodeFormat: LoyaltyBarcodeFormat.ean13,
        cardColor: 0xFF0055A6,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.push<Map<String, dynamic>>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddCardScreen(existingCard: card),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(1), 'AB-12');
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      expect(result!['barcodeFormat'], 'code128');
      expect(result!['memberNumber'], 'AB-12');
    });
  });
}
