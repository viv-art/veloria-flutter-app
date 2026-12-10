class ShopProduct {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final String audience;
  final List<String> imageUrls;
  final String brand;
  final String size;
  final String condition;
  final int stock;
  final DateTime createdAt;

  final String sellerUid;
  final String sellerName;
  final String storeName;
  final String storeDescription;
  final String storeCategory;
  final String storeLocation;
  final String sellerImage;

  ShopProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.audience,
    required this.imageUrls,
    required this.brand,
    required this.size,
    required this.condition,
    required this.stock,
    required this.createdAt,
    required this.sellerUid,
    required this.sellerName,
    required this.storeName,
    required this.storeDescription,
    required this.storeCategory,
    required this.storeLocation,
    required this.sellerImage,
  });

  factory ShopProduct.fromJson(Map<String, dynamic> json) {
    final rawImages = json['image_urls'];

    List<String> images = [];

    if (rawImages is List) {
      images = rawImages
          .map((image) => image.toString())
          .where((image) => image.isNotEmpty)
          .toList();
    }

    if (images.isEmpty &&
        json['image_url'] != null &&
        json['image_url'].toString().isNotEmpty) {
      images.add(json['image_url'].toString());
    }

    return ShopProduct(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0,
      category: json['category']?.toString() ?? 'Other',
      audience: json['audience']?.toString() ?? 'Both',
      imageUrls: images,
      brand: json['brand']?.toString() ?? 'Unbranded',
      size: json['size']?.toString() ?? 'One size',
      condition: json['item_condition']?.toString() ??
          json['condition']?.toString() ??
          'Good',
      stock: int.tryParse(json['stock'].toString()) ?? 0,
      createdAt: DateTime.tryParse(
        json['created_at']?.toString() ?? '',
      ) ?? DateTime.fromMillisecondsSinceEpoch(0),
      sellerUid: json['seller_uid']?.toString() ?? '',
      sellerName: json['seller_name']?.toString() ?? '',
      storeName: json['store_name']?.toString() ?? '',
      storeDescription: json['store_description']?.toString() ?? '',
      storeCategory: json['store_category']?.toString() ?? '',
      storeLocation: json['store_location']?.toString() ?? '',
      sellerImage: json['seller_image']?.toString() ?? '',
    );
  }

  // Compatibility getters for the existing buyer interface.
  String get image => imageUrls.isNotEmpty ? imageUrls.first : '';

  List<String> get sizes => size.isNotEmpty ? [size] : [];
}