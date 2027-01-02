import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/app_version.dart';
import 'package:loyalty_wallet/settings_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'test_settings_store.dart';

void main() {
  Future<void> openSettings(
    WidgetTester tester,
    AppVersionReader reader,
  ) async {
    // A tall screen so the About section is on screen without scrolling.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          controller: SettingsController(MemorySettingsStore()),
          versionReader: reader,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('AppVersion', () {
    test('shows the build number after the version', () {
      expect(const AppVersion('1.1.0', '2').label, '1.1.0 (build 2)');
    });

    test('shows only the version when there is no build number', () {
      expect(const AppVersion('1.1.0', '').label, '1.1.0');
    });

    test('reads the version from the installed app', () async {
      PackageInfo.setMockInitialValues(
        appName: 'Loyalty Wallet',
        packageName: 'com.example.loyalty_wallet',
        version: '1.1.0',
        buildNumber: '2',
        buildSignature: '',
      );

      final version = await readAppVersion();

      expect(version.version, '1.1.0');
      expect(version.buildNumber, '2');
    });
  });

  group('About section', () {
    testWidgets('shows the app version', (tester) async {
      await openSettings(tester, () async => const AppVersion('1.1.0', '2'));

      expect(find.text('ABOUT'), findsOneWidget);
      expect(find.text('Version'), findsOneWidget);
      expect(find.text('1.1.0 (build 2)'), findsOneWidget);
    });

    testWidgets('says Unknown when the version cannot be read', (tester) async {
      await openSettings(tester, () async => throw StateError('no version'));

      expect(find.text('Unknown'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping the version copies it', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      await openSettings(tester, () async => const AppVersion('1.1.0', '2'));

      await tester.tap(find.text('Version'));
      await tester.pumpAndSettle();

      expect(copied, '1.1.0 (build 2)');
      expect(find.text('Version copied.'), findsOneWidget);
    });

    testWidgets('nothing is copied when the version is unknown', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      await openSettings(tester, () async => throw StateError('no version'));

      await tester.tap(find.text('Version'));
      await tester.pumpAndSettle();

      expect(copied, isNull);
      expect(find.text('Version copied.'), findsNothing);
    });

    testWidgets('the licences row opens the licence page', (tester) async {
      await openSettings(tester, () async => const AppVersion('1.1.0', '2'));

      await tester.tap(find.text('Open source licences'));
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('Loyalty Wallet'), findsWidgets);
    });
  });
}
