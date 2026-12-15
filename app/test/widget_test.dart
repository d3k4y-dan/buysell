import 'package:buysell/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('price is grouped and shown in SAR', () {
    final listing = Listing.fromJson({
      'id': 1, 'sellerId': 1, 'sellerName': 'A', 'categoryId': 1, 'category': 'Mobiles',
      'name': 'Phone', 'itemType': 'Phone', 'condition': 'GOOD', 'price': 1234567.5,
      'negotiable': false, 'city': 'Riyadh', 'contactPhone': '12345678', 'whatsapp': false,
      'status': 'ACTIVE', 'featured': false, 'views': 0,
      'createdAt': '2026-01-01T00:00:00Z', 'images': [], 'favorite': false,
    });
    expect(listing.priceText, 'SAR 1,234,567.50');
  });
}
