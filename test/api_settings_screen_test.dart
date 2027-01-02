import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/api_settings_screen.dart';

import 'package:loyalty_wallet/logo_key_checker.dart';

import 'test_api_credential_store.dart';
import 'test_key_checker.dart';

void main() {
  testWidgets('saves a newly entered key and clears it from the field', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(
          credentialStore: store,
          keyChecker: FakeKeyChecker(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No API key is saved.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'value-for-test-only');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    expect(store.value, 'value-for-test-only');
    expect(find.text('An API key is saved on this device.'), findsOneWidget);
    expect(find.text('value-for-test-only'), findsNothing);
  });

  testWidgets('refuses a secret key', (tester) async {
    final store = MemoryApiCredentialStore();
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(
          credentialStore: store,
          keyChecker: FakeKeyChecker(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'sk_not-a-real-key');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.textContaining('secret key'), findsOneWidget);
  });

  testWidgets('never displays an existing saved key', (tester) async {
    final store = MemoryApiCredentialStore(value: 'existing-test-value');
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(
          credentialStore: store,
          keyChecker: FakeKeyChecker(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('An API key is saved on this device.'), findsOneWidget);
    expect(find.textContaining('existing-test-value'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Replace key'), findsOneWidget);
  });

  testWidgets('removes a saved key after confirmation', (tester) async {
    final store = MemoryApiCredentialStore(value: 'existing-test-value');
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(
          credentialStore: store,
          keyChecker: FakeKeyChecker(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remove saved key'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.text('No API key is saved.'), findsOneWidget);
  });

  testWidgets('shows a safe error when secure storage cannot be read', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore(failReads: true);
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(
          credentialStore: store,
          keyChecker: FakeKeyChecker(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Could not check secure API key storage.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows a loading screen while the key is being checked', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(hold: Completer<void>());
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pk_test_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pump();

    expect(find.text('Checking your key with logo.dev...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(store.value, isNull);

    checker.hold!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Checking your key with logo.dev...'), findsNothing);
    expect(store.value, 'pk_test_value');
    expect(find.textContaining('The key works'), findsOneWidget);
  });

  testWidgets('does not save a key that logo.dev rejects', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.rejected);
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pk_wrong_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.textContaining('did not accept this key'), findsOneWidget);
    // A rejected key cannot be saved anyway.
    expect(find.text('Save without checking'), findsNothing);
  });

  testWidgets('offers to save without checking when logo.dev is unreachable', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.unreachable);
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pk_test_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.textContaining('Could not reach logo.dev'), findsOneWidget);

    await tester.tap(find.text('Save without checking'));
    await tester.pumpAndSettle();

    expect(store.value, 'pk_test_value');
    expect(find.text('An API key is saved on this device.'), findsOneWidget);
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    MemoryApiCredentialStore store,
    FakeKeyChecker checker,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterAndSave(WidgetTester tester, String key) async {
    await tester.enterText(find.byType(TextField), key);
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();
  }

  testWidgets('does not check or save an empty key', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker();
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, '   ');

    expect(checker.checkedKeys, isEmpty);
    expect(store.value, isNull);
  });

  testWidgets('does not send a secret key to logo.dev', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker();
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, 'sk_secret');

    expect(checker.checkedKeys, isEmpty);
    expect(store.value, isNull);
  });

  testWidgets('checks the key without spaces around it', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker();
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, '  pk_test_value  ');

    expect(checker.checkedKeys, ['pk_test_value']);
    expect(store.value, 'pk_test_value');
  });

  testWidgets('shows a success message when the key works', (tester) async {
    final store = MemoryApiCredentialStore();
    await pumpScreen(tester, store, FakeKeyChecker());

    await enterAndSave(tester, 'pk_test_value');

    expect(find.textContaining('The key works'), findsOneWidget);
    // The saved-key status line also uses this icon, so there are two.
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
    expect(find.byIcon(Icons.error_outline), findsNothing);
    expect(find.text('Save without checking'), findsNothing);
  });

  testWidgets('keeps the typed key after a rejection so it can be fixed', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.rejected);
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, 'pk_wrong_value');

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'pk_wrong_value');
  });

  testWidgets('explains a rate limit and allows saving anyway', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.rateLimited);
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, 'pk_test_value');

    expect(find.textContaining('too many requests'), findsOneWidget);
    expect(store.value, isNull);
    expect(find.text('Save without checking'), findsOneWidget);
  });

  testWidgets('explains an unexpected answer and allows saving anyway', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.unexpected);
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, 'pk_test_value');

    expect(find.textContaining('did not expect'), findsOneWidget);
    expect(store.value, isNull);
    expect(find.text('Save without checking'), findsOneWidget);
  });

  testWidgets('clears the error once the key is edited', (tester) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker(result: KeyCheckResult.unreachable);
    await pumpScreen(tester, store, checker);

    await enterAndSave(tester, 'pk_test_value');
    expect(find.textContaining('Could not reach logo.dev'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'pk_test_value2');
    await tester.pump();

    expect(find.textContaining('Could not reach logo.dev'), findsNothing);
    expect(find.text('Save without checking'), findsNothing);
  });

  testWidgets('pressing done on the keyboard also checks the key', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    final checker = FakeKeyChecker();
    await pumpScreen(tester, store, checker);

    await tester.enterText(find.byType(TextField), 'pk_test_value');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(checker.checkedKeys, ['pk_test_value']);
    expect(store.value, 'pk_test_value');
  });

  testWidgets('replacing a saved key checks the new key first', (tester) async {
    final store = MemoryApiCredentialStore(value: 'pk_old_value');
    final checker = FakeKeyChecker(result: KeyCheckResult.rejected);
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pk_new_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Replace key'));
    await tester.pumpAndSettle();

    expect(store.value, 'pk_old_value');
    expect(checker.checkedKeys, ['pk_new_value']);
  });

  testWidgets('a new key that works replaces the old one', (tester) async {
    final store = MemoryApiCredentialStore(value: 'pk_old_value');
    final checker = FakeKeyChecker();
    await tester.pumpWidget(
      MaterialApp(
        home: ApiSettingsScreen(credentialStore: store, keyChecker: checker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pk_new_value');
    await tester.tap(find.widgetWithText(FilledButton, 'Replace key'));
    await tester.pumpAndSettle();

    expect(store.value, 'pk_new_value');
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Replace key'), findsOneWidget);
  });
}
