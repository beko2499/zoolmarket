import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة الاتصال بالسيرفر
class ApiService {
  static const String baseUrl = 'http://89.167.122.108:3000/api';
  static const String _tokenKey = 'auth_token';

  static String? _token;

  /// تحميل التوكن المخزن
  static Future<String?> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    return _token;
  }

  /// حفظ التوكن
  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// مسح التوكن (تسجيل خروج)
  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// الهيدرز مع التوكن
  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// GET request
  static Future<Map<String, dynamic>> get(String endpoint,
      {Map<String, String>? queryParams}) async {
    try {
      var uri = Uri.parse('$baseUrl$endpoint');
      if (queryParams != null) {
        uri = uri.replace(queryParameters: queryParams);
      }
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': _getErrorMessage(e)};
    }
  }

  /// POST request
  static Future<Map<String, dynamic>> post(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': _getErrorMessage(e)};
    }
  }

  /// PUT request
  static Future<Map<String, dynamic>> put(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': _getErrorMessage(e)};
    }
  }

  /// رفع صورة (تحويل File → Base64 → POST /upload/single)
  static Future<String?> uploadImage(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      final ext = file.path.split('.').last.toLowerCase();
      final contentType = 'image/${ext == 'png' ? 'png' : 'jpeg'}';

      final result = await post('/upload/single', body: {
        'image': base64Image,
        'contentType': contentType,
      });

      if (result['success'] == true) {
        return result['url'] as String;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// معالجة الاستجابة
  static Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }
      return {
        'success': false,
        'error': data['error'] ?? 'خطأ غير معروف',
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في تحليل الاستجابة',
        'statusCode': response.statusCode,
      };
    }
  }

  /// رسالة خطأ مناسبة
  static String _getErrorMessage(dynamic error) {
    if (error is SocketException) {
      return 'لا يوجد اتصال بالإنترنت';
    }
    if (error.toString().contains('TimeoutException')) {
      return 'انتهت مهلة الاتصال بالسيرفر';
    }
    return 'خطأ في الاتصال: ${error.toString()}';
  }
}
