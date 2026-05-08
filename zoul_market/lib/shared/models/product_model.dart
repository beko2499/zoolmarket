/// موديل المنتج
class ProductModel {
  final String id;
  final String name;
  final String description;
  final double price;
  final List<String> images;
  final String categoryId;
  final String merchantId;
  final String merchantName;
  final String? city;
  final double rating;
  final int stock;
  final bool isActive;
  final bool isNegotiable;
  final bool merchantVerified;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.categoryId,
    required this.merchantId,
    required this.merchantName,
    this.city,
    this.rating = 0,
    this.stock = 0,
    this.isActive = true,
    this.isNegotiable = true,
    this.merchantVerified = false,
    required this.createdAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      images: List<String>.from(json['images'] ?? []),
      categoryId: json['categoryId'] ?? json['category'] ?? '',
      merchantId: json['merchantId'] ?? '',
      merchantName: json['merchantName'] ?? '',
      city: json['city'],
      rating: (json['rating'] ?? 0).toDouble(),
      stock: json['stock'] ?? 0,
      isActive: json['isActive'] ?? true,
      isNegotiable: json['isNegotiable'] ?? true,
      merchantVerified: json['merchantVerified'] ?? false,
      createdAt: _parseDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'images': images,
      'categoryId': categoryId,
      'merchantId': merchantId,
      'merchantName': merchantName,
      'city': city,
      'rating': rating,
      'stock': stock,
      'isActive': isActive,
      'isNegotiable': isNegotiable,
      'merchantVerified': merchantVerified,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // Keep backward compatibility
  Map<String, dynamic> toMap() => toJson();

  ProductModel copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    List<String>? images,
    String? categoryId,
    String? merchantId,
    String? merchantName,
    String? city,
    double? rating,
    int? stock,
    bool? isActive,
    bool? isNegotiable,
    bool? merchantVerified,
    DateTime? createdAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      images: images ?? this.images,
      categoryId: categoryId ?? this.categoryId,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName ?? this.merchantName,
      city: city ?? this.city,
      rating: rating ?? this.rating,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      merchantVerified: merchantVerified ?? this.merchantVerified,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// التصنيفات
class CategoryModel {
  final String id;
  final String name;
  final String icon;
  final int productCount;

  CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    this.productCount = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? '',
      productCount: json['productCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'icon': icon,
      'productCount': productCount,
    };
  }
}

/// Helper to parse dates from JSON (ISO string or Firestore Timestamp)
DateTime _parseDate(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  // Handle Firestore Timestamp-like objects
  if (value is Map && value['_seconds'] != null) {
    return DateTime.fromMillisecondsSinceEpoch(value['_seconds'] * 1000);
  }
  return DateTime.now();
}
