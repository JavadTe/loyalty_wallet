import 'package:material_ui/material_ui.dart';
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

  testWidgets('asks for a logo only when a key is saved', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandLogo(
            storeName: 'Flybuys',
            logoDomain: 'flybuys.com.au',
            logoKey: 'pk_test_value',
            width: 150,
            height: 90,
            fontSize: 24,
            showMonogram: true,
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final url = Uri.parse((image.image as NetworkImage).url);

    expect(url.host, 'img.logo.dev');
    expect(url.path, '/flybuys.com.au');
    expect(url.queryParameters['token'], 'pk_test_value');
    expect(url.queryParameters['fallback'], '404');

    // The initials stay in place while the logo loads or if it is missing.
    expect(find.text('F'), findsOneWidget);
  });

  testWidgets(
    'keeps the initials and does not fail when the logo cannot load',
    (tester) async {
      // Tests answer every web request with an error, like a missing logo,
      // a bad key or no connection.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StoreLogoCircle(
              storeName: 'Flybuys',
              logoDomain: 'flybuys.com.au',
              logoKey: 'pk_test_value',
              size: 60,
              fontSize: 20,
              textColor: Colors.black,
            ),
          ),
        ),
      );

      // Give the failed request time to finish, then redraw.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('F'), findsOneWidget);
    },
  );

  test('logoUrl never builds an address from a secret key or bad domain', () {
    expect(logoUrl(logoDomain: 'flybuys.com.au', logoKey: null), isNull);
    expect(logoUrl(logoDomain: 'flybuys.com.au', logoKey: '  '), isNull);
    expect(logoUrl(logoDomain: '', logoKey: 'pk_x'), isNull);
    expect(logoUrl(logoDomain: 'flybuys.com.au', logoKey: 'sk_secret'), isNull);
    expect(logoUrl(logoDomain: 'a.com/../x?y=1', logoKey: 'pk_x'), isNull);
    expect(logoUrl(logoDomain: 'Flybuys.com.au', logoKey: 'pk_x'), isNotNull);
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
