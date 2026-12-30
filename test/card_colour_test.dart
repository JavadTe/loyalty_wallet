import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

const _blue = 0xFF1565C0;

class _Opener {
  Map<String, dynamic>? result;
}

Future<_Opener> _open(WidgetTester tester, {LoyaltyCard? existingCard}) async {
  final opener = _Opener();

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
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
  );

  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();

  return opener;
}

void main() {
  group('card colour choice', () {
    testWidgets('a new card uses the automatic colour by default', (
      tester,
    ) async {
      final opener = await _open(tester);

      await tester.enterText(find.byType(TextField).at(0), 'Flybuys');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(opener.result!.containsKey('customColor'), isTrue);
      expect(opener.result!['customColor'], isNull);
    });

    testWidgets('choosing a swatch is returned with the card', (tester) async {
      final opener = await _open(tester);

      await tester.enterText(find.byType(TextField).at(0), 'Flybuys');
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.tap(find.byKey(const Key('card-colour-$_blue')));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(opener.result!['customColor'], _blue);
    });

    testWidgets('an edited card keeps its colour and Auto clears it', (
      tester,
    ) async {
      final card = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeNumber: '123456',
        cardColor: 0xFF222222,
        customColor: _blue,
      );

      final kept = await _open(tester, existingCard: card);
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();
      expect(kept.result!['customColor'], _blue);

      final cleared = await _open(tester, existingCard: card);
      await tester.tap(find.byKey(const Key('card-colour-auto')));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();
      expect(cleared.result!['customColor'], isNull);
    });
  });
}
