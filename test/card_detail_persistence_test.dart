import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_card_store.dart';

void main() {
  testWidgets('notes are persisted before leaving the detail screen', (
    tester,
  ) async {
    final cardStore = MemoryCardStore(
      cards: [
        jsonEncode({
          'storeName': 'Flybuys',
          'memberNumber': '123456789',
          'barcodeNumber': '123456789',
          'cardColor': 0xFF0055A6,
          'notes': '',
          'logoDomain': 'flybuys.com.au',
        }),
      ],
    );

    await tester.pumpWidget(LoyaltyWalletApp(cardStore: cardStore));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LoyaltyCardTile));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add notes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Saved immediately');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    final savedCard =
        jsonDecode(cardStore.cards.single) as Map<String, dynamic>;

    expect(savedCard['notes'], 'Saved immediately');
    expect(find.text('Notes saved.'), findsOneWidget);
    expect(find.text('Flybuys'), findsWidgets);
  });

  testWidgets('card edits are persisted before leaving the detail screen', (
    tester,
  ) async {
    final cardStore = MemoryCardStore(
      cards: [
        jsonEncode({
          'storeName': 'Flybuys',
          'memberNumber': '123456789',
          'barcodeNumber': '123456789',
          'cardColor': 0xFF0055A6,
          'notes': '',
          'logoDomain': 'flybuys.com.au',
        }),
      ],
    );

    await tester.pumpWidget(LoyaltyWalletApp(cardStore: cardStore));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LoyaltyCardTile));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit card'));
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(1), '987654321');
    await tester.scrollUntilVisible(
      find.text('Update Card'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Update Card'));
    await tester.pumpAndSettle();

    final savedCard =
        jsonDecode(cardStore.cards.single) as Map<String, dynamic>;

    expect(savedCard['memberNumber'], '987654321');
    // Old fields are no longer written back to storage.
    expect(savedCard.containsKey('barcodeNumber'), isFalse);
    expect(savedCard.containsKey('cardColor'), isFalse);
    expect(find.text('Card updated.'), findsOneWidget);
    // The detail page was scrolled down to reach "Edit card"; scroll back up
    // so the card number is on screen (off-screen list items are not built).
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(find.text('987654321'), findsOneWidget);
  });

  testWidgets('a damaged card does not hide valid cards', (tester) async {
    final cardStore = MemoryCardStore(
      cards: [
        'damaged-json',
        jsonEncode({
          'storeName': 'Myer',
          'memberNumber': '222222',
          'barcodeNumber': '222222',
          'cardColor': 0xFF111111,
          'notes': '',
          'logoDomain': 'myer.com.au',
        }),
      ],
    );

    await tester.pumpWidget(LoyaltyWalletApp(cardStore: cardStore));
    await tester.pumpAndSettle();

    expect(find.byType(LoyaltyCardTile), findsOneWidget);
    expect(
      find.textContaining('1 damaged card record was skipped.'),
      findsOneWidget,
    );
  });

  testWidgets('failed note writes do not report success', (tester) async {
    final originalCard = jsonEncode({
      'storeName': 'Flybuys',
      'memberNumber': '123456789',
      'barcodeNumber': '123456789',
      'cardColor': 0xFF0055A6,
      'notes': '',
      'logoDomain': 'flybuys.com.au',
    });
    // Writes fail from the start. Loading a card saved before IDs existed
    // tries to write its new ID back, and that failure must change nothing.
    final cardStore = MemoryCardStore(cards: [originalCard], failWrites: true);

    await tester.pumpWidget(LoyaltyWalletApp(cardStore: cardStore));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LoyaltyCardTile));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add notes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Should not save');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    expect(cardStore.cards, [originalCard]);
    expect(
      find.text('Could not save changes. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Notes saved.'), findsNothing);
  });
}
