import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/backup.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

class FakeSaver {
  final List<String> names = [];
  final List<Uint8List> files = [];
  bool saves;

  FakeSaver({this.saves = true});

  Future<bool> call(String fileName, Uint8List bytes) async {
    names.add(fileName);
    files.add(bytes);

    return saves;
  }
}

void main() {
  group('backupFileName', () {
    test('includes the date', () {
      expect(
        backupFileName(DateTime(2026, 12, 31, 14, 30)),
        'loyalty-wallet-backup-2026-12-31.lwallet',
      );
    });

    test('pads the month and day', () {
      expect(
        backupFileName(DateTime(2027, 1, 5)),
        'loyalty-wallet-backup-2027-01-05.lwallet',
      );
    });
  });

  group('lastBackupLabel', () {
    final now = DateTime(2026, 12, 31, 15);

    test('says when there has never been a backup', () {
      expect(lastBackupLabel(null, now), 'Not backed up yet');
    });

    test('earlier today', () {
      expect(
        lastBackupLabel(DateTime(2026, 12, 31, 1), now),
        'Last backed up today',
      );
    });

    test('yesterday', () {
      expect(
        lastBackupLabel(DateTime(2026, 12, 30, 23, 59), now),
        'Last backed up yesterday',
      );
    });

    test('a few days ago', () {
      expect(
        lastBackupLabel(DateTime(2026, 12, 25), now),
        'Last backed up 6 days ago',
      );
    });

    test('a long time ago shows the date', () {
      expect(
        lastBackupLabel(DateTime(2026, 3, 4), now),
        'Last backed up on 4 Mar 2026',
      );
    });

    test('a date in the future counts as today', () {
      expect(
        lastBackupLabel(DateTime(2027, 1, 2), now),
        'Last backed up today',
      );
    });
  });

  group('createBackup', () {
    final cards = [
      LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456'),
      LoyaltyCard(storeName: 'Coles', memberNumber: '654321'),
    ];

    test('saves an encrypted file that restores to the same cards', () async {
      final saver = FakeSaver();

      final saved = await createBackup(
        cards: cards,
        passphrase: 'a long passphrase',
        now: DateTime(2026, 12, 31),
        saver: saver.call,
        iterations: 10000,
        useIsolate: false,
      );

      expect(saved, isTrue);
      expect(saver.names, ['loyalty-wallet-backup-2026-12-31.lwallet']);

      final restored = await CardShareCodec.decode(
        saver.files.single,
        'a long passphrase',
        useIsolate: false,
      );

      expect(restored.map((card) => card.memberNumber), ['123456', '654321']);
      expect(restored.map((card) => card.id), cards.map((card) => card.id));
    });

    test('the file does not contain the card numbers in plain text', () async {
      final saver = FakeSaver();

      await createBackup(
        cards: cards,
        passphrase: 'a long passphrase',
        now: DateTime(2026, 12, 31),
        saver: saver.call,
        iterations: 10000,
        useIsolate: false,
      );

      final text = utf8.decode(saver.files.single);

      expect(text, isNot(contains('123456')));
      expect(text, isNot(contains('Flybuys')));
    });

    test('says so when the person cancels the save', () async {
      final saved = await createBackup(
        cards: cards,
        passphrase: 'a long passphrase',
        now: DateTime(2026, 12, 31),
        saver: FakeSaver(saves: false).call,
        iterations: 10000,
        useIsolate: false,
      );

      expect(saved, isFalse);
    });

    test('a short passphrase is refused and nothing is saved', () async {
      final saver = FakeSaver();

      await expectLater(
        createBackup(
          cards: cards,
          passphrase: 'short',
          now: DateTime(2026, 12, 31),
          saver: saver.call,
          useIsolate: false,
        ),
        throwsA(isA<CardShareException>()),
      );
      expect(saver.files, isEmpty);
    });
  });

  group('the last backup date is remembered', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('it is saved and read back', () async {
      final store = SharedPreferencesSettingsStore();
      final when = DateTime(2026, 12, 31, 10, 15);

      await store.write(AppSettings(lastBackup: when));

      expect((await store.read()).lastBackup, when);
    });

    test('there is none until a backup is made', () async {
      expect(
        (await SharedPreferencesSettingsStore().read()).lastBackup,
        isNull,
      );
    });

    test('a damaged value is ignored', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsStore.lastBackupKey: 'not a date',
      });

      expect(
        (await SharedPreferencesSettingsStore().read()).lastBackup,
        isNull,
      );
    });

    test('changing another setting keeps it', () {
      final settings = AppSettings(lastBackup: DateTime(2026, 12, 31));

      expect(
        settings.copyWith(fullBrightness: false).lastBackup,
        DateTime(2026, 12, 31),
      );
    });
  });

  group('in the app', () {
    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'Loyalty Wallet',
        packageName: 'com.example.loyalty_wallet',
        version: '1.1.0',
        buildNumber: '2',
        buildSignature: '',
      );
    });

    Future<void> openSettings(
      WidgetTester tester, {
      List<LoyaltyCard> cards = const [],
      AppSettings settings = const AppSettings(),
      FakeSaver? saver,
    }) async {
      // The Settings list is long and builds lazily, so use a tall screen.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: MemoryCardStore(
            cards: [for (final card in cards) jsonEncode(card.toJson())],
          ),
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: MemorySettingsStore(current: settings),
          backupSaver: saver?.call,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('Settings has a Backup section', (tester) async {
      await openSettings(tester);

      expect(find.text('BACKUP'), findsOneWidget);
      expect(find.text('Back up cards'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.textContaining('Not backed up yet'), findsOneWidget);
    });

    testWidgets('it shows when the last backup was', (tester) async {
      await openSettings(
        tester,
        settings: AppSettings(lastBackup: DateTime.now()),
      );

      expect(find.textContaining('Last backed up today'), findsOneWidget);
    });

    testWidgets('with no cards there is nothing to back up', (tester) async {
      final saver = FakeSaver();

      await openSettings(tester, saver: saver);
      await tester.tap(find.byKey(const Key('backup-button')));
      await tester.pumpAndSettle();

      expect(find.text('There are no cards to back up.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(saver.files, isEmpty);
    });

    testWidgets('cancelling the passphrase saves nothing', (tester) async {
      final saver = FakeSaver();

      await openSettings(
        tester,
        cards: [LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456')],
        saver: saver,
      );
      await tester.tap(find.byKey(const Key('backup-button')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('restore the backup'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(saver.files, isEmpty);
      expect(find.textContaining('Not backed up yet'), findsOneWidget);
    });
  });
}
