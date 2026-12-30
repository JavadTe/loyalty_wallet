import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/brand_helper.dart';
import 'package:loyalty_wallet/store_brand.dart';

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

  group('BrandHelper store list', () {
    test('finds Kitchen Warehouse and its website', () {
      expect(
        BrandHelper.getKnownDomain('Kitchen Warehouse'),
        'kitchenwarehouse.com.au',
      );
      expect(
        BrandHelper.getKnownDomain('kitchenwarehouse'),
        'kitchenwarehouse.com.au',
      );
    });

    test('the list has no duplicate names or websites', () {
      final names = availableStores.map((s) => s.name.toLowerCase()).toList();
      final domains = availableStores.map((s) => s.domain).toList();

      expect(names.toSet().length, names.length);
      expect(domains.toSet().length, domains.length);
    });

    test('every store has a plain website address', () {
      for (final store in availableStores) {
        expect(
          BrandHelper.cleanDomain(store.domain),
          store.domain,
          reason: store.name,
        );
      }
    });

    test('search finds a store by part of its name', () {
      final kitchen = availableStores.firstWhere(
        (s) => s.name == 'Kitchen Warehouse',
      );

      expect(BrandHelper.storeMatchesSearch(kitchen, 'kitchen'), isTrue);
      expect(BrandHelper.storeMatchesSearch(kitchen, 'bunnings'), isFalse);
    });

    test('existing stores still match the same way', () {
      expect(BrandHelper.getKnownDomain('Coles'), 'coles.com.au');
      expect(BrandHelper.getKnownDomain('Shell Coles Express'), 'shell.com.au');
      expect(BrandHelper.getKnownDomain('Woolies'), 'woolworths.com.au');
    });
  });

  group('BrandHelper cleanDomain', () {
    test('keeps a plain address', () {
      expect(
        BrandHelper.cleanDomain('kitchenwarehouse.com.au'),
        'kitchenwarehouse.com.au',
      );
    });

    test('removes https, www, path, query and port', () {
      expect(
        BrandHelper.cleanDomain(
          '  HTTPS://www.Kitchenwarehouse.com.au/shop?x=1  ',
        ),
        'kitchenwarehouse.com.au',
      );
      expect(BrandHelper.cleanDomain('example.com:8080/a'), 'example.com');
    });

    test('returns empty for blank or invalid text', () {
      expect(BrandHelper.cleanDomain(''), '');
      expect(BrandHelper.cleanDomain('   '), '');
      expect(BrandHelper.cleanDomain('hello world'), '');
      expect(BrandHelper.cleanDomain('nodots'), '');
      expect(BrandHelper.cleanDomain('-bad.com'), '');
      expect(BrandHelper.cleanDomain('a..com'), '');
    });
  });
}
