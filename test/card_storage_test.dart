import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  test('migrates legacy cards only after writing secure storage', () async {
    SharedPreferences.setMockInitialValues({
      SecureCardStore.legacyCardsKey: ['legacy-card'],
    });
    final secureValues = MemorySecureValueStore();
    final cardStore = SecureCardStore(secureStore: secureValues);

    final cards = await cardStore.readCardStrings();

    expect(cards, ['legacy-card']);
    expect(jsonDecode(secureValues.values[SecureCardStore.secureCardsKey]!), [
      'legacy-card',
    ]);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey(SecureCardStore.legacyCardsKey), isFalse);
  });

  test(
    'reads cards from secure storage instead of legacy preferences',
    () async {
      SharedPreferences.setMockInitialValues({
        SecureCardStore.legacyCardsKey: ['old-card'],
      });
      final secureValues = MemorySecureValueStore()
        ..values[SecureCardStore.secureCardsKey] = jsonEncode(['secure-card']);
      final cardStore = SecureCardStore(secureStore: secureValues);

      expect(await cardStore.readCardStrings(), ['secure-card']);
    },
  );
}
