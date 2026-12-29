import 'package:flutter/painting.dart';

import 'brand_helper.dart';
import 'loyalty_barcode_format.dart';

class LoyaltyCard {
  final String storeName;
  final String memberNumber;
  final String barcodeNumber;
  final LoyaltyBarcodeFormat barcodeFormat;
  final int cardColor;
  final String notes;
  final String logoDomain;

  /// A colour chosen by the user. When null the store's brand colour is used.
  final int? customColor;

  LoyaltyCard({
    required this.storeName,
    required this.memberNumber,
    required this.barcodeNumber,
    this.barcodeFormat = LoyaltyBarcodeFormat.code128,
    required this.cardColor,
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
      'barcodeNumber': barcodeNumber,
      'barcodeFormat': barcodeFormat.name,
      'cardColor': cardColor,
      'notes': notes,
      'logoDomain': logoDomain,
      if (customColor != null) 'customColor': customColor,
    };
  }

  factory LoyaltyCard.fromJson(Map<String, dynamic> json) {
    final storeName = json['storeName'];
    final memberNumber = json['memberNumber'];

    if (storeName is! String || memberNumber is! String) {
      throw const FormatException('Card name and member number must be text.');
    }

    final barcodeNumber = json['barcodeNumber'];
    final cardColor = json['cardColor'];
    final notes = json['notes'];
    final logoDomain = json['logoDomain'];
    final customColor = json['customColor'];

    if (barcodeNumber != null && barcodeNumber is! String) {
      throw const FormatException('Barcode number must be text.');
    }
    if (cardColor != null && cardColor is! int) {
      throw const FormatException('Card colour must be a number.');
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
      storeName: storeName,
      memberNumber: memberNumber,
      barcodeNumber: memberNumber,
      barcodeFormat: LoyaltyBarcodeFormat.fromStorage(
        json['barcodeFormat'] as String?,
      ),
      cardColor: cardColor ?? 0xFF222222,
      notes: notes ?? '',
      logoDomain: logoDomain ?? '',
      customColor: customColor,
    );
  }
}
