import 'package:flutter/painting.dart';

import 'brand_helper.dart';
import 'card_id.dart';
import 'loyalty_barcode_format.dart';

class LoyaltyCard {
  /// The version of the saved card format. It goes up when the saved form
  /// changes. Version 2 added [id] and [memberId]. Older records have no
  /// version and still load.
  static const formatVersion = 2;

  /// A random ID that stays the same when the card is edited, saved, shared or
  /// restored. Cards saved before IDs existed get one when they are loaded.
  final String id;
  final String storeName;

  /// The card number. This is the number drawn as the barcode.
  ///
  /// The saved field keeps its old name, `memberNumber`, so older files and
  /// saved cards still load.
  final String memberNumber;

  /// An optional second number, such as a member number printed on the card
  /// next to the card number. It is shown under the barcode and is never drawn
  /// as the barcode.
  final String memberId;
  final LoyaltyBarcodeFormat barcodeFormat;
  final String notes;
  final String logoDomain;

  /// A colour chosen by the user. When null the store's brand colour is used.
  final int? customColor;

  /// Creates a card. A new random [id] is made when none is given.
  LoyaltyCard({
    String? id,
    required this.storeName,
    required this.memberNumber,
    this.memberId = '',
    this.barcodeFormat = LoyaltyBarcodeFormat.code128,
    this.notes = '',
    this.logoDomain = '',
    this.customColor,
  }) : id = (id == null || id.trim().isEmpty) ? generateCardId() : id.trim();

  /// The number used for the barcode. Same as [memberNumber].
  String get cardNumber => memberNumber;

  /// The colour used to draw this card.
  Color get displayColor {
    final chosen = customColor;

    return chosen == null ? BrandHelper.getColor(storeName) : Color(chosen);
  }

  /// A copy with a different [id] or [notes]. Everything else stays the same.
  LoyaltyCard copyWith({String? id, String? notes}) {
    return LoyaltyCard(
      id: id ?? this.id,
      storeName: storeName,
      memberNumber: memberNumber,
      memberId: memberId,
      barcodeFormat: barcodeFormat,
      notes: notes ?? this.notes,
      logoDomain: logoDomain,
      customColor: customColor,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'formatVersion': formatVersion,
      'id': id,
      'storeName': storeName,
      'memberNumber': memberNumber,
      if (memberId.isNotEmpty) 'memberId': memberId,
      'barcodeFormat': barcodeFormat.name,
      'notes': notes,
      'logoDomain': logoDomain,
      if (customColor != null) 'customColor': customColor,
    };
  }

  /// Reads a card from saved or shared data.
  ///
  /// Older data may have no `id` (a new one is made), no `formatVersion`, and
  /// may still contain `barcodeNumber` and `cardColor`. Those two are ignored:
  /// the barcode always uses the card number, and the colour comes from the
  /// store or the person's own choice. Data from a newer version of the app is
  /// refused, so it is never changed by an older one.
  factory LoyaltyCard.fromJson(Map<String, dynamic> json) {
    final storeName = json['storeName'];
    final memberNumber = json['memberNumber'];

    if (storeName is! String || memberNumber is! String) {
      throw const FormatException('Card name and card number must be text.');
    }

    final version = json['formatVersion'];

    if (version != null) {
      if (version is! int) {
        throw const FormatException('Card format version must be a number.');
      }
      if (version > formatVersion) {
        throw const FormatException(
          'This card was saved by a newer version of the app.',
        );
      }
    }

    final id = json['id'];
    final memberId = json['memberId'];
    final notes = json['notes'];
    final logoDomain = json['logoDomain'];
    final customColor = json['customColor'];

    if (id != null && id is! String) {
      throw const FormatException('Card ID must be text.');
    }
    if (memberId != null && memberId is! String) {
      throw const FormatException('Member number must be text.');
    }
    if (notes != null && notes is! String) {
      throw const FormatException('Card notes must be text.');
    }
    if (logoDomain != null && logoDomain is! String) {
      throw const FormatException('Logo domain must be text.');
    }
    if (customColor != null && customColor is! int) {
      throw const FormatException('Custom colour must be a number.');
    }

    return LoyaltyCard(
      id: id,
      storeName: storeName,
      memberNumber: memberNumber,
      memberId: memberId ?? '',
      barcodeFormat: LoyaltyBarcodeFormat.fromStorage(
        json['barcodeFormat'] as String?,
      ),
      notes: notes ?? '',
      logoDomain: logoDomain ?? '',
      customColor: customColor,
    );
  }
}
