import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/card_order.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

LoyaltyCard _card(String id, String store, [String? number]) {
  return LoyaltyCard(id: id, storeName: store, memberNumber: number ?? id);
}

List<String> _names(List<LoyaltyCard> cards) {
  return cards.map((card) => card.storeName).toList();
}

void main() {
  group('sortedAlphabetically', () {
    test('orders by store name and ignores capital letters', () {
      final sorted = sortedAlphabetically([
        _card('1', 'zeta'),
        _card('2', 'Alpha'),
        _card('3', 'beta'),
        _card('4', 'Coles'),
      ]);

      expect(_names(sorted), ['Alpha', 'beta', 'Coles', 'zeta']);
    });

    test('cards for the same store are ordered by card number', () {
      final sorted = sortedAlphabetically([
        _card('1', 'Coles', '900'),
        _card('2', 'Coles', '100'),
      ]);

      expect(sorted.map((card) => card.memberNumber), ['100', '900']);
    });

    test('does not change the list it was given', () {
      final cards = [_card('1', 'Zed'), _card('2', 'Alpha')];

      sortedAlphabetically(cards);

      expect(_names(cards), ['Zed', 'Alpha']);
    });
  });

  group('orderForHome', () {
    final cards = [
      _card('z', 'Zed'),
      _card('a', 'Alpha'),
      _card('m', 'Mid'),
      _card('b', 'Beta'),
    ];

    test('with no favourites it is A to Z', () {
      expect(_names(orderForHome(cards, [])), ['Alpha', 'Beta', 'Mid', 'Zed']);
    });

    test('favourites come first, in the order they were pinned', () {
      expect(_names(orderForHome(cards, ['z', 'b'])), [
        'Zed',
        'Beta',
        'Alpha',
        'Mid',
      ]);
    });

    test('a pinned card is not listed twice', () {
      expect(orderForHome(cards, ['z']), hasLength(4));
    });

    test('an ID with no card is ignored', () {
      expect(_names(orderForHome(cards, ['gone', 'z'])), [
        'Zed',
        'Alpha',
        'Beta',
        'Mid',
      ]);
    });

    test('no more than two are pinned even if more are saved', () {
      expect(_names(orderForHome(cards, ['z', 'm', 'b'])), [
        'Zed',
        'Mid',
        'Alpha',
        'Beta',
      ]);
    });

    test('the same ID saved twice counts once', () {
      expect(activeFavourites(cards, ['z', 'z', 'a']), ['z', 'a']);
    });
  });

  group('toggleFavourite', () {
    final cards = [
      _card('a', 'Alpha'),
      _card('b', 'Beta'),
      _card('c', 'Coles'),
    ];

    test('pins a card', () {
      final change = toggleFavourite(cards: cards, ids: [], cardId: 'a');

      expect(change.ids, ['a']);
      expect(change.isFavourite, isTrue);
      expect(change.blocked, isFalse);
    });

    test('pins a second card', () {
      final change = toggleFavourite(cards: cards, ids: ['a'], cardId: 'b');

      expect(change.ids, ['a', 'b']);
    });

    test('a third card is refused and nothing changes', () {
      final change = toggleFavourite(
        cards: cards,
        ids: ['a', 'b'],
        cardId: 'c',
      );

      expect(change.blocked, isTrue);
      expect(change.isFavourite, isFalse);
      expect(change.ids, ['a', 'b']);
    });

    test('unpins a pinned card', () {
      final change = toggleFavourite(
        cards: cards,
        ids: ['a', 'b'],
        cardId: 'a',
      );

      expect(change.ids, ['b']);
      expect(change.isFavourite, isFalse);
      expect(change.blocked, isFalse);
    });

    test('a deleted card does not use up a place', () {
      final change = toggleFavourite(
        cards: cards,
        ids: ['gone', 'a'],
        cardId: 'b',
      );

      expect(change.blocked, isFalse);
      expect(change.ids, ['a', 'b']);
    });
  });

  group('favourites are remembered', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('they are saved and read back', () async {
      final store = SharedPreferencesSettingsStore();

      await store.write(const AppSettings(favouriteCardIds: ['a', 'b']));

      expect((await store.read()).favouriteCardIds, ['a', 'b']);
    });

    test('there are none to start with', () async {
      expect(
        (await SharedPreferencesSettingsStore().read()).favouriteCardIds,
        isEmpty,
      );
    });

    test('changing another setting keeps them', () {
      const settings = AppSettings(favouriteCardIds: ['a']);

      expect(settings.copyWith(fullBrightness: false).favouriteCardIds, ['a']);
    });
  });

  group('on the home screen', () {
    final cards = [
      _card('z', 'Zzz Store'),
      _card('a', 'Aaa Store'),
      _card('m', 'Mmm Store'),
    ];

    Future<MemorySettingsStore> open(
      WidgetTester tester, {
      List<String> favourites = const [],
    }) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final settings = MemorySettingsStore(
        current: AppSettings(favouriteCardIds: favourites),
      );

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: MemoryCardStore(
            cards: [for (final card in cards) jsonEncode(card.toJson())],
          ),
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: settings,
        ),
      );
      await tester.pumpAndSettle();

      return settings;
    }

    List<String> tileNames(WidgetTester tester) {
      return tester
          .widgetList<LoyaltyCardTile>(find.byType(LoyaltyCardTile))
          .map((tile) => tile.card.storeName)
          .toList();
    }

    testWidgets('cards are listed from A to Z', (tester) async {
      await open(tester);

      expect(tileNames(tester), ['Aaa Store', 'Mmm Store', 'Zzz Store']);
    });

    testWidgets('pinned cards are shown first', (tester) async {
      await open(tester, favourites: ['m', 'z']);

      expect(tileNames(tester), ['Mmm Store', 'Zzz Store', 'Aaa Store']);
    });

    testWidgets('tapping the star pins a card and remembers it', (
      tester,
    ) async {
      final settings = await open(tester);

      await tester.tap(find.byKey(const Key('favourite-z')));
      await tester.pumpAndSettle();

      expect(tileNames(tester), ['Zzz Store', 'Aaa Store', 'Mmm Store']);
      expect(settings.lastSaved!.favouriteCardIds, ['z']);
    });

    testWidgets('a third favourite is refused with a message', (tester) async {
      final settings = await open(tester, favourites: ['m', 'z']);

      await tester.tap(find.byKey(const Key('favourite-a')));
      await tester.pumpAndSettle();

      expect(
        find.text('You can pin up to 2 favourite cards. Remove one first.'),
        findsOneWidget,
      );
      expect(tileNames(tester), ['Mmm Store', 'Zzz Store', 'Aaa Store']);
      expect(settings.lastSaved, isNull);
    });

    testWidgets('tapping a pinned star unpins the card', (tester) async {
      final settings = await open(tester, favourites: ['m', 'z']);

      await tester.tap(find.byKey(const Key('favourite-z')));
      await tester.pumpAndSettle();

      expect(tileNames(tester), ['Mmm Store', 'Aaa Store', 'Zzz Store']);
      expect(settings.lastSaved!.favouriteCardIds, ['m']);
    });

    testWidgets('favourites have their own heading above My Cards', (
      tester,
    ) async {
      await open(tester, favourites: ['m']);

      final favourites = tester.getTopLeft(
        find.byKey(const Key('favourites-heading')),
      );
      final myCards = tester.getTopLeft(
        find.byKey(const Key('my-cards-heading')),
      );
      final pinned = tester.getTopLeft(find.byType(LoyaltyCardTile).first);
      final other = tester.getTopLeft(find.byType(LoyaltyCardTile).at(1));

      expect(find.text('Favourites'), findsOneWidget);
      expect(find.text('My Cards'), findsOneWidget);
      expect(favourites.dy, lessThan(pinned.dy));
      expect(pinned.dy, lessThan(myCards.dy));
      expect(myCards.dy, lessThan(other.dy));
      expect(tileNames(tester), ['Mmm Store', 'Aaa Store', 'Zzz Store']);
    });

    testWidgets('the Favourites heading shows how many are pinned', (
      tester,
    ) async {
      await open(tester, favourites: ['m']);

      expect(find.text('(1/2)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('favourite-z')));
      await tester.pumpAndSettle();

      expect(find.text('(2/2)'), findsOneWidget);
      expect(find.text('(1/2)'), findsNothing);
    });

    testWidgets('with no favourites there is only My Cards', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('favourites-heading')), findsNothing);
      expect(find.text('My Cards'), findsOneWidget);
    });

    testWidgets('pinning every card leaves out an empty My Cards', (
      tester,
    ) async {
      final three = MemoryCardStore(
        cards: [
          for (final card in [cards[0], cards[1]]) jsonEncode(card.toJson()),
        ],
      );

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: three,
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: MemorySettingsStore(
            current: const AppSettings(favouriteCardIds: ['z', 'a']),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('favourites-heading')), findsOneWidget);
      expect(find.byKey(const Key('my-cards-heading')), findsNothing);
    });

    testWidgets('a search shows one My Cards list with no Favourites', (
      tester,
    ) async {
      await open(tester, favourites: ['z']);

      await tester.enterText(find.byType(TextField).first, 'store');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('favourites-heading')), findsNothing);
      expect(find.text('My Cards'), findsOneWidget);
    });

    testWidgets('a search lists its matches from A to Z only', (tester) async {
      await open(tester, favourites: ['z']);

      await tester.enterText(find.byType(TextField).first, 'store');
      await tester.pumpAndSettle();

      expect(tileNames(tester), ['Aaa Store', 'Mmm Store', 'Zzz Store']);
    });

    testWidgets('the Manage list can pin and unpin a card', (tester) async {
      await open(tester);

      await tester.tap(find.byType(LoyaltyCardTile).last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add to favourites'));
      await tester.tap(find.text('Add to favourites'));
      await tester.pumpAndSettle();

      expect(find.text('Remove from favourites'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(tileNames(tester), ['Zzz Store', 'Aaa Store', 'Mmm Store']);
    });
  });
}
