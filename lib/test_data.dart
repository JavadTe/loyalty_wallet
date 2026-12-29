import 'brand_helper.dart';
import 'loyalty_card.dart';

class TestData {
  static List<LoyaltyCard> cards() {
    return [
      _card(
        storeName: 'Flybuys',
        memberNumber: 'TEST-FLYBUYS-0001',
        notes: 'Main Flybuys card.',
      ),
      _card(
        storeName: 'Everyday Rewards',
        memberNumber: 'TEST-EVERYDAY-0002',
        notes: 'Use at Woolworths.',
      ),
      _card(
        storeName: 'IKEA',
        memberNumber: 'TEST-IKEA-0003',
        notes: 'IKEA Family card.',
      ),
      _card(
        storeName: 'Myer',
        memberNumber: 'TEST-MYER-0004',
        notes: 'Myer One card.',
      ),
      _card(storeName: 'Kmart', memberNumber: 'TEST-KMART-0005'),
      _card(storeName: 'Target', memberNumber: 'TEST-TARGET-0006'),
      _card(storeName: 'Big W', memberNumber: 'TEST-BIGW-0007'),
    ];
  }

  static LoyaltyCard _card({
    required String storeName,
    required String memberNumber,
    String notes = '',
  }) {
    return LoyaltyCard(
      storeName: storeName,
      memberNumber: memberNumber,
      barcodeNumber: memberNumber,
      cardColor: BrandHelper.getBrandColor(storeName),
      notes: notes,
      logoDomain: BrandHelper.getKnownDomain(storeName) ?? '',
    );
  }
}
