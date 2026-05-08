/// حالات الطلب
enum OrderStatus {
  pending,    // قيد الانتظار
  paid,       // مدفوع
  pickup,     // قيد الاستلام من التاجر
  delivering, // في الطريق
  delivered,  // تم التسليم
  cancelled,  // ملغي
}

/// Helper to parse dates from JSON
DateTime _parseDate(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  if (value is Map && value['_seconds'] != null) {
    return DateTime.fromMillisecondsSinceEpoch(value['_seconds'] * 1000);
  }
  return DateTime.now();
}

DateTime? _parseDateNullable(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is Map && value['_seconds'] != null) {
    return DateTime.fromMillisecondsSinceEpoch(value['_seconds'] * 1000);
  }
  return null;
}

/// موديل الطلب
class OrderModel {
  final String id;
  final String oderId;
  final String userId;
  final String? userName;
  final String? userPhone;
  final String merchantId;
  final String? courierId;
  final List<OrderItem> items;
  final double totalPrice;
  final double? negotiatedPrice;
  final double? deliveryPrice;
  final OrderStatus status;
  final DeliveryInfo? deliveryInfo;
  final String? pickupBarcode;
  final String? deliveryBarcode;
  final bool isPrepared;
  final DateTime createdAt;
  final DateTime? paidAt;
  final DateTime? deliveredAt;

  OrderModel({
    required this.id,
    required this.oderId,
    required this.userId,
    this.userName,
    this.userPhone,
    required this.merchantId,
    this.courierId,
    required this.items,
    required this.totalPrice,
    this.negotiatedPrice,
    this.deliveryPrice,
    required this.status,
    this.deliveryInfo,
    this.pickupBarcode,
    this.deliveryBarcode,
    this.isPrepared = false,
    required this.createdAt,
    this.paidAt,
    this.deliveredAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> data) {
    return OrderModel(
      id: data['_id'] ?? data['id'] ?? '',
      oderId: data['orderId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'],
      userPhone: data['userPhone'],
      merchantId: data['merchantId'] ?? '',
      courierId: data['courierId'],
      items: (data['items'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromMap(e))
              .toList() ??
          [],
      totalPrice: (data['totalPrice'] ?? 0).toDouble(),
      negotiatedPrice: data['negotiatedPrice']?.toDouble(),
      deliveryPrice: data['deliveryPrice']?.toDouble(),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => OrderStatus.pending,
      ),
      deliveryInfo: data['deliveryInfo'] != null
          ? DeliveryInfo.fromMap(data['deliveryInfo'])
          : null,
      pickupBarcode: data['pickupBarcode'],
      deliveryBarcode: data['deliveryBarcode'],
      isPrepared: data['isPrepared'] ?? false,
      createdAt: _parseDate(data['createdAt']),
      paidAt: _parseDateNullable(data['paidAt']),
      deliveredAt: _parseDateNullable(data['deliveredAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': oderId,
      'userId': userId,
      'userName': userName,
      'userPhone': userPhone,
      'merchantId': merchantId,
      'courierId': courierId,
      'items': items.map((e) => e.toMap()).toList(),
      'totalPrice': totalPrice,
      'negotiatedPrice': negotiatedPrice,
      'deliveryPrice': deliveryPrice,
      'status': status.name,
      'deliveryInfo': deliveryInfo?.toMap(),
      'pickupBarcode': pickupBarcode,
      'deliveryBarcode': deliveryBarcode,
      'isPrepared': isPrepared,
      'createdAt': createdAt.toIso8601String(),
      'paidAt': paidAt?.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
    };
  }

  /// السعر النهائي (المفاوض عليه أو الأصلي)
  double get finalPrice => negotiatedPrice ?? totalPrice;

  OrderModel copyWith({
    String? id,
    String? oderId,
    String? userId,
    String? userName,
    String? userPhone,
    String? merchantId,
    String? courierId,
    List<OrderItem>? items,
    double? totalPrice,
    double? negotiatedPrice,
    double? deliveryPrice,
    OrderStatus? status,
    DeliveryInfo? deliveryInfo,
    String? pickupBarcode,
    String? deliveryBarcode,
    bool? isPrepared,
    DateTime? createdAt,
    DateTime? paidAt,
    DateTime? deliveredAt,
  }) {
    return OrderModel(
      id: id ?? this.id,
      oderId: oderId ?? this.oderId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      merchantId: merchantId ?? this.merchantId,
      courierId: courierId ?? this.courierId,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      negotiatedPrice: negotiatedPrice ?? this.negotiatedPrice,
      deliveryPrice: deliveryPrice ?? this.deliveryPrice,
      status: status ?? this.status,
      deliveryInfo: deliveryInfo ?? this.deliveryInfo,
      pickupBarcode: pickupBarcode ?? this.pickupBarcode,
      deliveryBarcode: deliveryBarcode ?? this.deliveryBarcode,
      isPrepared: isPrepared ?? this.isPrepared,
      createdAt: createdAt ?? this.createdAt,
      paidAt: paidAt ?? this.paidAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }
}

/// عنصر في الطلب
class OrderItem {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productImage: map['productImage'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'quantity': quantity,
    };
  }

  double get total => price * quantity;
}

/// معلومات التوصيل
class DeliveryInfo {
  final String city;
  final String address;
  final String? description;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final double? merchantLatitude;
  final double? merchantLongitude;
  final double? distance;
  final double proposedPrice;
  final double? agreedPrice;
  final bool isPublished;

  DeliveryInfo({
    required this.city,
    required this.address,
    this.description,
    this.phone,
    this.latitude,
    this.longitude,
    this.merchantLatitude,
    this.merchantLongitude,
    this.distance,
    required this.proposedPrice,
    this.agreedPrice,
    this.isPublished = false,
  });

  factory DeliveryInfo.fromMap(Map<String, dynamic> map) {
    return DeliveryInfo(
      city: map['city'] ?? '',
      address: map['address'] ?? '',
      description: map['description'],
      phone: map['phone'],
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      merchantLatitude: map['merchantLatitude']?.toDouble(),
      merchantLongitude: map['merchantLongitude']?.toDouble(),
      distance: map['distance']?.toDouble(),
      proposedPrice: (map['proposedPrice'] ?? 0).toDouble(),
      agreedPrice: map['agreedPrice']?.toDouble(),
      isPublished: map['isPublished'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'city': city,
      'address': address,
      'description': description,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'merchantLatitude': merchantLatitude,
      'merchantLongitude': merchantLongitude,
      'distance': distance,
      'proposedPrice': proposedPrice,
      'agreedPrice': agreedPrice,
      'isPublished': isPublished,
    };
  }

  DeliveryInfo copyWith({
    String? city,
    String? address,
    String? description,
    String? phone,
    double? latitude,
    double? longitude,
    double? merchantLatitude,
    double? merchantLongitude,
    double? distance,
    double? proposedPrice,
    double? agreedPrice,
    bool? isPublished,
  }) {
    return DeliveryInfo(
      city: city ?? this.city,
      address: address ?? this.address,
      description: description ?? this.description,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      merchantLatitude: merchantLatitude ?? this.merchantLatitude,
      merchantLongitude: merchantLongitude ?? this.merchantLongitude,
      distance: distance ?? this.distance,
      proposedPrice: proposedPrice ?? this.proposedPrice,
      agreedPrice: agreedPrice ?? this.agreedPrice,
      isPublished: isPublished ?? this.isPublished,
    );
  }
}
