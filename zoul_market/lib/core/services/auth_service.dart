import 'package:flutter/foundation.dart';
import 'api_service.dart';

/// حالة المصادقة
enum AuthState {
  initial,
  otpSent,
  authenticated,
  error,
}

/// خدمة المصادقة - تسجيل عبر البريد الإلكتروني
class AuthService {
  /// إرسال كود التحقق
  static Future<Map<String, dynamic>> sendOtp({
    required String phone,
    required String email,
  }) async {
    final result = await ApiService.post('/auth/send-otp', body: {
      'phone': phone,
      'email': email,
    });
    debugPrint('📱 Send OTP result: $result');
    return result;
  }

  /// التحقق من الكود وإنشاء الحساب
  static Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    required String password,
    String? name,
    String? email,
    String? expectedRole,
  }) async {
    final result = await ApiService.post('/auth/verify-otp', body: {
      'phone': phone,
      'code': code,
      'password': password,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (expectedRole != null) 'expectedRole': expectedRole,
    });

    if (result['success'] == true && result['token'] != null) {
      await ApiService.saveToken(result['token']);
    }

    return result;
  }

  /// تسجيل الدخول (رقم + كلمة سر)
  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
    String? expectedRole,
  }) async {
    final result = await ApiService.post('/auth/login', body: {
      'phone': phone,
      'password': password,
      if (expectedRole != null) 'expectedRole': expectedRole,
    });

    if (result['success'] == true && result['token'] != null) {
      await ApiService.saveToken(result['token']);
    }

    return result;
  }

  /// جلب بيانات المستخدم الحالي
  static Future<Map<String, dynamic>> getMe() async {
    return ApiService.get('/auth/me');
  }

  /// تحديث الملف الشخصي
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    return ApiService.put('/auth/profile', body: data);
  }

  /// تسجيل الخروج
  static Future<void> logout() async {
    await ApiService.clearToken();
  }

  /// هل المستخدم مسجل؟
  static bool get isLoggedIn => ApiService.isLoggedIn;
}
