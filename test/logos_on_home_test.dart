import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_detail_screen.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';

void main() {
  final card = jsonEncode({
    'storeName': 'Flybuys',
    'memberNumber': '123456789',
    'barcodeNumber': '123456789',
    'cardColor': 0xFF0055A6,
    'notes': '',
    'logoDomain': 'flybuys.com.au',
  });

  testWidgets('cards show initials only when no key is saved', (tester) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoyaltyCardTile), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('cards ask for a logo when a key is saved', (tester) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(value: 'pk_test_value'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('the card screen shows the logo when a key is saved', (
    tester,
  ) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(value: 'pk_test_value'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LoyaltyCardTile));
    await tester.pumpAndSettle();

    expect(find.byType(CardDetailScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardDetailScreen),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the card screen has no logo when no key is saved', (
    tester,
  ) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LoyaltyCardTile));
    await tester.pumpAndSettle();

    expect(find.byType(CardDetailScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardDetailScreen),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
  });

  testWidgets('a secret key in storage is never used to ask for logos', (
    tester,
  ) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(value: 'sk_secret'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
  });

  testWidgets('logos appear on the home screen after a key is saved', (
    tester,
  ) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(cards: [card]),
        apiCredentialStore: MemoryApiCredentialStore(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.byTooltip('Personal API settings'));
    await tester.pumpAndSettle();

    // The real checker cannot reach logo.dev in a test, so the key is saved
    // through the "Save without checking" button.
    await tester.enterText(find.byType(TextField), 'pk_test_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save without checking'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(LoyaltyCardTile), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
