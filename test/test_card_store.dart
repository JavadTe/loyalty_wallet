import 'package:loyalty_wallet/card_storage.dart';

class MemoryCardStore implements CardStore {
  List<String> cards;
  bool failWrites;

  MemoryCardStore({List<String>? cards, this.failWrites = false})
    : cards = List<String>.of(cards ?? const []);

  @override
  Future<List<String>> readCardStrings() async {
    return List<String>.of(cards);
  }

  @override
  Future<void> writeCardStrings(List<String> cards) async {
    if (failWrites) {
      throw StateError('Test write failure');
    }
    this.cards = List<String>.of(cards);
  }
}
