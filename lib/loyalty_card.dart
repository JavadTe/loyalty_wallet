import 'package:flutter/painting.dart';

import 'brand_helper.dart';
import 'loyalty_barcode_format.dart';

class LoyaltyCard {
  final String storeName;
  final String memberNumber;
  final LoyaltyBarcodeFormat barcodeFormat;
  final String notes;
  final String logoDomain;

  /// A colour chosen by the user. When null the store's brand colour is used.
  final int? customColor;

  LoyaltyCard({
    required this.storeName,
    required this.memberNumber,
    this.barcodeFormat = LoyaltyBarcodeFormat.code128,
    this.notes = '',
    this.logoDomain = '',
    this.customColor,
  });

  /// The colour used to draw this card.
  Color get displayColor {
    final chosen = customColor;

    return chosen == null ? BrandHelper.getColor(storeName) : Color(chosen);
  }

  Map<String, dynamic> toJson() {
    return {
      'storeName': storeName,
      'memberNumber': memberNumber,
      'barcodeFormat': barcodeFormat.name,
      'notes': notes,
      'logoDomain': logoDomain,
      if (customColor != null) 'customColor': customColor,
    };
  }

  /// Reads a card from saved or shared data.
  ///
  /// Older files may still contain `barcodeNumber` and `cardColor`. They are
  /// ignored: the barcode always uses the member number, and the colour comes
  /// from the store or the person's own choice.
  factory LoyaltyCard.fromJson(Map<String, dynamic> json) {
    final storeName = json['storeName'];
    final memberNumber = json['memberNumber'];

    if (storeName is! String || memberNumber is! String) {
      throw const FormatException('Card name and member number must be text.');
    }

    final notes = json['notes'];
    final logoDomain = json['logoDomain'];
    final customColor = json['customColor'];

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
      storeName: storeName,
      memberNumber: memberNumber,
      barcodeFormat: LoyaltyBarcodeFormat.fromStorage(
        json['barcodeFormat'] as String?,
      ),
      notes: notes ?? '',
      logoDomain: logoDomain ?? '',
      customColor: customColor,
    );
  }
}
