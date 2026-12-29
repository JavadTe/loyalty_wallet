import 'card_storage.dart';

abstract interface class ApiCredentialStore {
  Future<String?> readApiKey();

  Future<void> saveApiKey(String apiKey);

  Future<void> deleteApiKey();
}

class SecureApiCredentialStore implements ApiCredentialStore {
  static const apiKeyStorageKey = 'personal_api_key_v1';

  final SecureValueStore secureStore;

  SecureApiCredentialStore({SecureValueStore? secureStore})
    : secureStore = secureStore ?? FlutterSecureValueStore();

  @override
  Future<String?> readApiKey() {
    return secureStore.read(apiKeyStorageKey);
  }

  @override
  Future<void> saveApiKey(String apiKey) {
    final cleanedKey = apiKey.trim();

    if (cleanedKey.isEmpty) {
      throw const FormatException('API key cannot be empty.');
    }

    return secureStore.write(apiKeyStorageKey, cleanedKey);
  }

  @override
  Future<void> deleteApiKey() {
    return secureStore.delete(apiKeyStorageKey);
  }
}
