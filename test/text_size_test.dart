import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/brand_logo.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:loyalty_wallet/settings_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<MemorySettingsStore> _openApp(
  WidgetTester tester, {
  TextSize textSize = TextSize.normal,
  List<LoyaltyCard> cards = const [],
}) async {
  final settings = MemorySettingsStore(
    current: AppSettings(textSize: textSize, backupReminder: false),
  );

  await tester.pumpWidget(
    LoyaltyWalletApp(
      cardStore: MemoryCardStore(
        cards: [for (final card in cards) jsonEncode(card.toJson())],
      ),
      apiCredentialStore: MemoryApiCredentialStore(),
      settingsStore: settings,
    ),
  );
  await tester.pumpAndSettle();

  return settings;
}

/// The size 10 points of text is drawn at, which shows the text scale in use.
double _scaleAt(WidgetTester tester, Finder finder) {
  return MediaQuery.textScalerOf(tester.element(finder.first)).scale(10);
}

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

  group('effectiveTextScale', () {
    test('Default leaves the phone text size alone', () {
      expect(effectiveTextScale(systemScale: 1.0, size: TextSize.normal), 1.0);
      expect(
        effectiveTextScale(systemScale: 1.3, size: TextSize.normal),
        closeTo(1.3, 0.0001),
      );
    });

    test('each choice multiplies the phone text size', () {
      expect(
        effectiveTextScale(systemScale: 1.0, size: TextSize.small),
        closeTo(0.9, 0.0001),
      );
      expect(
        effectiveTextScale(systemScale: 1.0, size: TextSize.large),
        closeTo(1.15, 0.0001),
      );
      expect(
        effectiveTextScale(systemScale: 1.0, size: TextSize.largest),
        closeTo(1.3, 0.0001),
      );
      expect(
        effectiveTextScale(systemScale: 1.2, size: TextSize.large),
        closeTo(1.38, 0.0001),
      );
    });

    test('never goes above the safe limit', () {
      expect(
        effectiveTextScale(systemScale: 2.0, size: TextSize.largest),
        maxTextScale,
      );
      expect(
        effectiveTextScale(systemScale: 3.0, size: TextSize.normal),
        maxTextScale,
      );
    });

    test('never goes below the smallest limit', () {
      expect(
        effectiveTextScale(systemScale: 0.5, size: TextSize.small),
        minTextScale,
      );
    });

    test('the choices go from small to large', () {
      final factors = TextSize.values.map((size) => size.factor).toList();

      expect(factors, [...factors]..sort());
      expect(TextSize.normal.factor, 1.0);
      expect(minTextScale, lessThan(1.0));
      expect(maxTextScale, greaterThan(TextSize.largest.factor));
    });
  });

  group('saving the text size', () {
    test('the default is Default', () {
      expect(const AppSettings().textSize, TextSize.normal);
    });

    test('copyWith changes only the text size', () {
      const settings = AppSettings(fullBrightness: false);
      final changed = settings.copyWith(textSize: TextSize.large);

      expect(changed.textSize, TextSize.large);
      expect(changed.fullBrightness, isFalse);
    });

    test('is kept on the phone and read back', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesSettingsStore();

      await store.write(const AppSettings(textSize: TextSize.largest));

      expect((await store.read()).textSize, TextSize.largest);
    });

    test('an unknown saved value falls back to Default', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsStore.textSizeKey: 'enormous',
      });

      expect(
        (await SharedPreferencesSettingsStore().read()).textSize,
        TextSize.normal,
      );
    });

    test('settings saved before the text size existed still load', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsStore.fullBrightnessKey: false,
      });

      final settings = await SharedPreferencesSettingsStore().read();

      expect(settings.textSize, TextSize.normal);
      expect(settings.fullBrightness, isFalse);
    });

    test('a store that fails still lets the change apply', () async {
      final controller = SettingsController(BrokenSettingsStore());

      await controller.load();
      await controller.update(
        controller.settings.copyWith(textSize: TextSize.large),
      );

      // The change still applies for now, even though it could not be saved.
      expect(controller.settings.textSize, TextSize.large);
    });
  });

  group('in the app', () {
    testWidgets('the chosen size is used from the start', (tester) async {
      await _openApp(tester, textSize: TextSize.large);

      expect(_scaleAt(tester, find.byType(HomeScreen)), closeTo(11.5, 0.001));
    });

    testWidgets('Default leaves the text alone', (tester) async {
      await _openApp(tester);

      expect(_scaleAt(tester, find.byType(HomeScreen)), closeTo(10.0, 0.001));
    });

    testWidgets('changing the size in Settings applies straight away', (
      tester,
    ) async {
      _tallScreen(tester);
      final settings = await _openApp(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Text size'), findsOneWidget);
      expect(find.byKey(const Key('text-size-label')), findsOneWidget);
      expect(_scaleAt(tester, find.byType(SettingsScreen)), closeTo(10, 0.001));

      final slider = find.byKey(const Key('text-size-slider'));

      tester.widget<Slider>(slider).onChanged!(TextSize.large.index.toDouble());
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('text-size-label'))).data,
        'Large',
      );
      expect(
        _scaleAt(tester, find.byType(SettingsScreen)),
        closeTo(11.5, 0.001),
      );
      expect(settings.lastSaved?.textSize, TextSize.large);

      tester.widget<Slider>(slider).onChanged!(TextSize.small.index.toDouble());
      await tester.pumpAndSettle();

      expect(
        _scaleAt(tester, find.byType(SettingsScreen)),
        closeTo(9.0, 0.001),
      );
      expect(settings.lastSaved?.textSize, TextSize.small);
    });

    testWidgets('the slider shows the saved size', (tester) async {
      _tallScreen(tester);
      await _openApp(tester, textSize: TextSize.largest);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      final slider = tester.widget<Slider>(
        find.byKey(const Key('text-size-slider')),
      );

      expect(slider.value, TextSize.largest.index.toDouble());
      expect(find.text('Largest'), findsWidgets);
    });
  });

  group('large text never breaks the screens', () {
    final cards = [
      LoyaltyCard(
        storeName: 'A Store With A Really Long Name That Goes On And On',
        memberNumber: '123456789012',
        memberId: 'MEMBER-NUMBER-THAT-IS-ALSO-FAIRLY-LONG-1234567890',
        notes: 'Some notes about this card. ' * 6,
      ),
      LoyaltyCard(storeName: 'Big W', memberNumber: '222222'),
      LoyaltyCard(storeName: 'Myer', memberNumber: '333333'),
    ];

    testWidgets('the text scale stops at the safe limit', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _openApp(tester, textSize: TextSize.largest, cards: cards);

      expect(
        _scaleAt(tester, find.byType(HomeScreen)),
        closeTo(10 * maxTextScale, 0.001),
      );
    });

    testWidgets('the home grid keeps its shape', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _openApp(tester, textSize: TextSize.largest, cards: cards);

      expect(find.byType(LoyaltyCardTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);

      // Text inside a card tile ignores the setting, so a tile never grows.
      expect(_scaleAt(tester, find.byType(BrandLogo)), closeTo(10.0, 0.001));
    });

    testWidgets('a card with long text still fits on its screen', (
      tester,
    ) async {
      _tallScreen(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 3.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _openApp(tester, textSize: TextSize.largest, cards: cards);
      await tester.tap(find.byType(LoyaltyCardTile).first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Member number'), findsOneWidget);
    });

    testWidgets('the Settings screen fits at the largest size', (tester) async {
      _tallScreen(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 3.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _openApp(tester, textSize: TextSize.largest);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Text size'), findsOneWidget);
    });
  });
}
