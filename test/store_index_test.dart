import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/store_brand.dart';
import 'package:loyalty_wallet/store_index.dart';

void main() {
  const a = StoreBrand(name: 'Aldi', domain: 'aldi.com.au', color: 0xFF000000);
  const b = StoreBrand(
    name: "bed bath n' table",
    domain: 'bedbathntable.com.au',
    color: 0xFF000000,
  );
  const c = StoreBrand(
    name: '7-Eleven',
    domain: '7eleven.com.au',
    color: 0xFF000000,
  );
  const d = StoreBrand(name: 'Adairs', domain: 'adairs.com.au', color: 0);

  test('the headings are # then A to Z', () {
    expect(storeLetters.length, 27);
    expect(storeLetters.first, '#');
    expect(storeLetters[1], 'A');
    expect(storeLetters.last, 'Z');
  });

  test(
    'a store goes under its first letter, ignoring case and punctuation',
    () {
      expect(storeLetter('Aldi'), 'A');
      expect(storeLetter('bunnings'), 'B');
      expect(storeLetter("  'Dan Murphy's"), 'D');
    },
  );

  test('names that start with a number go under #', () {
    expect(storeLetter('7-Eleven'), '#');
    expect(storeLetter('...'), '#');
    expect(storeLetter(''), '#');
  });

  test('sorts A to Z ignoring capitals and punctuation', () {
    final sorted = sortStoresByName([c, b, a, d]);

    expect(sorted.map((s) => s.name).toList(), [
      '7-Eleven',
      'Adairs',
      'Aldi',
      "bed bath n' table",
    ]);
  });

  test('groups stores under their letter and leaves out empty letters', () {
    final groups = groupStoresByLetter([c, b, a, d]);

    expect(groups.keys.toSet(), {'#', 'A', 'B'});
    expect(groups['A']!.map((s) => s.name).toList(), ['Adairs', 'Aldi']);
    expect(groups.containsKey('C'), isFalse);
  });

  test('jumps to the next letter that has stores when a letter is empty', () {
    final groups = groupStoresByLetter([a, b]);

    expect(nearestLetterWithStores('A', groups), 'A');
    expect(nearestLetterWithStores('#', groups), 'A');
    expect(nearestLetterWithStores('C', groups), 'B');
  });

  test('falls back to the last letter when nothing comes after', () {
    final groups = groupStoresByLetter([a, b]);

    expect(nearestLetterWithStores('Z', groups), 'B');
    expect(nearestLetterWithStores('?', groups), isNull);
    expect(nearestLetterWithStores('A', {}), isNull);
  });

  test('the real store list is fully sorted within every letter', () {
    final groups = groupStoresByLetter(availableStores);
    var count = 0;

    for (final stores in groups.values) {
      final keys = stores.map((s) => storeSortKey(s.name)).toList();
      final sortedKeys = [...keys]..sort();

      expect(keys, sortedKeys);
      count += stores.length;
    }

    expect(count, availableStores.length);
  });
}
