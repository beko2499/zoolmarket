import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/models/user_model.dart';

/// حالات المصادقة
enum AuthStatus {
  initial,
  loading,
  guest,           // زائر (غير مسجل)
  authenticated,
  pendingApproval, // في انتظار موافقة الأدمن (تاجر)
  error,
}

/// حالة حساب التاجر
enum AccountStatus {
  guest,    // زائر
  pending,  // في انتظار الموافقة
  approved, // مُوافق عليه
  rejected, // مرفوض
  banned,   // محظور
}

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;
  UserRole? _selectedRole;

  UserModel? get user => _user;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  UserRole? get selectedRole => _selectedRole;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isGuest => _status == AuthStatus.guest || _user == null;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      // تحميل التوكن المحفوظ
      await ApiService.loadToken();

      if (ApiService.isLoggedIn) {
        // لديه توكن - جلب بيانات المستخدم
        await _loadUserData();
      } else {
        // ضيف
        _status = AuthStatus.guest;
      }
    } catch (e) {
      debugPrint('Auth init error: $e');
      _status = AuthStatus.guest;
    }
    notifyListeners();
  }

  /// تحميل بيانات المستخدم من السيرفر
  Future<void> _loadUserData() async {
    try {
      final result = await AuthService.getMe();

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        
        // التاجر والمستخدم يدخلون مباشرة
        _status = AuthStatus.authenticated;
      } else {
        // التوكن غير صالح
        await ApiService.clearToken();
        _status = AuthStatus.guest;
      }
    } catch (e) {
      debugPrint('Load user error: $e');
      await ApiService.clearToken();
      _status = AuthStatus.guest;
    }
  }

  /// إرسال كود التحقق
  Future<bool> sendOtp(String phone, {required String email}) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.sendOtp(phone: phone, email: email);

      if (result['success'] == true) {
        _status = AuthStatus.guest;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] ?? 'فشل إرسال كود التحقق';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  /// التحقق من الكود وإنشاء الحساب (التسجيل لأول مرة)
  Future<bool> verifyOtpAndRegister({
    required String phone,
    required String code,
    required String password,
    String? name,
    String? email,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.verifyOtp(
        phone: phone,
        code: code,
        password: password,
        name: name,
        email: email,
        expectedRole: _selectedRole?.name,
      );

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);

        // تحديث الدور إذا تم اختياره
        if (_selectedRole != null && _selectedRole != _user!.role) {
          await updateRole(_selectedRole!);
        }


        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] ?? 'فشل التحقق';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  /// تسجيل الدخول (رقم + كلمة سر)
  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.login(phone: phone, password: password, expectedRole: _selectedRole?.name);

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] ?? 'فشل تسجيل الدخول';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  /// تحديد الدور
  void setSelectedRole(UserRole role) {
    _selectedRole = role;
    notifyListeners();
  }

  /// تحديث الدور
  Future<bool> updateRole(UserRole role) async {
    try {
      final result = await AuthService.updateProfile({
        'role': role.name,
        'accountStatus': AccountStatus.approved.name,
      });

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    }
  }

  /// تحديث معلومات المستخدم
  Future<bool> updateUserInfo(Map<String, dynamic> data) async {
    try {
      final result = await AuthService.updateProfile(data);

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// تحديث معلومات التاجر
  Future<bool> updateMerchantInfo(MerchantInfo info) async {
    if (_user == null) return false;

    try {
      final result = await AuthService.updateProfile({
        'merchantInfo': info.toMap(),
      });

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// تحديث المدينة
  Future<void> updateCity(String city) async {
    if (_user == null) return;

    try {
      final result = await AuthService.updateProfile({'city': city});

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Update city error: $e');
    }
  }

  /// تحديث الصورة الشخصية
  Future<bool> updateProfileImage(String imageUrl) async {
    if (_user == null) return false;

    try {
      // imageUrl هو رابط الصورة المرفوعة مسبقاً (من Cloudinary/السيرفر)
      final result = await AuthService.updateProfile({'profileImage': imageUrl});

      if (result['success'] == true && result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// تحديث البيانات
  Future<void> refreshUser() async {
    await _loadUserData();
    notifyListeners();
  }

  /// الدخول كضيف
  void enterAsGuest() {
    _status = AuthStatus.guest;
    notifyListeners();
  }

  /// تحديث الاسم
  Future<bool> updateName(String name) async {
    return updateUserInfo({'name': name});
  }

  /// تحديث الهاتف
  Future<bool> updatePhone(String phone) async {
    return updateUserInfo({'phone': phone});
  }

  /// تحديث صورة غلاف التاجر
  Future<bool> updateMerchantCoverImage(String imageUrl) async {
    if (_user == null) return false;
    final currentInfo = _user!.merchantInfo;
    if (currentInfo == null) return false;
    return updateUserInfo({
      'merchantInfo': {
        ...currentInfo.toMap(),
        'coverImage': imageUrl,
      },
    });
  }

  /// تسجيل الخروج
  Future<void> signOut() async {
    await AuthService.logout();
    _user = null;
    _selectedRole = null;
    _status = AuthStatus.guest;
    notifyListeners();
  }

  /// الحصول على المدينة المحفوظة
  Future<String?> getSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_city');
  }

  /// حفظ المدينة
  Future<void> saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_city', city);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// نسيت كلمة المرور - إرسال كود على البريد
  Future<bool> forgotPassword(String email) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await ApiService.post('/auth/forgot-password', body: {
        'email': email,
      });

      if (result['success'] == true) {
        _status = AuthStatus.guest;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] ?? 'فشل إرسال كود التحقق';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  /// إعادة تعيين كلمة المرور
  Future<bool> resetPassword(String email, String code, String newPassword) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await ApiService.post('/auth/reset-password', body: {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      });

      if (result['success'] == true) {
        _status = AuthStatus.guest;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] ?? 'فشل تغيير كلمة المرور';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }
}
