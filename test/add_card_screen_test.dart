import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

void main() {
  group('AddCardScreen', () {
    testWidgets('shows Add Card title when adding a new card', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      expect(find.text('Add Card'), findsOneWidget);
      expect(find.text('Store name'), findsOneWidget);
      expect(find.text('Save Card'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);

      // The app now has 2 input fields:
      // 1. Store name
      // 2. Member/card number
      expect(find.byType(TextField), findsNWidgets(2));
    });

    testWidgets('shows validation message if store name is empty', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      await tester.tap(find.text('Save Card'));
      await tester.pump();

      expect(find.text('Please enter a store name.'), findsOneWidget);
    });

    testWidgets('shows Edit Card title when editing existing card', (
      tester,
    ) async {
      final existingCard = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        barcodeNumber: '123456',
        cardColor: 0xFF0288D1,
        notes: 'Test note',
      );

      await tester.pumpWidget(
        MaterialApp(home: AddCardScreen(existingCard: existingCard)),
      );

      expect(find.text('Edit Card'), findsOneWidget);
      expect(find.text('Update Card'), findsOneWidget);

      final textFields = find.byType(TextField);

      expect(textFields, findsNWidgets(2));

      final storeNameField = tester.widget<TextField>(textFields.at(0));
      final memberNumberField = tester.widget<TextField>(textFields.at(1));

      expect(storeNameField.controller?.text, 'Flybuys');
      expect(memberNumberField.controller?.text, '123456');
    });

    testWidgets('returns card data when Save Card is tapped', (tester) async {
      Map<String, dynamic>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await Navigator.push<Map<String, dynamic>>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddCardScreen(),
                        ),
                      );
                    },
                    child: const Text('Open Add Card'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open Add Card'));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);

      expect(textFields, findsNWidgets(2));

      await tester.enterText(textFields.at(0), 'Flybuys');
      await tester.enterText(textFields.at(1), '123456');

      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['storeName'], 'Flybuys');
      expect(result!['memberNumber'], '123456');

      // Barcode number should now match the member/card number.
      expect(result!['barcodeNumber'], '123456');
    });

    testWidgets('returns updated card data when Update Card is tapped', (
      tester,
    ) async {
      Map<String, dynamic>? result;

      final existingCard = LoyaltyCard(
        storeName: 'Myer',
        memberNumber: '333333',
        barcodeNumber: '333333',
        cardColor: 0xFF000000,
        notes: 'Existing note',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await Navigator.push<Map<String, dynamic>>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AddCardScreen(existingCard: existingCard),
                        ),
                      );
                    },
                    child: const Text('Open Edit Card'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open Edit Card'));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);

      expect(textFields, findsNWidgets(2));

      await tester.enterText(textFields.at(0), 'IKEA');
      await tester.enterText(textFields.at(1), '444444');

      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['storeName'], 'IKEA');
      expect(result!['memberNumber'], '444444');
      expect(result!['barcodeNumber'], '444444');
    });
  });
}
