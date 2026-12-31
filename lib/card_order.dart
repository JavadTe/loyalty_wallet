import 'loyalty_card.dart';

/// The most cards that can be pinned to the top of the home screen.
const maxFavourites = 2;

/// The pinned card IDs that still belong to a card in the wallet, in the order
/// they were pinned, and never more than [maxFavourites]. A card that was
/// deleted, or an ID saved twice, is ignored.
List<String> activeFavourites(List<LoyaltyCard> cards, List<String> ids) {
  final present = cards.map((card) => card.id).toSet();
  final seen = <String>{};

  return [
    for (final id in ids)
      if (present.contains(id) && seen.add(id)) id,
  ].take(maxFavourites).toList();
}

/// Cards from A to Z by store name, ignoring capital letters. Cards for the
/// same store are ordered by card number so the order never jumps around.
List<LoyaltyCard> sortedAlphabetically(List<LoyaltyCard> cards) {
  final sorted = List<LoyaltyCard>.of(cards);

  sorted.sort((a, b) {
    final byName = a.storeName.trim().toLowerCase().compareTo(
      b.storeName.trim().toLowerCase(),
    );

    if (byName != 0) return byName;

    final byNumber = a.memberNumber.compareTo(b.memberNumber);

    return byNumber != 0 ? byNumber : a.id.compareTo(b.id);
  });

  return sorted;
}

/// The home screen order: pinned favourites first, in the order they were
/// pinned, then every other card from A to Z.
List<LoyaltyCard> orderForHome(List<LoyaltyCard> cards, List<String> ids) {
  final pinned = activeFavourites(cards, ids);
  final byId = {for (final card in cards) card.id: card};
  final favourites = [for (final id in pinned) byId[id]!];
  final rest = sortedAlphabetically(
    cards.where((card) => !pinned.contains(card.id)).toList(),
  );

  return [...favourites, ...rest];
}

/// The result of tapping a star.
class FavouriteChange {
  /// The pinned IDs after the tap.
  final List<String> ids;

  /// Whether the card is a favourite after the tap.
  final bool isFavourite;

  /// True when the card could not be pinned because [maxFavourites] cards are
  /// already pinned.
  final bool blocked;

  const FavouriteChange({
    required this.ids,
    required this.isFavourite,
    this.blocked = false,
  });
}

/// Pins the card with [cardId] if it is not pinned, or unpins it if it is.
FavouriteChange toggleFavourite({
  required List<LoyaltyCard> cards,
  required List<String> ids,
  required String cardId,
}) {
  final active = activeFavourites(cards, ids);

  if (active.contains(cardId)) {
    return FavouriteChange(
      ids: [
        for (final id in active)
          if (id != cardId) id,
      ],
      isFavourite: false,
    );
  }

  if (active.length >= maxFavourites) {
    return FavouriteChange(ids: active, isFavourite: false, blocked: true);
  }

  return FavouriteChange(ids: [...active, cardId], isFavourite: true);
}
