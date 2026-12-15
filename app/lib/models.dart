const conditions = {
  'NEW': 'Brand new',
  'LIKE_NEW': 'Like new',
  'GOOD': 'Good',
  'FAIR': 'Fair',
  'FOR_PARTS': 'For parts',
};

class AppUser {
  AppUser.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        fullName = j['fullName'],
        email = j['email'],
        phone = j['phone'],
        city = j['city'],
        isAdmin = j['role'] == 'ADMIN',
        blocked = j['blocked'];

  final int id;
  final String fullName, email, phone;
  final String? city;
  final bool isAdmin, blocked;
}

class Category {
  Category.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'];

  final int id;
  final String name;
}

class ListingImage {
  ListingImage.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        url = j['url'];

  final int id;
  final String url;
}

class Listing {
  Listing.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        sellerId = j['sellerId'],
        sellerName = j['sellerName'],
        categoryId = j['categoryId'],
        category = j['category'],
        name = j['name'],
        itemType = j['itemType'],
        brand = j['brand'],
        condition = j['condition'],
        usageDetails = j['usageDetails'],
        description = j['description'],
        price = (j['price'] as num).toDouble(),
        negotiable = j['negotiable'],
        city = j['city'],
        contactPhone = j['contactPhone'],
        contactEmail = j['contactEmail'],
        whatsapp = j['whatsapp'],
        status = j['status'],
        featured = j['featured'],
        views = j['views'],
        createdAt = DateTime.parse(j['createdAt']),
        images = [for (final i in j['images']) ListingImage.fromJson(i)],
        favorite = j['favorite'],
        latitude = (j['latitude'] as num?)?.toDouble(),
        longitude = (j['longitude'] as num?)?.toDouble();

  final int id, sellerId, categoryId, views;
  final String sellerName, category, name, itemType, condition, city, contactPhone, status;
  final String? brand, usageDetails, description, contactEmail;
  final double price;
  final double? latitude, longitude;
  final bool negotiable, whatsapp, featured;
  final DateTime createdAt;
  final List<ListingImage> images;
  bool favorite;

  String get priceText {
    final fixed = price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return 'SAR ${[whole, ...parts.skip(1)].join('.')}';
  }
}

class Paged<T> {
  Paged(this.items, this.hasMore);
  final List<T> items;
  final bool hasMore;
}
