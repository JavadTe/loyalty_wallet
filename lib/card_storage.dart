import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class CardStore {
  Future<List<String>> readCardStrings();

  Future<void> writeCardStrings(List<String> cards);
}

abstract interface class SecureValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class FlutterSecureValueStore implements SecureValueStore {
  final FlutterSecureStorage storage;

  FlutterSecureValueStore({FlutterSecureStorage? storage})
    : storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> read(String key) {
    return storage.read(key: key);
  }

  @override
  Future<void> write(String key, String value) {
    return storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) {
    return storage.delete(key: key);
  }
}

class SecureCardStore implements CardStore {
  static const secureCardsKey = 'loyalty_cards_v2';
  static const legacyCardsKey = 'cards';

  final SecureValueStore secureStore;

  SecureCardStore({SecureValueStore? secureStore})
    : secureStore = secureStore ?? FlutterSecureValueStore();

  @override
  Future<List<String>> readCardStrings() async {
    final encryptedValue = await secureStore.read(secureCardsKey);

    if (encryptedValue != null) {
      return _decodeCardList(encryptedValue);
    }

    final preferences = await SharedPreferences.getInstance();
    final legacyCards = preferences.getStringList(legacyCardsKey) ?? const [];

    if (legacyCards.isEmpty) {
      return [];
    }

    await writeCardStrings(legacyCards);
    await preferences.remove(legacyCardsKey);
    return List<String>.of(legacyCards);
  }

  @override
  Future<void> writeCardStrings(List<String> cards) {
    return secureStore.write(secureCardsKey, jsonEncode(cards));
  }

  List<String> _decodeCardList(String encodedCards) {
    final decoded = jsonDecode(encodedCards);

    if (decoded is! List) {
      throw const FormatException('Stored card data is not a list.');
    }

    return decoded.map((value) {
      if (value is! String) {
        throw const FormatException('Stored card entry is not text.');
      }
      return value;
    }).toList();
  }
}
