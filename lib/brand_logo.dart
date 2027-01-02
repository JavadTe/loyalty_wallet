import 'package:material_ui/material_ui.dart';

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

/// The address of a store's logo on logo.dev, or null when none can be asked
/// for: no key saved, no website known, or a key that must stay secret.
String? logoUrl({required String logoDomain, required String? logoKey}) {
  final key = logoKey?.trim() ?? '';
  final domain = logoDomain.trim().toLowerCase();

  if (key.isEmpty || domain.isEmpty) return null;

  // Secret keys (sk_) must never be put in an image address.
  if (key.startsWith('sk_')) return null;

  if (!RegExp(r'^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$').hasMatch(domain)) {
    return null;
  }

  return Uri(
    scheme: 'https',
    host: 'img.logo.dev',
    path: '/$domain',
    queryParameters: {
      'token': key,
      'size': '128',
      'format': 'png',
      'retina': 'true',
      'fallback': '404',
    },
  ).toString();
}

/// A circle that shows the store's logo when one is available, and the
/// store's initials otherwise (also while the logo loads, or if it fails).
class StoreLogoCircle extends StatelessWidget {
  final String storeName;
  final String logoDomain;
  final String? logoKey;
  final double size;
  final double fontSize;
  final Color textColor;

  const StoreLogoCircle({
    super.key,
    required this.storeName,
    this.logoDomain = '',
    this.logoKey,
    required this.size,
    required this.fontSize,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: textColor.withValues(alpha: 0.18),
      ),
      child: Text(
        cardInitials(storeName),
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    final url = logoUrl(logoDomain: logoDomain, logoKey: logoKey);

    if (url == null) return initials;

    return Stack(
      alignment: Alignment.center,
      children: [
        initials,
        SizedBox(
          width: size,
          height: size,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            // Show nothing until the logo has loaded, so the initials stay
            // visible while it loads and if it cannot be found.
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (frame == null) return const SizedBox.shrink();

              return DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: Padding(
                  padding: EdgeInsets.all(size * 0.16),
                  child: child,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}

class BrandLogo extends StatelessWidget {
  final String storeName;
  final String logoDomain;

  /// The user's own logo.dev publishable key. Without one, no logo is
  /// requested and nothing is sent over the network.
  final String? logoKey;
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
    this.logoKey,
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
                    StoreLogoCircle(
                      storeName: displayName,
                      logoDomain: logoDomain,
                      logoKey: logoKey,
                      size: fontSize * 1.9,
                      fontSize: fontSize * 0.85,
                      textColor: textColor,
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
