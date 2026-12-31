import 'loyalty_card.dart';

/// All the cards in a wallet at one moment, with a version counter.
///
/// The counter goes up by one every time the wallet changes. Later steps of
/// home sync use it to tell which copy is newer and to refuse an older copy
/// that someone replays. This class only holds and reads the data. It does not
/// save anything.
class WalletSnapshot {
  /// The version of the snapshot format. It matches the card format.
  static const formatVersion = LoyaltyCard.formatVersion;

  final List<LoyaltyCard> cards;

  /// Goes up by one each time the wallet changes. Starts at 0.
  final int version;

  /// When this snapshot was made, in UTC.
  final DateTime updatedAt;

  WalletSnapshot({
    required List<LoyaltyCard> cards,
    this.version = 0,
    DateTime? updatedAt,
  }) : cards = List.unmodifiable(cards),
       updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  /// The snapshot after the wallet changes to [newCards]. The counter goes up
  /// by one.
  WalletSnapshot next(List<LoyaltyCard> newCards, {DateTime? now}) {
    return WalletSnapshot(
      cards: newCards,
      version: version + 1,
      updatedAt: now,
    );
  }

  /// True when this snapshot has a higher counter than [other].
  bool isNewerThan(WalletSnapshot other) => version > other.version;

  Map<String, dynamic> toJson() {
    return {
      'formatVersion': formatVersion,
      'version': version,
      'updatedAt': updatedAt.toIso8601String(),
      'cards': cards.map((card) => card.toJson()).toList(),
    };
  }

  /// Reads a snapshot. Unlike a shared file, a snapshot is all or nothing: one
  /// bad card makes the whole snapshot fail, so a damaged copy never replaces a
  /// good one. Throws [FormatException] for anything it cannot trust.
  factory WalletSnapshot.fromJson(Map<String, dynamic> json) {
    final format = json['formatVersion'];

    if (format != null) {
      if (format is! int) {
        throw const FormatException('Snapshot format must be a number.');
      }
      if (format > formatVersion) {
        throw const FormatException(
          'This snapshot was made by a newer version of the app.',
        );
      }
    }

    final version = json['version'] ?? 0;

    if (version is! int || version < 0) {
      throw const FormatException('Snapshot version must be a whole number.');
    }

    final updatedText = json['updatedAt'];
    DateTime? updatedAt;

    if (updatedText != null) {
      if (updatedText is! String) {
        throw const FormatException('Snapshot time must be text.');
      }
      updatedAt = DateTime.tryParse(updatedText);
      if (updatedAt == null) {
        throw const FormatException('Snapshot time is not a valid date.');
      }
    }

    final rawCards = json['cards'];

    if (rawCards is! List) {
      throw const FormatException('Snapshot cards must be a list.');
    }

    final cards = <LoyaltyCard>[];

    for (final raw in rawCards) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('A snapshot card is not an object.');
      }
      cards.add(LoyaltyCard.fromJson(raw));
    }

    return WalletSnapshot(
      cards: cards,
      version: version,
      updatedAt:
          updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}
