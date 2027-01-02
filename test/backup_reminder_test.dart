import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_settings.dart';
import 'package:loyalty_wallet/backup.dart';
import 'package:loyalty_wallet/card_import_review.dart';
import 'package:loyalty_wallet/import_review_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

void main() {
  group('shouldRemindBackup', () {
    final now = DateTime(2026, 12, 31, 9);

    bool remind({
      bool enabled = true,
      int cards = 3,
      DateTime? last,
      DateTime? snoozed,
    }) {
      return shouldRemindBackup(
        enabled: enabled,
        cardCount: cards,
        lastBackup: last,
        snoozedUntil: snoozed,
        now: now,
      );
    }

    test('reminds when there are cards and never a backup', () {
      expect(remind(), isTrue);
    });

    test('does not remind with no cards', () {
      expect(remind(cards: 0), isFalse);
    });

    test('does not remind when turned off', () {
      expect(remind(enabled: false), isFalse);
    });

    test('does not remind after a recent backup', () {
      expect(remind(last: DateTime(2026, 12, 20)), isFalse);
    });

    test('reminds after 30 days', () {
      expect(remind(last: DateTime(2026, 12, 1, 8)), isTrue);
      expect(remind(last: DateTime(2026, 12, 2)), isFalse);
    });

    test('stays quiet while snoozed, and returns after', () {
      expect(remind(snoozed: DateTime(2027, 1, 3)), isFalse);
      expect(remind(snoozed: DateTime(2026, 12, 30)), isTrue);
    });

    test('words differ for never and for old backups', () {
      expect(backupReminderText(null), contains('not backed up'));
      expect(backupReminderText(DateTime(2026)), contains('a while'));
    });
  });

  group('reminder on the home screen', () {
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
      List<LoyaltyCard>? cards,
      AppSettings settings = const AppSettings(),
    }) async {
      final store = MemorySettingsStore(current: settings);

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: MemoryCardStore(
            cards: [
              for (final card
                  in cards ??
                      [
                        LoyaltyCard(
                          storeName: 'Flybuys',
                          memberNumber: '123456',
                        ),
                      ])
                jsonEncode(card.toJson()),
            ],
          ),
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: store,
          backupSaver: (name, bytes) async => true,
        ),
      );
      await tester.pumpAndSettle();

      return store;
    }

    testWidgets('shows when cards have never been backed up', (tester) async {
      await pumpApp(tester);

      expect(find.byKey(const Key('backup-reminder')), findsOneWidget);
    });

    testWidgets('is hidden with no cards', (tester) async {
      await pumpApp(tester, cards: []);

      expect(find.byKey(const Key('backup-reminder')), findsNothing);
    });

    testWidgets('is hidden after a recent backup', (tester) async {
      await pumpApp(tester, settings: AppSettings(lastBackup: DateTime.now()));

      expect(find.byKey(const Key('backup-reminder')), findsNothing);
    });

    testWidgets('is hidden when turned off', (tester) async {
      await pumpApp(tester, settings: const AppSettings(backupReminder: false));

      expect(find.byKey(const Key('backup-reminder')), findsNothing);
    });

    testWidgets('Later hides it and remembers for a week', (tester) async {
      final store = await pumpApp(tester);

      await tester.tap(find.byKey(const Key('backup-reminder-later')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup-reminder')), findsNothing);

      final until = store.current.reminderSnoozedUntil!;
      final days = until.difference(DateTime.now()).inDays;

      expect(days, inInclusiveRange(6, 7));
    });

    testWidgets('Back up now opens the passphrase dialog', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('backup-reminder-backup')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('restore the backup'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Nothing was saved, so the reminder is still there.
      expect(find.byKey(const Key('backup-reminder')), findsOneWidget);
    });

    testWidgets('Settings can turn the reminder off', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = await pumpApp(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('backup-reminder-switch')));
      await tester.pumpAndSettle();

      expect(store.current.backupReminder, isFalse);
    });
  });

  group('restore wording', () {
    Future<void> pumpReview(
      WidgetTester tester, {
      required bool restore,
    }) async {
      final review = buildImportReview(
        existing: const [],
        incoming: [LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456')],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ImportReviewScreen(review: review, restore: restore),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a restore says restore and promises nothing is deleted', (
      tester,
    ) async {
      await pumpReview(tester, restore: true);

      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.textContaining('never deleted'), findsOneWidget);
      expect(find.text('Restore 1 card'), findsOneWidget);
      expect(find.text('Review cards'), findsNothing);
    });

    testWidgets('a received file keeps the import words', (tester) async {
      await pumpReview(tester, restore: false);

      expect(find.text('Review cards'), findsOneWidget);
      expect(find.text('Import 1 card'), findsOneWidget);
      expect(find.text('Restore 1 card'), findsNothing);
    });
  });
}
