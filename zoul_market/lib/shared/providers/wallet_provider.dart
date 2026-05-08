import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../../shared/models/models.dart';

/// مزود المحفظة
class WalletProvider extends ChangeNotifier {
  double _balance = 0;
  double _lockedAmount = 0;
  String _walletId = '';
  List<WalletTransaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  double get balance => _balance;
  double get lockedAmount => _lockedAmount;
  double get availableBalance => _balance - _lockedAmount;
  String get walletId => _walletId;
  List<WalletTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// تحميل بيانات المحفظة
  Future<void> loadWallet(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await ApiService.get('/wallet/$userId');

      if (result['success'] == true) {
        final wallet = result['wallet'];
        _balance = (wallet['balance'] ?? 0).toDouble();
        _lockedAmount = (wallet['lockedAmount'] ?? 0).toDouble();
        _walletId = wallet['walletId'] ?? '';

        _transactions = (result['transactions'] as List<dynamic>?)
                ?.map((json) => WalletTransaction.fromJson(json))
                .toList() ??
            [];
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// خصم من المحفظة (شراء)
  Future<bool> deductBalance({
    required String userId,
    required double amount,
    required String description,
    String? orderId,
  }) async {
    try {
      final result = await ApiService.post('/wallet/deduct', body: {
        'amount': amount,
        'description': description,
        'orderId': orderId,
      });

      if (result['success'] == true) {
        _balance = (result['balance'] ?? _balance - amount).toDouble();
        notifyListeners();
        return true;
      }
      _error = result['error'];
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// إضافة للمحفظة
  Future<bool> addBalance({
    required String userId,
    required double amount,
    required String description,
    required TransactionType type,
    String? orderId,
  }) async {
    try {
      final result = await ApiService.post('/wallet/add', body: {
        'userId': userId,
        'amount': amount,
        'description': description,
        'type': type.name,
        'orderId': orderId,
      });

      if (result['success'] == true) {
        _balance = (result['balance'] ?? _balance + amount).toDouble();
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

  /// إضافة رصيد محجوز للتاجر
  Future<bool> addLockedBalance({
    required String userId,
    required double amount,
    required String description,
    String? orderId,
  }) async {
    try {
      final result = await ApiService.post('/wallet/lock', body: {
        'userId': userId,
        'amount': amount,
        'description': description,
        'orderId': orderId,
      });

      if (result['success'] == true) {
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

  /// تحويل المبلغ المحجوز
  Future<bool> transferLockedAmount({
    required String fromUserId,
    required String toUserId,
    required double amount,
    required String description,
    required TransactionType toType,
    String? orderId,
  }) async {
    try {
      final result = await ApiService.post('/wallet/transfer', body: {
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'amount': amount,
        'description': description,
        'toType': toType.name,
        'orderId': orderId,
      });

      if (result['success'] == true) {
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

  /// حجز مبلغ
  Future<bool> lockAmount({
    required String userId,
    required double amount,
    required String description,
    String? orderId,
  }) async {
    try {
      final result = await ApiService.post('/wallet/lock', body: {
        'userId': userId,
        'amount': amount,
        'description': description,
        'orderId': orderId,
      });

      if (result['success'] == true) {
        _lockedAmount += amount;
        _balance -= amount;
        notifyListeners();
        return true;
      }
      _error = result['error'];
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
