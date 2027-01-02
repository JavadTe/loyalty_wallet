import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_storage.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

/// Counts how many times the cards are written.
class _CountingCardStore extends MemoryCardStore {
  int writeCount = 0;

  _CountingCardStore({super.cards});

  @override
  Future<void> writeCardStrings(List<String> cards) {
    writeCount++;
    return super.writeCardStrings(cards);
  }
}

Map<String, dynamic> _record(CardStore store, int index) {
  final strings = (store as MemoryCardStore).cards;

  return jsonDecode(strings[index]) as Map<String, dynamic>;
}

String _oldRecord(String store, String number) {
  return jsonEncode({
    'storeName': store,
    'memberNumber': number,
    'barcodeNumber': number,
    'cardColor': 0xFF0055A6,
    'notes': '',
    'logoDomain': '',
  });
}

String _currentRecord(String id, String store, String number) {
  return jsonEncode(
    LoyaltyCard(id: id, storeName: store, memberNumber: number).toJson(),
  );
}

Future<void> _openApp(WidgetTester tester, CardStore store) async {
  await tester.pumpWidget(
    LoyaltyWalletApp(
      cardStore: store,
      apiCredentialStore: MemoryApiCredentialStore(),
      settingsStore: MemorySettingsStore(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollToManage(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -600));
  await tester.pumpAndSettle();
}

void main() {
  group('cards saved before IDs existed', () {
    testWidgets('get an ID and a format version, saved to storage', (
      tester,
    ) async {
      final store = MemoryCardStore(
        cards: [_oldRecord('Flybuys', '111111'), _oldRecord('Myer', '222222')],
      );

      await _openApp(tester, store);

      expect(find.byType(LoyaltyCardTile), findsNWidgets(2));

      final first = _record(store, 0);
      final second = _record(store, 1);

      expect(first['id'], isA<String>());
      expect((first['id'] as String), hasLength(32));
      expect(first['formatVersion'], LoyaltyCard.formatVersion);
      expect(second['id'], isNot(first['id']));
      // Nothing else is lost.
      expect(first['storeName'], 'Flybuys');
      expect(first['memberNumber'], '111111');
      expect(second['storeName'], 'Myer');
      expect(second['memberNumber'], '222222');
    });

    testWidgets('keep the same ID after the app is restarted', (tester) async {
      final store = MemoryCardStore(cards: [_oldRecord('Flybuys', '111111')]);

      await _openApp(tester, store);
      final idAfterFirstStart = _record(store, 0)['id'];

      await tester.pumpWidget(const SizedBox());
      await _openApp(tester, store);

      expect(_record(store, 0)['id'], idAfterFirstStart);
    });

    testWidgets('still show when the new ID cannot be saved', (tester) async {
      final original = _oldRecord('Flybuys', '111111');
      final store = MemoryCardStore(cards: [original], failWrites: true);

      await _openApp(tester, store);

      expect(find.byType(LoyaltyCardTile), findsOneWidget);
      expect(store.cards, [original]);
    });

    testWidgets('a damaged record is kept untouched during the update', (
      tester,
    ) async {
      const damaged = 'this is not valid card json';
      final store = MemoryCardStore(
        cards: [_oldRecord('Flybuys', '111111'), damaged],
      );

      await _openApp(tester, store);

      expect(store.cards, hasLength(2));
      expect(store.cards, contains(damaged));
      expect(_record(store, 0)['id'], isA<String>());
    });
  });

  group('cards that are already up to date', () {
    testWidgets('are not written again when the app starts', (tester) async {
      final store = _CountingCardStore(
        cards: [_currentRecord('id-one', 'Flybuys', '111111')],
      );

      await _openApp(tester, store);

      expect(find.byType(LoyaltyCardTile), findsOneWidget);
      expect(store.writeCount, 0);
    });

    testWidgets('keep the ID they already have', (tester) async {
      final store = MemoryCardStore(
        cards: [_currentRecord('id-one', 'Flybuys', '111111')],
      );

      await _openApp(tester, store);
      await tester.tap(find.byType(LoyaltyCardTile));
      await tester.pumpAndSettle();
      await _scrollToManage(tester);
      await tester.tap(find.text('Add notes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'A note');
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();

      final saved = _record(store, 0);

      expect(saved['id'], 'id-one');
      expect(saved['notes'], 'A note');
    });
  });

  group('IDs when cards change', () {
    testWidgets('editing a card keeps its ID', (tester) async {
      final store = MemoryCardStore(
        cards: [_currentRecord('id-one', 'Flybuys', '111111')],
      );

      await _openApp(tester, store);
      await tester.tap(find.byType(LoyaltyCardTile));
      await tester.pumpAndSettle();
      await _scrollToManage(tester);
      await tester.tap(find.text('Edit card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '987654321');
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      final saved = _record(store, 0);

      expect(saved['memberNumber'], '987654321');
      expect(saved['id'], 'id-one');
    });

    testWidgets('a new card gets its own ID', (tester) async {
      final store = MemoryCardStore(
        cards: [_currentRecord('id-one', 'Flybuys', '111111')],
      );

      await _openApp(tester, store);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Random Shop');
      await tester.enterText(find.byType(TextField).at(1), '555555');
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(store.cards, hasLength(2));

      final added = _record(store, 1);

      expect(added['memberNumber'], '555555');
      expect(added['id'], hasLength(32));
      expect(added['id'], isNot('id-one'));
      expect(_record(store, 0)['id'], 'id-one');
    });
  });

  group('cards from a newer version of the app', () {
    testWidgets('are kept untouched and not shown', (tester) async {
      final newer = jsonEncode({
        'formatVersion': LoyaltyCard.formatVersion + 1,
        'id': 'future-id',
        'storeName': 'Flybuys',
        'memberNumber': '111111',
      });
      final store = _CountingCardStore(cards: [newer]);

      await _openApp(tester, store);

      expect(find.byType(LoyaltyCardTile), findsNothing);
      expect(find.textContaining('damaged card record'), findsOneWidget);
      expect(store.writeCount, 0);
      expect(store.cards, [newer]);
    });
  });
}
