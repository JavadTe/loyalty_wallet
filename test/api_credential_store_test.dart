import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/api_credential_store.dart';
import 'package:loyalty_wallet/card_storage.dart';

class MemorySecureValueStore implements SecureValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  test('saves and reads a trimmed API key in secure storage', () async {
    final secureValues = MemorySecureValueStore();
    final store = SecureApiCredentialStore(secureStore: secureValues);

    await store.saveApiKey('  value-for-test-only  ');

    expect(await store.readApiKey(), 'value-for-test-only');
    expect(
      secureValues.values.keys,
      contains(SecureApiCredentialStore.apiKeyStorageKey),
    );
  });

  test('rejects an empty API key', () async {
    final store = SecureApiCredentialStore(
      secureStore: MemorySecureValueStore(),
    );

    expect(() => store.saveApiKey('   '), throwsFormatException);
  });

  test('deletes a saved API key', () async {
    final secureValues = MemorySecureValueStore();
    final store = SecureApiCredentialStore(secureStore: secureValues);
    await store.saveApiKey('value-for-test-only');

    await store.deleteApiKey();

    expect(await store.readApiKey(), isNull);
  });

  test('only ever keeps one key: saving again replaces the old one', () async {
    final secureValues = MemorySecureValueStore();
    final store = SecureApiCredentialStore(secureStore: secureValues);

    await store.saveApiKey('pk_first_value');
    await store.saveApiKey('pk_second_value');

    expect(await store.readApiKey(), 'pk_second_value');
    expect(secureValues.values.length, 1);
    expect(secureValues.values.values.single, 'pk_second_value');
  });
}
