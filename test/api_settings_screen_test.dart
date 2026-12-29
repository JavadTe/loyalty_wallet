import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/api_settings_screen.dart';

import 'test_api_credential_store.dart';

void main() {
  testWidgets('saves a newly entered key and clears it from the field', (
    tester,
  ) async {
    final store = MemoryApiCredentialStore();
    await tester.pumpWidget(
      MaterialApp(home: ApiSettingsScreen(credentialStore: store)),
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

  testWidgets('never displays an existing saved key', (tester) async {
    final store = MemoryApiCredentialStore(value: 'existing-test-value');
    await tester.pumpWidget(
      MaterialApp(home: ApiSettingsScreen(credentialStore: store)),
    );
    await tester.pumpAndSettle();

    expect(find.text('An API key is saved on this device.'), findsOneWidget);
    expect(find.textContaining('existing-test-value'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Replace key'), findsOneWidget);
  });

  testWidgets('removes a saved key after confirmation', (tester) async {
    final store = MemoryApiCredentialStore(value: 'existing-test-value');
    await tester.pumpWidget(
      MaterialApp(home: ApiSettingsScreen(credentialStore: store)),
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
      MaterialApp(home: ApiSettingsScreen(credentialStore: store)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Could not check secure API key storage.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });
}
