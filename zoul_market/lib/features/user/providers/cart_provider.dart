import 'package:flutter/material.dart';
import '../../../shared/models/models.dart';

/// مزود السلة
class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];
  String? _currentMerchantId;
  String? _currentMerchantName;

  List<CartItem> get items => _items;
  String? get currentMerchantId => _currentMerchantId;
  String? get currentMerchantName => _currentMerchantName;
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.length;
  
  double get subtotal {
    return _items.fold(0, (sum, item) => sum + item.total);
  }

  int get totalQuantity {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  /// إضافة منتج للسلة
  /// يرجع: 1 = نجاح، 0 = متجر مختلف، -1 = تجاوز المخزون
  int addItem(ProductModel product, {int quantity = 1}) {
    // التحقق من المتجر
    if (_currentMerchantId != null && _currentMerchantId != product.merchantId) {
      return 0; // لا يمكن إضافة من متجر مختلف
    }

    // البحث عن المنتج في السلة
    final existingIndex = _items.indexWhere((item) => item.productId == product.id);
    
    // التحقق من المخزون
    int currentQuantityInCart = 0;
    if (existingIndex >= 0) {
      currentQuantityInCart = _items[existingIndex].quantity;
    }
    
    if (currentQuantityInCart + quantity > product.stock) {
      return -1; // تجاوز المخزون
    }

    // تعيين المتجر الحالي
    if (_currentMerchantId == null) {
      _currentMerchantId = product.merchantId;
      _currentMerchantName = product.merchantName;
    }
    
    if (existingIndex >= 0) {
      // تحديث الكمية
      _items[existingIndex] = _items[existingIndex].copyWith(
        quantity: _items[existingIndex].quantity + quantity,
      );
    } else {
      // إضافة منتج جديد
      _items.add(CartItem(
        productId: product.id,
        productName: product.name,
        productImage: product.images.isNotEmpty ? product.images.first : '',
        price: product.price,
        quantity: quantity,
        merchantId: product.merchantId,
        merchantName: product.merchantName,
        stock: product.stock,
      ));
    }

    notifyListeners();
    return 1;
  }

  /// تحديث كمية منتج
  /// يرجع true إذا نجح، false إذا تجاوز المخزون
  bool updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return true;
    }

    final index = _items.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      // التحقق من المخزون
      if (quantity > _items[index].stock) {
        return false;
      }
      _items[index] = _items[index].copyWith(quantity: quantity);
      notifyListeners();
      return true;
    }
    return false;
  }

  /// زيادة الكمية
  /// يرجع true إذا نجح، false إذا تجاوز المخزون
  bool incrementQuantity(String productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      // التحقق من المخزون
      if (_items[index].quantity >= _items[index].stock) {
        return false; // تجاوز المخزون
      }
      _items[index] = _items[index].copyWith(
        quantity: _items[index].quantity + 1,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  /// إنقاص الكمية
  void decrementQuantity(String productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      if (_items[index].quantity > 1) {
        _items[index] = _items[index].copyWith(
          quantity: _items[index].quantity - 1,
        );
      } else {
        removeItem(productId);
        return;
      }
      notifyListeners();
    }
  }

  /// حذف منتج
  void removeItem(String productId) {
    _items.removeWhere((item) => item.productId == productId);
    
    // إعادة تعيين المتجر إذا السلة فارغة
    if (_items.isEmpty) {
      _currentMerchantId = null;
      _currentMerchantName = null;
    }
    
    notifyListeners();
  }

  /// مسح السلة
  void clear() {
    _items.clear();
    _currentMerchantId = null;
    _currentMerchantName = null;
    notifyListeners();
  }

  /// تحويل لعناصر طلب
  List<OrderItem> toOrderItems() {
    return _items.map((item) => OrderItem(
      productId: item.productId,
      productName: item.productName,
      productImage: item.productImage,
      price: item.price,
      quantity: item.quantity,
    )).toList();
  }
}

/// عنصر السلة
class CartItem {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;
  final String merchantId;
  final String merchantName;
  final int stock; // المخزون المتاح

  CartItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    required this.merchantId,
    required this.merchantName,
    required this.stock,
  });

  double get total => price * quantity;

  CartItem copyWith({
    String? productId,
    String? productName,
    String? productImage,
    double? price,
    int? quantity,
    String? merchantId,
    String? merchantName,
    int? stock,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImage: productImage ?? this.productImage,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName ?? this.merchantName,
      stock: stock ?? this.stock,
    );
  }
}
