import 'package:flutter/material.dart';

import 'brand_helper.dart';

/// Up to two capital letters that stand in for a logo.
///
/// Two or more words give the first letter of the first two words
/// ("Big W" -> "BW"). A single word gives its first letter ("Flybuys" -> "F").
String cardInitials(String storeName) {
  final words = storeName
      .trim()
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();

  if (words.isEmpty) {
    return '?';
  }

  if (words.length == 1) {
    return words.first[0].toUpperCase();
  }

  return (words[0][0] + words[1][0]).toUpperCase();
}

class BrandLogo extends StatelessWidget {
  final String storeName;
  final String logoDomain;
  final double width;
  final double height;
  final double fontSize;

  /// The colour the logo is drawn on. It decides whether the text is black or
  /// white. When null the store's brand colour is assumed.
  final Color? backgroundColor;

  /// Shows the initials in a circle above the store name.
  final bool showMonogram;

  const BrandLogo({
    super.key,
    required this.storeName,
    this.logoDomain = '',
    required this.width,
    required this.height,
    required this.fontSize,
    this.backgroundColor,
    this.showMonogram = false,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = storeName.trim().isEmpty ? 'STORE' : storeName.trim();
    return _storeNameLogo(displayName);
  }

  Widget _storeNameLogo(String displayName) {
    final brandColor = backgroundColor ?? BrandHelper.getColor(displayName);
    final textColor =
        ThemeData.estimateBrightnessForColor(brandColor) == Brightness.light
        ? Colors.black
        : Colors.white;

    final nameText = Text(
      displayName.toUpperCase(),
      textAlign: TextAlign.center,
      style: TextStyle(
        color: textColor,
        fontSize: showMonogram ? fontSize * 0.6 : fontSize,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.1,
      ),
    );

    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: showMonogram
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: fontSize * 1.9,
                      height: fontSize * 1.9,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: textColor.withValues(alpha: 0.18),
                      ),
                      child: Text(
                        cardInitials(displayName),
                        style: TextStyle(
                          color: textColor,
                          fontSize: fontSize * 0.85,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: fontSize * 0.25),
                    nameText,
                  ],
                )
              : nameText,
        ),
      ),
    );
  }
}
