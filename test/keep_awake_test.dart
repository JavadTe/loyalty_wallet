import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_detail_screen.dart';
import 'package:loyalty_wallet/keep_awake.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

class FakeScreenKeeper implements ScreenKeeper {
  int keepOnCalls = 0;
  int releaseCalls = 0;

  @override
  Future<void> keepOn() async => keepOnCalls++;

  @override
  Future<void> release() async => releaseCalls++;
}

void main() {
  Future<void> openCard(
    WidgetTester tester,
    FakeScreenKeeper keeper, {
    bool keepAwake = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CardDetailScreen(
          card: LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456'),
          onCardChanged: (previous, updated) async => null,
          onDelete: (card) async => null,
          fullBrightness: false,
          keepAwake: keepAwake,
          screenKeeper: keeper,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the screen is kept awake while a card is open', (tester) async {
    final keeper = FakeScreenKeeper();

    await openCard(tester, keeper);

    expect(keeper.keepOnCalls, 1);
    expect(keeper.releaseCalls, 0);
  });

  testWidgets('the screen can sleep again when the card is closed', (
    tester,
  ) async {
    final keeper = FakeScreenKeeper();
    await openCard(tester, keeper);

    await tester.pumpWidget(const SizedBox());

    expect(keeper.releaseCalls, 1);
  });

  testWidgets('nothing happens when keep awake is switched off', (
    tester,
  ) async {
    final keeper = FakeScreenKeeper();

    await openCard(tester, keeper, keepAwake: false);
    await tester.pumpWidget(const SizedBox());

    expect(keeper.keepOnCalls, 0);
    expect(keeper.releaseCalls, 0);
  });

  testWidgets('a phone that cannot keep the screen on does not stop the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CardDetailScreen(
          card: LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456'),
          onCardChanged: (previous, updated) async => null,
          onDelete: (card) async => null,
          fullBrightness: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flybuys'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());

    expect(tester.takeException(), isNull);
  });
}
