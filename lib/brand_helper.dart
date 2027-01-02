import 'package:material_ui/material_ui.dart';

import 'store_brand.dart';

class BrandHelper {
  static int getBrandColor(String storeName) {
    final matchedStore = findStoreByName(storeName);

    if (matchedStore != null) {
      return matchedStore.color;
    }

    return 0xFF222222;
  }

  static Color getColor(String storeName) {
    return Color(getBrandColor(storeName));
  }

  static StoreBrand? findStoreByName(String storeName) {
    final input = _normalise(storeName);

    if (input.isEmpty) {
      return null;
    }

    for (final store in availableStores) {
      if (input == _normalise(store.name)) {
        return store;
      }

      for (final alias in store.aliases) {
        if (input == _normalise(alias)) {
          return store;
        }
      }
    }

    for (final store in availableStores) {
      final storeNameNormalised = _normalise(store.name);

      if (input.contains(storeNameNormalised) ||
          storeNameNormalised.contains(input)) {
        return store;
      }

      for (final alias in store.aliases) {
        final aliasNormalised = _normalise(alias);

        if (input.contains(aliasNormalised) ||
            aliasNormalised.contains(input)) {
          return store;
        }
      }
    }

    StoreBrand? bestStore;
    var bestDistance = 999;

    for (final store in availableStores) {
      final possibleNames = [store.name, ...store.aliases];

      for (final possibleName in possibleNames) {
        final target = _normalise(possibleName);

        if (!_canFuzzyMatch(input, target)) {
          continue;
        }

        final distance = _levenshteinDistance(input, target);

        if (distance < bestDistance) {
          bestDistance = distance;
          bestStore = store;
        }
      }
    }

    if (bestStore != null && _distanceIsAcceptable(input, bestDistance)) {
      return bestStore;
    }

    return null;
  }

  static bool storeMatchesSearch(StoreBrand store, String searchText) {
    final input = _normalise(searchText);

    if (input.isEmpty) {
      return true;
    }

    final possibleNames = [store.name, store.domain, ...store.aliases];

    for (final possibleName in possibleNames) {
      final target = _normalise(possibleName);

      if (target.contains(input) || input.contains(target)) {
        return true;
      }

      if (_canFuzzyMatch(input, target)) {
        final distance = _levenshteinDistance(input, target);

        if (_distanceIsAcceptable(input, distance)) {
          return true;
        }
      }
    }

    return false;
  }

  static String? getKnownDomain(String storeName) {
    final matchedStore = findStoreByName(storeName);
    return matchedStore?.domain;
  }

  /// Turns what a person typed (`https://www.example.com.au/shop`, `Example.com`)
  /// into a plain website address like `example.com.au`. Returns an empty
  /// string when the text is blank or is not a website address.
  static String cleanDomain(String text) {
    var value = text.trim().toLowerCase();

    value = value.replaceFirst(RegExp(r'^[a-z][a-z0-9+.-]*://'), '');
    value = value.replaceFirst(RegExp(r'^www\.'), '');

    final end = value.indexOf(RegExp(r'[/?#:]'));
    if (end != -1) {
      value = value.substring(0, end);
    }

    final looksLikeDomain = RegExp(
      r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$',
    );

    return looksLikeDomain.hasMatch(value) ? value : '';
  }

  static String _normalise(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '').trim();
  }

  static bool _canFuzzyMatch(String input, String target) {
    if (input.length < 4 || target.length < 4) {
      return false;
    }

    final lengthDifference = (input.length - target.length).abs();

    return lengthDifference <= 3;
  }

  static bool _distanceIsAcceptable(String input, int distance) {
    if (input.length <= 5) {
      return distance <= 1;
    }

    if (input.length <= 8) {
      return distance <= 2;
    }

    return distance <= 3;
  }

  static int _levenshteinDistance(String a, String b) {
    final matrix = List.generate(
      a.length + 1,
      (_) => List<int>.filled(b.length + 1, 0),
    );

    for (var i = 0; i <= a.length; i++) {
      matrix[i][0] = i;
    }

    for (var j = 0; j <= b.length; j++) {
      matrix[0][j] = j;
    }

    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;

        final delete = matrix[i - 1][j] + 1;
        final insert = matrix[i][j - 1] + 1;
        final replace = matrix[i - 1][j - 1] + cost;

        matrix[i][j] = [delete, insert, replace].reduce((value, element) {
          return value < element ? value : element;
        });
      }
    }

    return matrix[a.length][b.length];
  }
}
