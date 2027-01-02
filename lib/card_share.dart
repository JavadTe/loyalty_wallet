import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'brand_helper.dart';
import 'card_id.dart';
import 'loyalty_card.dart';

/// A problem with a shared card file that can be shown to the user.
class CardShareException implements Exception {
  final String message;

  const CardShareException(this.message);

  @override
  String toString() => message;
}

/// Reads and writes passphrase-protected card files.
///
/// File layout: a JSON envelope holding the key-derivation settings and the
/// AES-256-GCM encrypted card list. The passphrase is never stored in the file.
class CardShareCodec {
  static const formatName = 'loyalty_wallet_share';
  static const formatVersion = 1;

  /// The version of the card data inside the encrypted file. Files made before
  /// this existed have none and still open.
  static const payloadFormatVersion = LoyaltyCard.formatVersion;
  static const fileExtension = 'lwallet';
  static const defaultFileName = 'loyalty-cards.$fileExtension';

  /// The shortest passphrase accepted for a new file. Files made earlier with
  /// shorter ones still open: the length is only checked when a file is made.
  static const minPassphraseLength = 12;

  /// The key-derivation rounds used for new files (the current OWASP advice
  /// for PBKDF2-HMAC-SHA256). Each file stores its own count, so files made
  /// with the earlier 200,000 rounds still open.
  static const defaultIterations = 600000;
  static const maxFileBytes = 5 * 1024 * 1024;

  /// The most cards one file may hold. More than this is not a real wallet.
  static const maxCards = 500;

  static const _minIterations = 10000;
  static const _maxIterations = 2000000;
  static const _saltLength = 16;

  static List<int> get _associatedData =>
      utf8.encode('$formatName:$formatVersion');

  /// Encrypts [cards] with [passphrase].
  ///
  /// Key derivation is slow on purpose, so it runs in a background isolate
  /// unless [useIsolate] is false (used by tests).
  static Future<Uint8List> encode(
    List<LoyaltyCard> cards,
    String passphrase, {
    int iterations = defaultIterations,
    bool useIsolate = true,
  }) async {
    if (passphrase.length < minPassphraseLength) {
      throw const CardShareException(
        'The passphrase must be at least $minPassphraseLength characters.',
      );
    }

    final cardJson = cards.map((card) => card.toJson()).toList();

    if (!useIsolate) {
      return _encode(cardJson, passphrase, iterations);
    }

    return await Isolate.run(() => _encode(cardJson, passphrase, iterations));
  }

  /// True when [bytes] look like a Loyalty Wallet card file. This reads only
  /// the plain outer wrapper, so it needs no passphrase and never opens the
  /// encrypted cards. A file that fails this is not worth asking about.
  static bool looksLikeCardFile(List<int> bytes) {
    if (bytes.isEmpty || bytes.length > maxFileBytes) return false;

    try {
      final decoded = jsonDecode(utf8.decode(bytes));

      return decoded is Map<String, dynamic> && decoded['format'] == formatName;
    } catch (_) {
      return false;
    }
  }

  /// Decrypts a file made by [encode].
  ///
  /// Throws [CardShareException] for a wrong passphrase, a damaged file, or a
  /// file that is not a Loyalty Wallet card file.
  static Future<List<LoyaltyCard>> decode(
    List<int> bytes,
    String passphrase, {
    bool useIsolate = true,
  }) async {
    final result = await decodeDetailed(
      bytes,
      passphrase,
      useIsolate: useIsolate,
    );

    return result.cards;
  }

  /// Like [decode], but also says how many cards in the file could not be
  /// read and were left out.
  static Future<({List<LoyaltyCard> cards, int skipped})> decodeDetailed(
    List<int> bytes,
    String passphrase, {
    bool useIsolate = true,
  }) async {
    if (bytes.length > maxFileBytes) {
      throw const CardShareException(
        'This file is too large to be a card file.',
      );
    }

    final Uint8List data = Uint8List.fromList(bytes);

    final List<Map<String, dynamic>> cardJson;

    if (useIsolate) {
      cardJson = await Isolate.run(() => _decode(data, passphrase));
    } else {
      cardJson = await _decode(data, passphrase);
    }

    final cards = <LoyaltyCard>[];
    var skipped = 0;

    for (final json in cardJson) {
      try {
        cards.add(LoyaltyCard.fromJson(json));
      } on FormatException {
        // Skip a single malformed card rather than rejecting the whole file.
        skipped++;
      }
    }

    return (cards: cards, skipped: skipped);
  }
}

Future<Uint8List> _encode(
  List<Map<String, dynamic>> cardJson,
  String passphrase,
  int iterations,
) async {
  final random = Random.secure();
  final salt = List<int>.generate(
    CardShareCodec._saltLength,
    (_) => random.nextInt(256),
  );

  final algorithm = AesGcm.with256bits();
  final key = await _deriveKey(passphrase, salt, iterations);
  final nonce = algorithm.newNonce();

  final box = await algorithm.encrypt(
    utf8.encode(
      jsonEncode({
        'formatVersion': CardShareCodec.payloadFormatVersion,
        'cards': cardJson,
      }),
    ),
    secretKey: key,
    nonce: nonce,
    aad: CardShareCodec._associatedData,
  );

  final envelope = {
    'format': CardShareCodec.formatName,
    'version': CardShareCodec.formatVersion,
    'kdf': 'pbkdf2-hmac-sha256',
    'iterations': iterations,
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'cipherText': base64Encode(box.cipherText),
    'mac': base64Encode(box.mac.bytes),
  };

  return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
}

Future<List<Map<String, dynamic>>> _decode(
  Uint8List bytes,
  String passphrase,
) async {
  const notACardFile = CardShareException(
    'This is not a Loyalty Wallet card file.',
  );

  final Map<String, dynamic> envelope;
  final List<int> salt;
  final List<int> nonce;
  final List<int> cipherText;
  final List<int> mac;
  final int iterations;

  try {
    final decoded = jsonDecode(utf8.decode(bytes));

    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != CardShareCodec.formatName) {
      throw notACardFile;
    }

    envelope = decoded;

    if (envelope['version'] != CardShareCodec.formatVersion) {
      throw const CardShareException(
        'This file was made by a newer version of the app. '
        'Update the app and try again.',
      );
    }

    final rawIterations = envelope['iterations'];

    if (rawIterations is! int ||
        rawIterations < CardShareCodec._minIterations ||
        rawIterations > CardShareCodec._maxIterations) {
      throw notACardFile;
    }

    iterations = rawIterations;
    salt = base64Decode(envelope['salt'] as String);
    nonce = base64Decode(envelope['nonce'] as String);
    cipherText = base64Decode(envelope['cipherText'] as String);
    mac = base64Decode(envelope['mac'] as String);
  } on CardShareException {
    rethrow;
  } on FormatException {
    throw notACardFile;
  } on TypeError {
    throw notACardFile;
  }

  final algorithm = AesGcm.with256bits();
  final key = await _deriveKey(passphrase, salt, iterations);

  final List<int> clearText;

  try {
    clearText = await algorithm.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
      aad: CardShareCodec._associatedData,
    );
  } on SecretBoxAuthenticationError {
    throw const CardShareException('Wrong passphrase, or the file is damaged.');
  } on ArgumentError {
    throw notACardFile;
  }

  try {
    final payload = jsonDecode(utf8.decode(clearText));
    final payloadMap = payload as Map<String, dynamic>;
    final payloadVersion = payloadMap['formatVersion'];

    if (payloadVersion != null) {
      if (payloadVersion is! int) {
        throw notACardFile;
      }
      if (payloadVersion > CardShareCodec.payloadFormatVersion) {
        throw const CardShareException(
          'This file was made by a newer version of the app. '
          'Update the app and try again.',
        );
      }
    }

    final cards = payloadMap['cards'] as List<dynamic>;

    if (cards.length > CardShareCodec.maxCards) {
      throw const CardShareException('This file has too many cards.');
    }

    // An entry that is not an object is kept as an empty card, which fails
    // the card check later and is counted as skipped.
    return [
      for (final card in cards)
        card is Map<String, dynamic> ? card : <String, dynamic>{},
    ];
  } on FormatException {
    throw notACardFile;
  } on TypeError {
    throw notACardFile;
  }
}

Future<SecretKey> _deriveKey(
  String passphrase,
  List<int> salt,
  int iterations,
) {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  );

  return pbkdf2.deriveKeyFromPassword(password: passphrase, nonce: salt);
}

/// Cards from a shared file, split by whether they can be added.
class CardImportPlan {
  final List<LoyaltyCard> cardsToAdd;
  final List<LoyaltyCard> duplicates;

  const CardImportPlan({required this.cardsToAdd, required this.duplicates});
}

/// Applies the same cleaning as when cards are loaded from storage, so an
/// imported card looks and behaves like one added by hand.
LoyaltyCard normaliseImportedCard(LoyaltyCard card) {
  final memberNumber = card.memberNumber.trim();
  final matchedStore = BrandHelper.findStoreByName(card.storeName);

  return LoyaltyCard(
    id: card.id,
    storeName: matchedStore?.name ?? card.storeName.trim(),
    memberNumber: memberNumber,
    memberId: card.memberId.trim(),
    barcodeFormat: card.barcodeFormat,
    notes: card.notes,
    logoDomain: card.logoDomain.trim().isNotEmpty
        ? card.logoDomain.trim()
        : matchedStore?.domain ?? '',
    customColor: card.customColor,
  );
}

/// Decides which imported cards are new. A card whose card number already
/// exists, or appears twice in the file, is reported as a duplicate and never
/// replaces an existing card. Cards without a card number are ignored. A new
/// card keeps its ID from the file, unless that ID is already used by another
/// card in the wallet, in which case it gets a fresh one.
CardImportPlan planCardImport({
  required List<LoyaltyCard> existing,
  required List<LoyaltyCard> incoming,
}) {
  final knownNumbers = existing.map((card) => card.memberNumber.trim()).toSet();
  final knownIds = existing.map((card) => card.id).toSet();
  final cardsToAdd = <LoyaltyCard>[];
  final duplicates = <LoyaltyCard>[];

  for (final rawCard in incoming) {
    final card = normaliseImportedCard(rawCard);

    if (card.memberNumber.isEmpty || card.storeName.isEmpty) {
      continue;
    }

    if (knownNumbers.add(card.memberNumber)) {
      cardsToAdd.add(
        knownIds.add(card.id) ? card : card.copyWith(id: generateCardId()),
      );
    } else {
      duplicates.add(card);
    }
  }

  return CardImportPlan(cardsToAdd: cardsToAdd, duplicates: duplicates);
}

/// Finds the card in [cards] that already uses [cardNumber]. The store does
/// not matter: a card number can belong to only one card, so a number pasted
/// into a second card by mistake is caught. [ignoreCard] is skipped, so a
/// card being edited does not clash with itself. Blank numbers never match.
LoyaltyCard? findCardUsingNumber(
  List<LoyaltyCard> cards,
  String cardNumber, {
  LoyaltyCard? ignoreCard,
}) {
  final cleaned = cardNumber.trim();

  if (cleaned.isEmpty) {
    return null;
  }

  for (final card in cards) {
    if (ignoreCard != null && card == ignoreCard) {
      continue;
    }

    if (card.memberNumber.trim() == cleaned) {
      return card;
    }
  }

  return null;
}

/// The message shown when a card number is already used by [existing].
String duplicateCardNumberMessage(LoyaltyCard existing) {
  final store = existing.storeName.trim();

  if (store.isEmpty) {
    return 'This card number is already used by another card.';
  }

  return 'This card number is already used by $store.';
}
