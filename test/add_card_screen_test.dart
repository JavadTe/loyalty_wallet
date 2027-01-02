import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/add_card_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

/// A tall test screen, so every field on the add and edit screen is built.
/// The list builds only the fields near the visible area.
void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('AddCardScreen', () {
    testWidgets('shows Add Card title when adding a new card', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      expect(find.text('Add Card'), findsOneWidget);
      expect(find.text('Store name'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);

      // The screen has 4 input fields:
      // 1. Store name
      // 2. Card number
      // 3. Member number (optional)
      // 4. Website (optional)
      expect(find.byType(TextField), findsNWidgets(4));

      // The button is at the bottom, so the screen scrolls to reach it.
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Save Card'), findsOneWidget);
    });

    testWidgets('shows validation message if store name is empty', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pump();

      expect(find.text('Please enter a store name.'), findsOneWidget);
    });

    testWidgets('shows Edit Card title when editing existing card', (
      tester,
    ) async {
      _tallScreen(tester);
      final existingCard = LoyaltyCard(
        storeName: 'Flybuys',
        memberNumber: '123456',
        notes: 'Test note',
      );

      await tester.pumpWidget(
        MaterialApp(home: AddCardScreen(existingCard: existingCard)),
      );

      expect(find.text('Edit Card'), findsOneWidget);

      final textFields = find.byType(TextField);

      expect(textFields, findsNWidgets(4));

      final storeNameField = tester.widget<TextField>(textFields.at(0));
      final memberNumberField = tester.widget<TextField>(textFields.at(1));

      expect(storeNameField.controller?.text, 'Flybuys');
      expect(memberNumberField.controller?.text, '123456');

      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Update Card'), findsOneWidget);
    });

    testWidgets('returns card data when Save Card is tapped', (tester) async {
      _tallScreen(tester);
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

      expect(textFields, findsNWidgets(4));

      await tester.enterText(textFields.at(0), 'Flybuys');
      await tester.enterText(textFields.at(1), '123456');

      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['storeName'], 'Flybuys');
      expect(result!['memberNumber'], '123456');

      // The saved data no longer carries a separate barcode number.
      expect(result!.containsKey('barcodeNumber'), isFalse);
    });

    testWidgets('returns updated card data when Update Card is tapped', (
      tester,
    ) async {
      _tallScreen(tester);
      Map<String, dynamic>? result;

      final existingCard = LoyaltyCard(
        storeName: 'Myer',
        memberNumber: '333333',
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

      expect(textFields, findsNWidgets(4));

      await tester.enterText(textFields.at(0), 'IKEA');
      await tester.enterText(textFields.at(1), '444444');

      await tester.scrollUntilVisible(
        find.text('Update Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Update Card'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['storeName'], 'IKEA');
      expect(result!['memberNumber'], '444444');
    });
  });

  group('AddCardScreen website', () {
    Future<Map<String, dynamic>?> addCard(
      WidgetTester tester, {
      required String store,
      String website = '',
    }) async {
      _tallScreen(tester);
      Map<String, dynamic>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await Navigator.push<Map<String, dynamic>>(
                      context,
                      MaterialPageRoute(builder: (_) => const AddCardScreen()),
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

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), store);
      await tester.enterText(fields.at(1), '123456');
      if (website.isNotEmpty) {
        await tester.enterText(fields.at(3), website);
      }
      await tester.scrollUntilVisible(
        find.text('Save Card'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      return result;
    }

    testWidgets('has an optional website field', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(const MaterialApp(home: AddCardScreen()));

      expect(find.text('Website (optional)'), findsOneWidget);
    });

    testWidgets('saves a typed website as a clean address', (tester) async {
      final result = await addCard(
        tester,
        store: 'My Local Shop',
        website: 'https://www.MyLocalShop.com.au/rewards',
      );

      expect(result!['logoDomain'], 'mylocalshop.com.au');
    });

    testWidgets('a typed website wins over the store list address', (
      tester,
    ) async {
      final result = await addCard(
        tester,
        store: 'Flybuys',
        website: 'coles.com.au',
      );

      expect(result!['logoDomain'], 'coles.com.au');
    });

    testWidgets('a known store gets its address when no website is typed', (
      tester,
    ) async {
      final result = await addCard(tester, store: 'Kitchen Warehouse');

      expect(result!['logoDomain'], 'kitchenwarehouse.com.au');
    });

    testWidgets('an unknown store with no website has no address', (
      tester,
    ) async {
      final result = await addCard(tester, store: 'Random Shop');

      expect(result!['logoDomain'], '');
    });

    testWidgets('does not save when the website is not a web address', (
      tester,
    ) async {
      final result = await addCard(
        tester,
        store: 'Random Shop',
        website: 'not a website',
      );

      expect(result, isNull);
      expect(
        find.text('Enter a website like kitchenwarehouse.com.au'),
        findsOneWidget,
      );
    });

    testWidgets('editing a card shows its saved website', (tester) async {
      _tallScreen(tester);
      final card = LoyaltyCard(
        storeName: 'Random Shop',
        memberNumber: '1',
        logoDomain: 'randomshop.com',
      );
      await tester.pumpWidget(
        MaterialApp(home: AddCardScreen(existingCard: card)),
      );

      final website = tester.widget<TextField>(find.byType(TextField).at(3));
      expect(website.controller?.text, 'randomshop.com');
    });
  });
}
