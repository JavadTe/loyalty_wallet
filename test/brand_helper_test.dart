import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/brand_helper.dart';

void main() {
  group('BrandHelper getBrandColor', () {
    test('returns blue for Flybuys', () {
      final color = BrandHelper.getBrandColor('Flybuys');

      expect(color, 0xFF0055A6);
    });

    test('returns orange for Everyday Rewards', () {
      final color = BrandHelper.getBrandColor('Everyday Rewards');

      expect(color, 0xFFFF6600);
    });

    test('returns dark charcoal for Myer', () {
      final color = BrandHelper.getBrandColor('Myer');

      expect(color, 0xFF111111);
    });

    test('returns blue for IKEA', () {
      final color = BrandHelper.getBrandColor('IKEA');

      expect(color, 0xFF0058A3);
    });

    test('returns dark grey for unknown store', () {
      final color = BrandHelper.getBrandColor('Random Shop');

      expect(color, 0xFF222222);
    });
  });

  group('BrandHelper known domains', () {
    test('returns domain for Kmart', () {
      final domain = BrandHelper.getKnownDomain('Kmart');

      expect(domain, 'kmart.com.au');
    });

    test('returns null for unknown store', () {
      final domain = BrandHelper.getKnownDomain('Random Shop');

      expect(domain, null);
    });
  });
}
