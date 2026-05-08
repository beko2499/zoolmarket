import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// مزود المصادقة - يدير حالة تسجيل الدخول والمستخدم
class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  String get userName => _user?['name'] ?? '';
  String get userPhone => _user?['phone'] ?? '';
  String get userRole => _user?['role'] ?? 'user';
  String get accountStatus => _user?['accountStatus'] ?? 'guest';
  String get userId => _user?['_id'] ?? '';
  String get userCity => _user?['city'] ?? _user?['courierInfo']?['workCity'] ?? '';
  Map<String, dynamic>? get courierInfo => _user?['courierInfo'];
  bool get isCourier => userRole == 'courier';
  bool get isApproved => accountStatus == 'approved';
  bool get isPending => accountStatus == 'pending';
  bool get isBanned => accountStatus == 'banned';
  bool get hasCompletedRegistration =>
      isCourier && (courierInfo?['vehicleType'] ?? '').isNotEmpty;

  /// تهيئة - تحميل التوكن المخزن والتحقق
  Future<void> init() async {
    final token = await ApiService.loadToken();
    if (token != null) {
      await refreshUser();
    }
  }

  /// إرسال كود التحقق
  Future<Map<String, dynamic>> sendOtp(String phone, {required String email}) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.post('/auth/send-otp', body: {
      'phone': phone,
      'email': email,
    });

    _setLoading(false);

    if (result['success'] != true) {
      _error = result['error'] ?? 'فشل إرسال كود التحقق';
    }

    return result;
  }

  /// التحقق من الكود وإنشاء الحساب
  Future<Map<String, dynamic>> verifyOtpAndRegister(
      String phone, String code, String password, String name, {String email = ''}) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.post('/auth/verify-otp', body: {
      'phone': phone,
      'code': code,
      'password': password,
      'name': name,
      'email': email,
      'expectedRole': 'courier',
    });

    if (result['success'] == true) {
      await ApiService.saveToken(result['token']);
      _user = result['user'];
    } else {
      _error = result['error'] ?? 'فشل التحقق';
    }

    _setLoading(false);
    return result;
  }

  /// تسجيل الدخول
  Future<Map<String, dynamic>> login(String phone, String password) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.post('/auth/login', body: {
      'phone': phone,
      'password': password,
      'expectedRole': 'courier',
    });

    if (result['success'] == true) {
      await ApiService.saveToken(result['token']);
      _user = result['user'];
    } else {
      _error = result['error'] ?? 'فشل تسجيل الدخول';
    }

    _setLoading(false);
    return result;
  }

  /// تحديث بيانات المستخدم (تسجيل المندوب)
  Future<Map<String, dynamic>> updateProfile(
      Map<String, dynamic> data) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.put('/auth/profile', body: data);

    if (result['success'] == true) {
      _user = result['user'];
    } else {
      _error = result['error'] ?? 'فشل تحديث البيانات';
    }

    _setLoading(false);
    return result;
  }

  /// تحديث بيانات المستخدم من السيرفر
  Future<bool> refreshUser() async {
    final result = await ApiService.get('/auth/me');

    if (result['success'] == true) {
      _user = result['user'];
      notifyListeners();
      return true;
    } else {
      if (result['statusCode'] == 401) {
        await logout();
      }
      return false;
    }
  }

  /// تسجيل الخروج
  Future<void> logout() async {
    _user = null;
    _error = null;
    await ApiService.clearToken();
    notifyListeners();
  }

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// نسيت كلمة المرور - إرسال كود على البريد
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.post('/auth/forgot-password', body: {
      'email': email,
    });

    if (result['success'] != true) {
      _error = result['error'] ?? 'فشل إرسال كود التحقق';
    }

    _setLoading(false);
    return result;
  }

  /// إعادة تعيين كلمة المرور
  Future<Map<String, dynamic>> resetPassword(String email, String code, String newPassword) async {
    _setLoading(true);
    _error = null;

    final result = await ApiService.post('/auth/reset-password', body: {
      'email': email,
      'code': code,
      'newPassword': newPassword,
    });

    if (result['success'] != true) {
      _error = result['error'] ?? 'فشل تغيير كلمة المرور';
    }

    _setLoading(false);
    return result;
  }
}
