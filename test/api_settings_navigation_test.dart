import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';

void main() {
  testWidgets('opens Personal API settings from the home screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(),
        apiCredentialStore: MemoryApiCredentialStore(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Personal API settings'));
    await tester.pumpAndSettle();

    expect(find.text('Personal API'), findsOneWidget);
    expect(find.text('No API key is saved.'), findsOneWidget);
  });

  testWidgets('does not offer Personal API settings on desktop', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });

    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(),
        apiCredentialStore: MemoryApiCredentialStore(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Personal API settings'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
