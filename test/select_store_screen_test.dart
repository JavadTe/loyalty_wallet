import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_palette.dart';
import 'package:loyalty_wallet/select_store_screen.dart';
import 'package:loyalty_wallet/store_brand.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SelectStoreScreen()));
    await tester.pumpAndSettle();
  }

  double headingTop(WidgetTester tester, String letter) {
    return tester.getTopLeft(find.byKey(ValueKey('section-$letter'))).dy;
  }

  testWidgets('letter headings can be read in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        home: const SelectStoreScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final heading = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('section-A')),
        matching: find.text('A'),
      ),
    );

    expect(heading.style?.color, AppPalette.dark.mutedText);
  });

  testWidgets('letter headings can be read in light mode', (tester) async {
    await pumpScreen(tester);

    final heading = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('section-A')),
        matching: find.text('A'),
      ),
    );

    expect(heading.style?.color, AppPalette.light.mutedText);
  });

  testWidgets('shows letter headings and the letter strip', (tester) async {
    await pumpScreen(tester);

    expect(find.byKey(const ValueKey('section-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('letter-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('letter-Z')), findsOneWidget);
    expect(find.byKey(const ValueKey('letter-#')), findsOneWidget);
  });

  testWidgets('lists the stores under A before the stores under B', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(headingTop(tester, 'A'), lessThan(headingTop(tester, 'B')));
    expect(headingTop(tester, 'B'), lessThan(headingTop(tester, 'K')));
  });

  testWidgets('tapping a letter scrolls to its heading', (tester) async {
    await pumpScreen(tester);

    expect(headingTop(tester, 'W'), greaterThan(600));
    expect(headingTop(tester, 'Z'), greaterThan(600));

    await tester.tap(find.byKey(const ValueKey('letter-W')));
    await tester.pumpAndSettle();

    // The end of the list cannot scroll further, so W stops near the bottom.
    expect(headingTop(tester, 'W'), lessThan(560));
  });

  testWidgets('tapping a letter with no stores jumps to the next letter', (
    tester,
  ) async {
    await pumpScreen(tester);

    // No store starts with X, so the list goes on to the next heading, Z.
    expect(find.byKey(const ValueKey('section-X')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('letter-X')));
    await tester.pumpAndSettle();

    expect(headingTop(tester, 'Z'), lessThan(560));
  });

  testWidgets('dragging down the strip moves between letters', (tester) async {
    await pumpScreen(tester);

    final start = tester.getCenter(find.byKey(const ValueKey('letter-C')));
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(
      tester.getCenter(find.byKey(const ValueKey('letter-M'))),
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(headingTop(tester, 'M'), lessThan(300));
  });

  testWidgets('searching shows matches only and hides the strip', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'kitchen');
    await tester.pumpAndSettle();

    expect(find.text('Kitchen Warehouse'), findsOneWidget);
    expect(find.text('Bunnings'), findsNothing);
    expect(find.byKey(const ValueKey('letter-A')), findsNothing);
  });

  testWidgets('says so when nothing matches', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'zzzzzzzzzz');
    await tester.pumpAndSettle();

    expect(find.textContaining('No stores match'), findsOneWidget);
  });

  testWidgets('choosing a store returns it', (tester) async {
    StoreBrand? chosen;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                chosen = await Navigator.push<StoreBrand>(
                  context,
                  MaterialPageRoute(builder: (_) => const SelectStoreScreen()),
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

    await tester.enterText(find.byType(TextField), 'kitchen');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kitchen Warehouse'));
    await tester.pumpAndSettle();

    expect(chosen?.name, 'Kitchen Warehouse');
    expect(chosen?.domain, 'kitchenwarehouse.com.au');
  });
}
