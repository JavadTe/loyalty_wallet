import 'package:loyalty_wallet/api_credential_store.dart';

class MemoryApiCredentialStore implements ApiCredentialStore {
  String? value;
  bool failReads;
  bool failWrites;
  bool failDeletes;

  MemoryApiCredentialStore({
    this.value,
    this.failReads = false,
    this.failWrites = false,
    this.failDeletes = false,
  });

  @override
  Future<String?> readApiKey() async {
    if (failReads) throw StateError('Test read failure');
    return value;
  }

  @override
  Future<void> saveApiKey(String apiKey) async {
    if (failWrites) throw StateError('Test write failure');
    value = apiKey;
  }

  @override
  Future<void> deleteApiKey() async {
    if (failDeletes) throw StateError('Test delete failure');
    value = null;
  }
}
