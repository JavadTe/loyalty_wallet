import 'store_brand.dart';

/// The headings of the store list: `#` for names that start with a number,
/// then A to Z.
final List<String> storeLetters = [
  '#',
  for (var code = 65; code <= 90; code++) String.fromCharCode(code),
];

/// A name with capitals, spaces and punctuation taken out, so that
/// "Bed Bath N' Table" sorts as "bedbathntable".
String storeSortKey(String name) {
  return name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

/// The heading a store goes under: its first letter, or `#` when the name
/// starts with a number or has no letters or numbers.
String storeLetter(String name) {
  final key = storeSortKey(name);

  if (key.isEmpty) return '#';

  final first = key[0];

  return RegExp(r'[a-z]').hasMatch(first) ? first.toUpperCase() : '#';
}

List<StoreBrand> sortStoresByName(Iterable<StoreBrand> stores) {
  final sorted = stores.toList();

  sorted.sort((a, b) {
    final byKey = storeSortKey(a.name).compareTo(storeSortKey(b.name));

    return byKey != 0 ? byKey : a.name.compareTo(b.name);
  });

  return sorted;
}

/// Stores sorted A to Z and grouped under their heading. Headings with no
/// stores are left out.
Map<String, List<StoreBrand>> groupStoresByLetter(Iterable<StoreBrand> stores) {
  final groups = <String, List<StoreBrand>>{};

  for (final store in sortStoresByName(stores)) {
    groups.putIfAbsent(storeLetter(store.name), () => []).add(store);
  }

  return groups;
}

/// The heading to jump to when [letter] is tapped: [letter] itself if it has
/// stores, otherwise the next one after it, otherwise the last one before it.
String? nearestLetterWithStores(
  String letter,
  Map<String, List<StoreBrand>> groups,
) {
  final start = storeLetters.indexOf(letter);

  if (start == -1) return null;

  for (var i = start; i < storeLetters.length; i++) {
    if (groups.containsKey(storeLetters[i])) return storeLetters[i];
  }

  for (var i = start - 1; i >= 0; i--) {
    if (groups.containsKey(storeLetters[i])) return storeLetters[i];
  }

  return null;
}
