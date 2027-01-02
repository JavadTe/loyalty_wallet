import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Loyalty Wallet',
      packageName: 'com.example.loyalty_wallet',
      version: '1.1.0',
      buildNumber: '2',
      buildSignature: '',
    );
  });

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

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  Finder switchFor(String title) {
    return find.descendant(
      of: find.widgetWithText(SwitchListTile, title),
      matching: find.byType(Switch),
    );
  }

  Brightness themeBrightness(WidgetTester tester) {
    return Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
  }

  testWidgets('the gear icon opens the Settings screen', (tester) async {
    await openApp(tester, MemorySettingsStore());

    await openSettings(tester);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Full brightness for barcodes'), findsOneWidget);
    expect(find.text('Keep the screen awake'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
  });

  testWidgets('switching full brightness off is saved', (tester) async {
    final store = MemorySettingsStore();
    await openApp(tester, store);

    await openSettings(tester);
    await tester.tap(switchFor('Full brightness for barcodes'));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.fullBrightness, isFalse);
    expect(store.lastSaved?.keepScreenAwake, isTrue);
  });

  testWidgets('switching keep the screen awake off is saved', (tester) async {
    final store = MemorySettingsStore();
    await openApp(tester, store);

    await openSettings(tester);
    await tester.tap(switchFor('Keep the screen awake'));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.keepScreenAwake, isFalse);
    expect(store.lastSaved?.fullBrightness, isTrue);
  });

  testWidgets('choosing a theme is saved', (tester) async {
    final store = MemorySettingsStore();
    await openApp(tester, store);

    await openSettings(tester);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.themeMode, ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    expect(store.lastSaved?.themeMode, ThemeMode.system);
  });

  testWidgets('saved settings are shown when Settings opens', (tester) async {
    final store = MemorySettingsStore(
      current: const AppSettings(
        fullBrightness: false,
        keepScreenAwake: false,
        themeMode: ThemeMode.dark,
      ),
    );
    await openApp(tester, store);

    await openSettings(tester);

    expect(
      tester.widget<Switch>(switchFor('Full brightness for barcodes')).value,
      isFalse,
    );
    expect(
      tester.widget<Switch>(switchFor('Keep the screen awake')).value,
      isFalse,
    );
    expect(
      tester
          .widget<SegmentedButton<ThemeMode>>(
            find.byType(SegmentedButton<ThemeMode>),
          )
          .selected,
      {ThemeMode.dark},
    );
  });

  testWidgets('the app starts in light mode when light is chosen', (
    tester,
  ) async {
    await openApp(
      tester,
      MemorySettingsStore(
        current: const AppSettings(themeMode: ThemeMode.light),
      ),
    );

    expect(themeBrightness(tester), Brightness.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app starts in dark mode when dark is chosen', (
    tester,
  ) async {
    await openApp(
      tester,
      MemorySettingsStore(
        current: const AppSettings(themeMode: ThemeMode.dark),
      ),
    );

    expect(themeBrightness(tester), Brightness.dark);
    expect(find.text('Your loyalty cards in one place'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing Dark switches the whole app straight away', (
    tester,
  ) async {
    await openApp(
      tester,
      MemorySettingsStore(
        current: const AppSettings(themeMode: ThemeMode.light),
      ),
    );

    await openSettings(tester);
    expect(themeBrightness(tester), Brightness.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(themeBrightness(tester), Brightness.dark);
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('System mode follows the phone', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await openApp(tester, MemorySettingsStore());

    expect(themeBrightness(tester), Brightness.dark);
  });

  test('defaults are used when settings cannot be read or saved', () async {
    final controller = SettingsController(BrokenSettingsStore());

    await controller.load();
    expect(controller.settings.fullBrightness, isTrue);
    expect(controller.settings.keepScreenAwake, isTrue);
    expect(controller.settings.themeMode, ThemeMode.system);

    await controller.update(const AppSettings(fullBrightness: false));
    expect(controller.settings.fullBrightness, isFalse);
  });

  test('settings are kept in shared preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesSettingsStore();

    final first = await store.read();
    expect(first.fullBrightness, isTrue);
    expect(first.keepScreenAwake, isTrue);
    expect(first.themeMode, ThemeMode.system);

    await store.write(
      const AppSettings(
        fullBrightness: false,
        keepScreenAwake: false,
        themeMode: ThemeMode.dark,
      ),
    );

    final second = await store.read();
    expect(second.fullBrightness, isFalse);
    expect(second.keepScreenAwake, isFalse);
    expect(second.themeMode, ThemeMode.dark);
  });

  test('settings saved by an older version still load', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSettingsStore.fullBrightnessKey: false,
    });

    final settings = await SharedPreferencesSettingsStore().read();

    expect(settings.fullBrightness, isFalse);
    expect(settings.keepScreenAwake, isTrue);
    expect(settings.themeMode, ThemeMode.system);
  });

  test('an unknown saved theme falls back to System', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSettingsStore.themeModeKey: 'purple',
    });

    final settings = await SharedPreferencesSettingsStore().read();

    expect(settings.themeMode, ThemeMode.system);
  });
}
