import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_lock.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

class FakeAuthenticator implements AppAuthenticator {
  bool supported;
  bool passes;
  int asked = 0;

  FakeAuthenticator({this.supported = true, this.passes = true});

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;

    return passes;
  }
}

void main() {
  group('AppLockGate', () {
    var now = DateTime(2026, 12, 31, 9);

    Future<void> pumpGate(
      WidgetTester tester, {
      required bool enabled,
      required FakeAuthenticator authenticator,
      bool ready = true,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppLockGate(
            enabled: enabled,
            ready: ready,
            authenticator: authenticator,
            now: () => now,
            child: const Scaffold(body: Text('Secret cards')),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() => now = DateTime(2026, 12, 31, 9));

    testWidgets('does nothing when the lock is off', (tester) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: false, authenticator: auth);

      expect(find.byKey(const Key('lock-screen')), findsNothing);
      expect(auth.asked, 0);
    });

    testWidgets('asks first and opens when the check passes', (tester) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: true, authenticator: auth);

      expect(auth.asked, 1);
      expect(find.byKey(const Key('lock-screen')), findsNothing);
    });

    testWidgets('stays locked when the check fails, and can retry', (
      tester,
    ) async {
      final auth = FakeAuthenticator(passes: false);

      await pumpGate(tester, enabled: true, authenticator: auth);

      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
      expect(find.text('Could not unlock. Try again.'), findsOneWidget);

      auth.passes = true;
      await tester.tap(find.byKey(const Key('unlock-button')));
      await tester.pumpAndSettle();

      expect(auth.asked, 2);
      expect(find.byKey(const Key('lock-screen')), findsNothing);
    });

    testWidgets('the wallet underneath cannot be tapped while locked', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppLockGate(
            enabled: true,
            authenticator: FakeAuthenticator(passes: false),
            child: Scaffold(
              body: TextButton(
                onPressed: () => fail('tapped while locked'),
                child: const Text('Underneath'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Underneath'), warnIfMissed: false);
    });

    testWidgets('a phone with no screen lock lets the owner in', (
      tester,
    ) async {
      final auth = FakeAuthenticator(supported: false);

      await pumpGate(tester, enabled: true, authenticator: auth);

      expect(auth.asked, 0);
      expect(find.byKey(const Key('lock-screen')), findsNothing);
    });

    testWidgets('locks again after a long time in the background', (
      tester,
    ) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: true, authenticator: auth);
      expect(auth.asked, 1);

      auth.passes = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(auth.asked, 2);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    });

    testWidgets('a short trip away does not lock again', (tester) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: true, authenticator: auth);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(auth.asked, 1);
      expect(find.byKey(const Key('lock-screen')), findsNothing);
    });

    testWidgets('does not lock again when the lock is off', (tester) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: false, authenticator: auth);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(hours: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(auth.asked, 0);
    });

    testWidgets('is covered until the settings are known', (tester) async {
      final auth = FakeAuthenticator();

      await pumpGate(tester, enabled: true, ready: false, authenticator: auth);

      expect(find.byKey(const Key('settings-loading-cover')), findsOneWidget);
      expect(auth.asked, 0);

      await pumpGate(tester, enabled: true, authenticator: auth);

      expect(find.byKey(const Key('settings-loading-cover')), findsNothing);
      expect(auth.asked, 1);
    });
  });

  group('app lock in the app', () {
    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'Loyalty Wallet',
        packageName: 'x',
        version: '1.2.0',
        buildNumber: '3',
        buildSignature: '',
      );
    });

    Future<MemorySettingsStore> pumpApp(
      WidgetTester tester, {
      required FakeAuthenticator authenticator,
      AppSettings settings = const AppSettings(),
    }) async {
      final store = MemorySettingsStore(current: settings);

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: MemoryCardStore(
            cards: [
              jsonEncode(
                LoyaltyCard(
                  storeName: 'Flybuys',
                  memberNumber: '123456',
                ).toJson(),
              ),
            ],
          ),
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: store,
          authenticator: authenticator,
        ),
      );
      await tester.pumpAndSettle();

      return store;
    }

    Future<void> openSettings(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('the setting is off by default', (tester) async {
      expect(const AppSettings().appLock, isFalse);
    });

    testWidgets('a saved lock covers the wallet at start', (tester) async {
      final auth = FakeAuthenticator(passes: false);

      await pumpApp(
        tester,
        authenticator: auth,
        settings: const AppSettings(appLock: true),
      );

      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    });

    testWidgets('turning the lock on checks the person first', (tester) async {
      final auth = FakeAuthenticator();
      final store = await pumpApp(tester, authenticator: auth);

      await openSettings(tester);
      await tester.tap(find.byKey(const Key('app-lock-switch')));
      await tester.pumpAndSettle();

      expect(auth.asked, 1);
      expect(store.current.appLock, isTrue);
    });

    testWidgets('the lock stays off if the check fails', (tester) async {
      final auth = FakeAuthenticator(passes: false);
      final store = await pumpApp(tester, authenticator: auth);

      await openSettings(tester);
      await tester.tap(find.byKey(const Key('app-lock-switch')));
      await tester.pumpAndSettle();

      expect(store.current.appLock, isFalse);
      expect(find.text('The app lock was not turned on.'), findsOneWidget);
    });

    testWidgets('the lock cannot be turned on without a phone lock', (
      tester,
    ) async {
      final auth = FakeAuthenticator(supported: false);
      final store = await pumpApp(tester, authenticator: auth);

      await openSettings(tester);
      await tester.tap(find.byKey(const Key('app-lock-switch')));
      await tester.pumpAndSettle();

      expect(auth.asked, 0);
      expect(store.current.appLock, isFalse);
      expect(find.textContaining('screen lock'), findsOneWidget);
    });

    testWidgets('turning the lock off needs no check', (tester) async {
      final auth = FakeAuthenticator();
      final store = await pumpApp(
        tester,
        authenticator: auth,
        settings: const AppSettings(appLock: true),
      );

      auth.asked = 0;
      await openSettings(tester);
      await tester.tap(find.byKey(const Key('app-lock-switch')));
      await tester.pumpAndSettle();

      expect(auth.asked, 0);
      expect(store.current.appLock, isFalse);
    });
  });

  group('settings storage', () {
    test('the new settings are kept in copyWith', () {
      final settings = const AppSettings().copyWith(
        appLock: true,
        backupReminder: false,
        reminderSnoozedUntil: DateTime(2027),
      );

      expect(settings.appLock, isTrue);
      expect(settings.backupReminder, isFalse);
      expect(settings.reminderSnoozedUntil, DateTime(2027));
      expect(const AppSettings().backupReminder, isTrue);
    });
  });
}
