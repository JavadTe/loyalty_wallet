import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/brand_logo.dart';

void main() {
  testWidgets('renders a local text logo without making a network request', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandLogo(
            storeName: 'Flybuys',
            logoDomain: 'flybuys.com.au',
            width: 120,
            height: 60,
            fontSize: 20,
          ),
        ),
      ),
    );

    expect(find.text('FLYBUYS'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('shows initials above the name when the monogram is on', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandLogo(
            storeName: 'Big W',
            width: 150,
            height: 90,
            fontSize: 24,
            showMonogram: true,
          ),
        ),
      ),
    );

    expect(find.text('BW'), findsOneWidget);
    expect(find.text('BIG W'), findsOneWidget);
  });

  test('cardInitials uses the first letters of up to two words', () {
    expect(cardInitials('Flybuys'), 'F');
    expect(cardInitials('Everyday Rewards'), 'ER');
    expect(cardInitials('  big   w  '), 'BW');
    expect(cardInitials('The Good Guys'), 'TG');
    expect(cardInitials('7-Eleven'), '7E');
    expect(cardInitials('   '), '?');
    expect(cardInitials('!!!'), '?');
  });
}
