import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/api_service.dart';
import '../../shared/models/models.dart';

/// مزود الطلبات
class OrdersProvider extends ChangeNotifier {
  final List<OrderModel> _orders = [];
  bool _isLoading = false;
  String? _error;

  List<OrderModel> get orders => _orders;
  List<OrderModel> get userOrders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// إنشاء طلب جديد
  Future<OrderModel?> createOrder({
    required String userId,
    String? userName,
    String? userPhone,
    required String merchantId,
    required List<OrderItem> items,
    required double totalPrice,
    double? negotiatedPrice,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await ApiService.post('/orders', body: {
        'userId': userId,
        'userName': userName,
        'userPhone': userPhone,
        'merchantId': merchantId,
        'items': items.map((e) => e.toMap()).toList(),
        'totalPrice': totalPrice,
        'negotiatedPrice': negotiatedPrice,
      });

      if (result['success'] == true && result['order'] != null) {
        final order = OrderModel.fromJson(result['order']);
        _orders.insert(0, order);
        _isLoading = false;
        notifyListeners();
        return order;
      } else {
        _error = result['error'] ?? 'فشل إنشاء الطلب';
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// تحميل طلبات المستخدم
  Future<void> loadUserOrders(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await ApiService.get('/orders/user');
      if (result['success'] == true) {
        _orders.clear();
        _orders.addAll((result['orders'] as List<dynamic>)
            .map((json) => OrderModel.fromJson(json)));
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// تحميل طلبات التاجر
  Future<void> loadMerchantOrders(String merchantId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await ApiService.get('/orders/merchant');
      if (result['success'] == true) {
        _orders.clear();
        _orders.addAll((result['orders'] as List<dynamic>)
            .map((json) => OrderModel.fromJson(json)));
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// تحديث حالة الطلب
  Future<bool> updateOrderStatus(String orderId, OrderStatus status) async {
    try {
      final result = await ApiService.put('/orders/$orderId', body: {
        'status': status.name,
        if (status == OrderStatus.paid) 'paidAt': DateTime.now().toIso8601String(),
        if (status == OrderStatus.delivered) 'deliveredAt': DateTime.now().toIso8601String(),
      });

      if (result['success'] == true && result['order'] != null) {
        final updated = OrderModel.fromJson(result['order']);
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = updated;
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// تحديث حالة التجهيز
  Future<bool> markOrderAsPrepared(String orderId) async {
    try {
      final result = await ApiService.put('/orders/$orderId', body: {
        'isPrepared': true,
      });

      if (result['success'] == true && result['order'] != null) {
        final updated = OrderModel.fromJson(result['order']);
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = updated;
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// تعيين معلومات التوصيل
  Future<bool> setDeliveryInfo(String orderId, DeliveryInfo deliveryInfo) async {
    try {
      final result = await ApiService.put('/orders/$orderId', body: {
        'deliveryInfo': deliveryInfo.toMap(),
      });

      if (result['success'] == true && result['order'] != null) {
        final updated = OrderModel.fromJson(result['order']);
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = updated;
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// جلب طلب واحد
  Future<OrderModel?> getOrder(String orderId) async {
    try {
      final result = await ApiService.get('/orders/$orderId');
      if (result['success'] == true && result['order'] != null) {
        return OrderModel.fromJson(result['order']);
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  /// التحقق من الباركود
  Future<OrderModel?> verifyBarcode(String barcode, String type) async {
    try {
      final result = await ApiService.post('/orders/verify-barcode', body: {
        'barcode': barcode,
        'type': type,
      });

      if (result['success'] == true && result['order'] != null) {
        return OrderModel.fromJson(result['order']);
      }
      _error = result['error'];
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  /// التحقق من باركود الاستلام
  Future<bool> verifyPickupBarcode(String barcode, String merchantId, {bool isCourier = false}) async {
    try {
      final order = await verifyBarcode(barcode, 'pickup');
      if (order == null) return false;

      // تحديث القائمة المحلية (السيرفر يحدث الحالة تلقائياً)
      final index = _orders.indexWhere((o) => o.id == order.id);
      if (index != -1) {
        _orders[index] = order;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  /// إلغاء طلب التوصيل
  Future<bool> cancelDeliveryRequest(String orderId) async {
    try {
      final result = await ApiService.put('/orders/$orderId', body: {
        'deliveryInfo': null,
        'status': OrderStatus.paid.name,
      });
      if (result['success'] == true && result['order'] != null) {
        final updated = OrderModel.fromJson(result['order']);
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) _orders[index] = updated;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  /// التحقق من باركود التوصيل
  Future<bool> verifyDeliveryBarcode(String barcode, String userId, {String type = 'delivery'}) async {
    try {
      final order = await verifyBarcode(barcode, type);
      if (order == null) return false;

      // تحديث القائمة المحلية (السيرفر يحدث الحالة تلقائياً)
      final index = _orders.indexWhere((o) => o.id == order.id);
      if (index != -1) {
        _orders[index] = order;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  /// التحقق من باركود استلام المندوب
  Future<bool> verifyCourierPickupBarcode(String barcode, String merchantId) async {
    try {
      final order = await verifyBarcode(barcode, 'courier_pickup');
      if (order == null) return false;

      // تحديث القائمة المحلية (السيرفر يحدث الحالة تلقائياً)
      final index = _orders.indexWhere((o) => o.id == order.id);
      if (index != -1) {
        _orders[index] = order;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// مسح البيانات (عند تسجيل الخروج)
  void clear() {
    _orders.clear();
    _error = null;
    notifyListeners();
  }
}
