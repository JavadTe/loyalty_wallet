import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

void main() {
  Future<void> openApp(WidgetTester tester, SettingsStore settingsStore) async {
    await tester.pumpWidget(
      LoyaltyWalletApp(
        cardStore: MemoryCardStore(),
        apiCredentialStore: MemoryApiCredentialStore(),
        settingsStore: settingsStore,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the gear icon opens the Settings screen', (tester) async {
    await openApp(tester, MemorySettingsStore());

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Full brightness for barcodes'), findsOneWidget);
  });

  testWidgets('switching full brightness off is saved', (tester) async {
    final store = MemorySettingsStore();
    await openApp(tester, store);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.fullBrightness, isFalse);
  });

  testWidgets('a saved setting is shown when Settings opens', (tester) async {
    final store = MemorySettingsStore(
      current: const AppSettings(fullBrightness: false),
    );
    await openApp(tester, store);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  test('defaults are used when settings cannot be read or saved', () async {
    final controller = SettingsController(BrokenSettingsStore());

    await controller.load();
    expect(controller.settings.fullBrightness, isTrue);

    await controller.update(const AppSettings(fullBrightness: false));
    expect(controller.settings.fullBrightness, isFalse);
  });

  test('settings are kept in shared preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesSettingsStore();

    expect((await store.read()).fullBrightness, isTrue);

    await store.write(const AppSettings(fullBrightness: false));

    expect((await store.read()).fullBrightness, isFalse);
  });
}
