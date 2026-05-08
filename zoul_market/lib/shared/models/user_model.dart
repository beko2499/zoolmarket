import '../../features/auth/providers/auth_provider.dart';

/// أدوار المستخدمين
enum UserRole { user, merchant, courier }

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

/// موديل المستخدم
class UserModel {
  final String uid;
  final String email;
  final String? name;
  final String? phone;
  final UserRole role;
  final AccountStatus accountStatus;
  final String? city;
  final double walletBalance;
  final double lockedAmount;
  final String walletId;
  final String? profileImage;
  final DateTime createdAt;
  final bool isVerified;
  
  // Merchant specific
  final MerchantInfo? merchantInfo;
  
  // Courier specific
  final CourierInfo? courierInfo;

  UserModel({
    required this.uid,
    required this.email,
    this.name,
    this.phone,
    required this.role,
    this.accountStatus = AccountStatus.approved,
    this.city,
    this.walletBalance = 0,
    this.lockedAmount = 0,
    required this.walletId,
    this.profileImage,
    required this.createdAt,
    this.isVerified = false,
    this.merchantInfo,
    this.courierInfo,
  });

  factory UserModel.fromJson(Map<String, dynamic> data) {
    final existingWalletId = data['walletId'] as String?;
    final id = data['_id'] ?? data['uid'] ?? data['id'] ?? '';
    final walletId = existingWalletId ?? _generateWalletId(id);
    
    return UserModel(
      uid: id,
      email: data['email'] ?? '',
      name: data['name'],
      phone: data['phone'],
      role: UserRole.values.firstWhere(
        (e) => e.name == data['role'],
        orElse: () => UserRole.user,
      ),
      accountStatus: AccountStatus.values.firstWhere(
        (e) => e.name == data['accountStatus'],
        orElse: () => AccountStatus.approved,
      ),
      city: data['city'],
      walletBalance: (data['walletBalance'] ?? 0).toDouble(),
      lockedAmount: (data['lockedAmount'] ?? 0).toDouble(),
      walletId: walletId,
      profileImage: data['profileImage'],
      createdAt: _parseDate(data['createdAt']),
      isVerified: data['isVerified'] ?? false,
      merchantInfo: data['merchantInfo'] != null 
          ? MerchantInfo.fromMap(data['merchantInfo']) 
          : null,
      courierInfo: data['courierInfo'] != null 
          ? CourierInfo.fromMap(data['courierInfo']) 
          : null,
    );
  }

  /// توليد معرف محفظة فريد
  static String _generateWalletId(String uid) {
    final hash = uid.hashCode.abs().toString().padLeft(6, '0').substring(0, 6);
    return 'ZM$hash';
  }

  /// توليد معرف محفظة جديد
  static String generateNewWalletId() {
    final now = DateTime.now();
    final code = (now.millisecondsSinceEpoch % 1000000).toString().padLeft(6, '0');
    return 'ZM$code';
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'phone': phone,
      'role': role.name,
      'accountStatus': accountStatus.name,
      'city': city,
      'walletBalance': walletBalance,
      'lockedAmount': lockedAmount,
      'walletId': walletId,
      'profileImage': profileImage,
      'createdAt': createdAt.toIso8601String(),
      'isVerified': isVerified,
      if (merchantInfo != null) 'merchantInfo': merchantInfo!.toMap(),
      if (courierInfo != null) 'courierInfo': courierInfo!.toMap(),
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? phone,
    UserRole? role,
    AccountStatus? accountStatus,
    String? city,
    double? walletBalance,
    double? lockedAmount,
    String? walletId,
    String? profileImage,
    DateTime? createdAt,
    bool? isVerified,
    MerchantInfo? merchantInfo,
    CourierInfo? courierInfo,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      city: city ?? this.city,
      walletBalance: walletBalance ?? this.walletBalance,
      lockedAmount: lockedAmount ?? this.lockedAmount,
      walletId: walletId ?? this.walletId,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt ?? this.createdAt,
      isVerified: isVerified ?? this.isVerified,
      merchantInfo: merchantInfo ?? this.merchantInfo,
      courierInfo: courierInfo ?? this.courierInfo,
    );
  }
}

/// معلومات التاجر
class MerchantInfo {
  final String storeName;
  final String? storeDescription;
  final String? storeAddress;
  final String? idCardImage;
  final String? businessType;
  final double? latitude;
  final double? longitude;
  final double rating;
  final int totalOrders;
  final String? coverImage;

  MerchantInfo({
    required this.storeName,
    this.storeDescription,
    this.storeAddress,
    this.idCardImage,
    this.businessType,
    this.latitude,
    this.longitude,
    this.rating = 0,
    this.totalOrders = 0,
    this.coverImage,
  });

  factory MerchantInfo.fromMap(Map<String, dynamic> map) {
    return MerchantInfo(
      storeName: map['storeName'] ?? '',
      storeDescription: map['storeDescription'],
      storeAddress: map['storeAddress'],
      idCardImage: map['idCardImage'],
      businessType: map['businessType'],
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      rating: (map['rating'] ?? 0).toDouble(),
      totalOrders: map['totalOrders'] ?? 0,
      coverImage: map['coverImage'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeName': storeName,
      'storeDescription': storeDescription,
      'storeAddress': storeAddress,
      'idCardImage': idCardImage,
      'businessType': businessType,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'totalOrders': totalOrders,
      'coverImage': coverImage,
    };
  }
}

/// معلومات المندوب
class CourierInfo {
  final String? vehicleType;
  final String? vehiclePlate;
  final String? licenseImage;
  final String? vehicleImage;
  final String? idCardImage;
  final String workCity;
  final double rating;
  final int totalDeliveries;
  final bool isAvailable;

  CourierInfo({
    this.vehicleType,
    this.vehiclePlate,
    this.licenseImage,
    this.vehicleImage,
    this.idCardImage,
    required this.workCity,
    this.rating = 0,
    this.totalDeliveries = 0,
    this.isAvailable = true,
  });

  factory CourierInfo.fromMap(Map<String, dynamic> map) {
    return CourierInfo(
      vehicleType: map['vehicleType'],
      vehiclePlate: map['vehiclePlate'],
      licenseImage: map['licenseImage'],
      vehicleImage: map['vehicleImage'],
      idCardImage: map['idCardImage'],
      workCity: map['workCity'] ?? '',
      rating: (map['rating'] ?? 0).toDouble(),
      totalDeliveries: map['totalDeliveries'] ?? 0,
      isAvailable: map['isAvailable'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vehicleType': vehicleType,
      'vehiclePlate': vehiclePlate,
      'licenseImage': licenseImage,
      'vehicleImage': vehicleImage,
      'idCardImage': idCardImage,
      'workCity': workCity,
      'rating': rating,
      'totalDeliveries': totalDeliveries,
      'isAvailable': isAvailable,
    };
  }
}
