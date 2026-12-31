import 'dart:convert';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/card_detail_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Opens the add or edit screen and returns what it gives back.
class _Opener {
  Map<String, dynamic>? result;
}

Future<_Opener> _openAddScreen(
  WidgetTester tester, {
  LoyaltyCard? existingCard,
}) async {
  final opener = _Opener();

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                opener.result = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddCardScreen(existingCard: existingCard),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();

  return opener;
}

Future<void> _save(WidgetTester tester, String buttonText) async {
  await tester.scrollUntilVisible(
    find.text(buttonText),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text(buttonText));
  await tester.pumpAndSettle();
}

Future<void> _showDetail(WidgetTester tester, LoyaltyCard card) async {
  _tallScreen(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: CardDetailScreen(
        card: card,
        onCardChanged: (previous, updated) async => null,
        onDelete: (card) async => null,
        fullBrightness: false,
        keepAwake: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _captureClipboard(WidgetTester tester, List<String> copied) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });
}

void main() {
  group('add and edit screen', () {
    testWidgets('labels the barcode number "Card number"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      expect(find.text('Card number'), findsOneWidget);
      expect(find.text('Member number (optional)'), findsOneWidget);
      expect(find.text('This number is used as the barcode.'), findsOneWidget);
    });

    testWidgets('a card can be saved without a member number', (tester) async {
      final opener = await _openAddScreen(tester);

      await tester.enterText(find.byType(TextField).at(0), 'Flybuys');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await _save(tester, 'Save Card');

      expect(opener.result!['memberNumber'], '123456');
      expect(opener.result!['memberId'], '');
    });

    testWidgets('a member number is returned next to the card number', (
      tester,
    ) async {
      final opener = await _openAddScreen(tester);

      await tester.enterText(find.byType(TextField).at(0), 'Flybuys');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.enterText(
        find.byKey(const Key('member-number-field')),
        ' M-77 ',
      );
      await _save(tester, 'Save Card');

      expect(opener.result!['memberNumber'], '123456');
      expect(opener.result!['memberId'], 'M-77');
    });

    testWidgets('the card number is still required', (tester) async {
      final opener = await _openAddScreen(tester);

      await tester.enterText(find.byType(TextField).at(0), 'Flybuys');
      await tester.enterText(
        find.byKey(const Key('member-number-field')),
        'M-77',
      );
      await _save(tester, 'Save Card');

      expect(opener.result, isNull);
      expect(find.text('Please enter a card number.'), findsOneWidget);
    });

    testWidgets('editing shows the saved member number and keeps the ID', (
      tester,
    ) async {
      final card = LoyaltyCard(
        id: 'id-one',
        storeName: 'Flybuys',
        memberNumber: '123456',
        memberId: 'M-77',
      );
      final opener = await _openAddScreen(tester, existingCard: card);

      final field = tester.widget<TextField>(
        find.byKey(const Key('member-number-field')),
      );
      expect(field.controller?.text, 'M-77');

      await _save(tester, 'Update Card');

      expect(opener.result!['id'], 'id-one');
      expect(opener.result!['memberId'], 'M-77');
    });

    testWidgets('the member number can be cleared when editing', (
      tester,
    ) async {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        memberId: 'M-77',
      );
      final opener = await _openAddScreen(tester, existingCard: card);

      await tester.enterText(find.byKey(const Key('member-number-field')), '');
      await _save(tester, 'Update Card');

      expect(opener.result!['memberId'], '');
    });
  });

  group('card screen', () {
    testWidgets('shows the member number under the barcode', (tester) async {
      await _showDetail(
        tester,
        LoyaltyCard(
          storeName: 'Flybuys',
          memberNumber: '123456',
          memberId: 'M-77',
        ),
      );

      expect(find.text('Member number'), findsOneWidget);
      expect(find.byKey(const Key('member-number-text')), findsOneWidget);
      expect(find.text('M-77'), findsOneWidget);
      expect(find.text('Copy member number'), findsOneWidget);
      expect(find.text('Copy card number'), findsOneWidget);
    });

    testWidgets('the barcode is drawn from the card number', (tester) async {
      await _showDetail(
        tester,
        LoyaltyCard(
          storeName: 'Flybuys',
          memberNumber: '123456',
          memberId: 'M-77',
        ),
      );

      // The barcode widget keeps its data as bytes.
      expect(
        utf8.decode(
          tester.widget<BarcodeWidget>(find.byType(BarcodeWidget)).data,
        ),
        '123456',
      );
    });

    testWidgets('shows nothing extra when there is no member number', (
      tester,
    ) async {
      await _showDetail(
        tester,
        LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456'),
      );

      expect(find.text('Member number'), findsNothing);
      expect(find.text('Copy member number'), findsNothing);
      expect(find.text('Copy card number'), findsOneWidget);
    });

    testWidgets('each Copy button copies its own number', (tester) async {
      final copied = <String>[];
      _captureClipboard(tester, copied);
      await _showDetail(
        tester,
        LoyaltyCard(
          storeName: 'Flybuys',
          memberNumber: '123456',
          memberId: 'M-77',
        ),
      );

      await tester.tap(find.text('Copy member number'));
      await tester.pumpAndSettle();

      expect(copied, ['M-77']);
      expect(find.text('Member number copied.'), findsOneWidget);

      // Let the first message go away so the next one can show.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Copy card number'));
      await tester.pumpAndSettle();

      expect(copied, ['M-77', '123456']);
      expect(find.text('Card number copied.'), findsOneWidget);
    });
  });

  group('in the app', () {
    Future<MemoryCardStore> openWithCard(
      WidgetTester tester,
      LoyaltyCard card,
    ) async {
      final store = MemoryCardStore(cards: [jsonEncode(card.toJson())]);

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

    testWidgets('search finds a card by its member number', (tester) async {
      await openWithCard(
        tester,
        LoyaltyCard(
          storeName: 'Random Shop',
          memberNumber: '123456',
          memberId: 'ZZ-999',
        ),
      );

      await tester.enterText(find.byType(TextField), 'zz-999');
      await tester.pump();
      expect(find.byType(LoyaltyCardTile), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'no-match');
      await tester.pump();
      expect(find.byType(LoyaltyCardTile), findsNothing);
    });

    testWidgets('a member number added when editing is saved', (tester) async {
      final store = await openWithCard(
        tester,
        LoyaltyCard(
          id: 'id-one',
          storeName: 'Random Shop',
          memberNumber: '123456',
        ),
      );

      await tester.tap(find.byType(LoyaltyCardTile));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit card'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('member-number-field')),
        'M-77',
      );
      await _save(tester, 'Update Card');

      final saved = jsonDecode(store.cards.single) as Map<String, dynamic>;

      expect(saved['memberNumber'], '123456');
      expect(saved['memberId'], 'M-77');
      expect(saved['id'], 'id-one');
    });

    testWidgets('adding notes keeps the member number', (tester) async {
      final store = await openWithCard(
        tester,
        LoyaltyCard(
          id: 'id-one',
          storeName: 'Random Shop',
          memberNumber: '123456',
          memberId: 'M-77',
        ),
      );

      await tester.tap(find.byType(LoyaltyCardTile));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add notes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'A note');
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();

      final saved = jsonDecode(store.cards.single) as Map<String, dynamic>;

      expect(saved['memberId'], 'M-77');
      expect(saved['notes'], 'A note');
      expect(saved['id'], 'id-one');
    });

    testWidgets('a card number that already exists is refused', (tester) async {
      final store = MemoryCardStore(
        cards: [
          jsonEncode(
            LoyaltyCard(
              storeName: 'Random Shop',
              memberNumber: '123456',
            ).toJson(),
          ),
        ],
      );

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: store,
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: MemorySettingsStore(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Other Shop');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      // The same value as a member number does not count as a duplicate.
      await tester.enterText(
        find.byKey(const Key('member-number-field')),
        'M-77',
      );
      await _save(tester, 'Save Card');

      expect(find.text('This card number already exists.'), findsOneWidget);
      expect(store.cards, hasLength(1));
    });
  });
}
