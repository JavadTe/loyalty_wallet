import 'brand_helper.dart';
import 'card_id.dart';
import 'card_share.dart';
import 'loyalty_card.dart';

/// Limits for cards that arrive in a shared file. A file can come from
/// anyone, so every card is cleaned and checked before it is shown.
class ImportLimits {
  static const maxStoreName = 60;
  static const maxCardNumber = 64;
  static const maxMemberNumber = 64;
  static const maxNotes = 2000;

  const ImportLimits._();
}

// Control characters, zero-width characters and the characters that can make
// text read in a different order from the way it is stored.
final _unsafeCharacters = RegExp(
  '[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F\\u007F-\\u009F'
  '\\u200B-\\u200F\\u202A-\\u202E\\u2060-\\u2064\\u2066-\\u2069\\uFEFF]',
);

final _validId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

String _cleanLine(String value, int maxLength) {
  final cleaned = value
      .replaceAll(_unsafeCharacters, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  return cleaned.length > maxLength
      ? cleaned.substring(0, maxLength).trim()
      : cleaned;
}

String _cleanNotes(String value) {
  final cleaned = value
      .replaceAll(_unsafeCharacters, '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .trim();

  return cleaned.length > ImportLimits.maxNotes
      ? cleaned.substring(0, ImportLimits.maxNotes).trim()
      : cleaned;
}

/// Cleans a card that came from a shared file. Returns null when the card
/// cannot be trusted: no store name, no card number, or a number or member
/// number that is too long. Nothing is ever run or opened from a card; this
/// only makes sure the text is plain, short and safe to show.
LoyaltyCard? sanitiseImportedCard(LoyaltyCard card) {
  final storeName = _cleanLine(card.storeName, ImportLimits.maxStoreName);
  final cardNumber = _cleanLine(
    card.memberNumber,
    ImportLimits.maxCardNumber + 1,
  );
  final memberNumber = _cleanLine(
    card.memberId,
    ImportLimits.maxMemberNumber + 1,
  );

  if (storeName.isEmpty || cardNumber.isEmpty) {
    return null;
  }

  // A number is never cut short, because a cut number is a wrong number.
  if (cardNumber.length > ImportLimits.maxCardNumber ||
      memberNumber.length > ImportLimits.maxMemberNumber) {
    return null;
  }

  final colour = card.customColor;

  return normaliseImportedCard(
    LoyaltyCard(
      id: _validId.hasMatch(card.id) ? card.id : null,
      storeName: storeName,
      memberNumber: cardNumber,
      memberId: memberNumber,
      barcodeFormat: card.barcodeFormat,
      notes: _cleanNotes(card.notes),
      logoDomain: BrandHelper.cleanDomain(card.logoDomain),
      // Always fully opaque, so a card can never be drawn invisible.
      customColor: colour == null ? null : 0xFF000000 | (colour & 0x00FFFFFF),
    ),
  );
}

/// What a received card is compared with.
enum ImportKind {
  /// Nothing like it in the wallet.
  newCard,

  /// The wallet has a card for the same store with a different number.
  sameStore,

  /// The wallet already uses this card number (or it is repeated in the file).
  alreadyHave,
}

/// What to do with a received card from a store the wallet already has.
enum SameStoreChoice { skip, update, keepBoth }

/// One received card and the person's decision about it.
class ImportEntry {
  final LoyaltyCard incoming;
  final ImportKind kind;

  /// For [ImportKind.sameStore]: the wallet card it would update. For
  /// [ImportKind.alreadyHave]: the wallet card that has the number, if any.
  final LoyaltyCard? existing;

  /// Only one received card may update a given wallet card.
  final bool canUpdate;

  /// For new cards: whether to add it. On by default.
  bool include = true;

  /// For same-store cards. Skipping is the default, so nothing in the wallet
  /// changes unless the person chooses it.
  SameStoreChoice choice = SameStoreChoice.skip;

  ImportEntry({
    required this.incoming,
    required this.kind,
    this.existing,
    this.canUpdate = false,
  });
}

/// The received cards sorted by what the person needs to decide.
class ImportReview {
  final List<ImportEntry> entries;

  /// Entries in the file that were left out because they were not valid.
  final int invalidCount;

  const ImportReview({required this.entries, this.invalidCount = 0});

  List<ImportEntry> get newCards =>
      entries.where((e) => e.kind == ImportKind.newCard).toList();

  List<ImportEntry> get sameStore =>
      entries.where((e) => e.kind == ImportKind.sameStore).toList();

  List<ImportEntry> get alreadyHave =>
      entries.where((e) => e.kind == ImportKind.alreadyHave).toList();

  /// Whether there is anything for the person to decide.
  bool get hasChoices => newCards.isNotEmpty || sameStore.isNotEmpty;

  /// How many cards would be added with the current choices.
  int get addCount =>
      newCards.where((e) => e.include).length +
      sameStore.where((e) => e.choice == SameStoreChoice.keepBoth).length;

  /// How many wallet cards would be updated with the current choices.
  int get updateCount => sameStore
      .where((e) => e.canUpdate && e.choice == SameStoreChoice.update)
      .length;
}

/// Store names are compared ignoring case and spaces.
String storeKey(String storeName) {
  return storeName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
}

/// Sorts the cards of a shared file into new cards, cards for a store the
/// wallet already has, and cards the wallet already has. [skipped] is how
/// many entries could not be read at all.
ImportReview buildImportReview({
  required List<LoyaltyCard> existing,
  required List<LoyaltyCard> incoming,
  int skipped = 0,
}) {
  final knownNumbers = existing
      .map((card) => card.memberNumber.trim())
      .where((number) => number.isNotEmpty)
      .toSet();
  final offeredUpdates = <String>{};
  final entries = <ImportEntry>[];
  var invalid = skipped;

  for (final raw in incoming) {
    final card = sanitiseImportedCard(raw);

    if (card == null) {
      invalid++;
      continue;
    }

    if (!knownNumbers.add(card.memberNumber)) {
      entries.add(
        ImportEntry(
          incoming: card,
          kind: ImportKind.alreadyHave,
          existing: findCardUsingNumber(existing, card.memberNumber),
        ),
      );
      continue;
    }

    final key = storeKey(card.storeName);
    LoyaltyCard? sameStore;

    for (final candidate in existing) {
      if (storeKey(candidate.storeName) == key) {
        sameStore = candidate;
        break;
      }
    }

    if (sameStore == null) {
      entries.add(ImportEntry(incoming: card, kind: ImportKind.newCard));
    } else {
      entries.add(
        ImportEntry(
          incoming: card,
          kind: ImportKind.sameStore,
          existing: sameStore,
          canUpdate: offeredUpdates.add(sameStore.id),
        ),
      );
    }
  }

  return ImportReview(entries: entries, invalidCount: invalid);
}

/// The wallet after the person's choices, and how many cards changed.
class ImportOutcome {
  final List<LoyaltyCard> cards;
  final int added;
  final int updated;

  const ImportOutcome({
    required this.cards,
    required this.added,
    required this.updated,
  });
}

/// Applies the choices in [review] to [existing]. Nothing is changed in
/// [existing]. An updated card keeps its ID, notes and colour. Every card
/// number stays unique, and every card keeps its own unique ID.
ImportOutcome applyImportReview(
  List<LoyaltyCard> existing,
  ImportReview review,
) {
  final cards = List<LoyaltyCard>.of(existing);
  final usedIds = cards.map((card) => card.id).toSet();
  var added = 0;
  var updated = 0;

  void addCard(LoyaltyCard card) {
    cards.add(
      usedIds.add(card.id) ? card : card.copyWith(id: generateCardId()),
    );
    added++;
  }

  for (final entry in review.entries) {
    switch (entry.kind) {
      case ImportKind.alreadyHave:
        break;
      case ImportKind.newCard:
        if (entry.include) addCard(entry.incoming);
      case ImportKind.sameStore:
        if (entry.choice == SameStoreChoice.keepBoth) {
          addCard(entry.incoming);
        } else if (entry.choice == SameStoreChoice.update && entry.canUpdate) {
          final old = entry.existing;
          final index = old == null
              ? -1
              : cards.indexWhere((card) => card.id == old.id);

          if (old != null && index != -1) {
            final received = entry.incoming;

            cards[index] = LoyaltyCard(
              id: old.id,
              storeName: received.storeName,
              memberNumber: received.memberNumber,
              memberId: received.memberId.isNotEmpty
                  ? received.memberId
                  : old.memberId,
              barcodeFormat: received.barcodeFormat,
              notes: old.notes,
              logoDomain: received.logoDomain.isNotEmpty
                  ? received.logoDomain
                  : old.logoDomain,
              customColor: old.customColor,
            );
            updated++;
          }
        }
    }
  }

  return ImportOutcome(cards: cards, added: added, updated: updated);
}
