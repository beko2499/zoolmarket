import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة API مركزية للتواصل مع السيرفر
class ApiService {
  // TODO: غيّر هذا لـ IP السيرفر الحقيقي عند النشر
  static const String baseUrl = 'http://89.167.122.108:3000/api'; // Production
  // static const String baseUrl = 'http://10.0.2.2:3000/api'; // Android emulator
  // static const String baseUrl = 'http://localhost:3000/api'; // iOS simulator

  static String? _token;

  /// تحميل التوكن المحفوظ
  static Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
  }

  /// حفظ التوكن
  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  /// حذف التوكن (تسجيل خروج)
  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  /// هل المستخدم مسجل دخوله
  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  static String? get token => _token;

  /// Headers مع التوكن
  static Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  /// GET request
  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? queryParams}) async {
    try {
      var uri = Uri.parse('$baseUrl$endpoint');
      if (queryParams != null) {
        uri = uri.replace(queryParameters: queryParams);
      }
      
      debugPrint('📡 GET $uri');
      final response = await http.get(uri, headers: _headers);
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ GET error: $e');
      return {'error': 'فشل الاتصال بالسيرفر: $e'};
    }
  }

  /// POST request
  static Future<Map<String, dynamic>> post(String endpoint, {Map<String, dynamic>? body}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      debugPrint('📡 POST $uri');
      
      final response = await http.post(
        uri,
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ POST error: $e');
      return {'error': 'فشل الاتصال بالسيرفر: $e'};
    }
  }

  /// PUT request
  static Future<Map<String, dynamic>> put(String endpoint, {Map<String, dynamic>? body}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      debugPrint('📡 PUT $uri');
      
      final response = await http.put(
        uri,
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ PUT error: $e');
      return {'error': 'فشل الاتصال بالسيرفر: $e'};
    }
  }

  /// DELETE request
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      debugPrint('📡 DELETE $uri');
      
      final response = await http.delete(uri, headers: _headers);
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ DELETE error: $e');
      return {'error': 'فشل الاتصال بالسيرفر: $e'};
    }
  }

  /// رفع ملف واحد (يُحوَّل إلى Base64 ويُخزَّن في MongoDB)
  static Future<String?> uploadFile(String filePath) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);
      
      // Determine content type from extension
      final ext = filePath.split('.').last.toLowerCase();
      final contentTypes = {
        'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
        'png': 'image/png', 'webp': 'image/webp', 'gif': 'image/gif',
      };
      final contentType = contentTypes[ext] ?? 'image/jpeg';
      
      final uri = Uri.parse('$baseUrl/upload/single');
      debugPrint('📡 UPLOAD $uri');
      
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode({
          'image': base64Image,
          'contentType': contentType,
        }),
      );
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        debugPrint('✅ Upload success: ${data['url']}');
        return data['url'] as String?;
      }
      debugPrint('Upload error: ${response.body}');
      return null;
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      return null;
    }
  }

  /// رفع عدة ملفات (Base64 → MongoDB)
  static Future<List<String>> uploadFiles(List<String> filePaths) async {
    try {
      final images = <Map<String, String>>[];
      for (final filePath in filePaths) {
        final file = File(filePath);
        final bytes = await file.readAsBytes();
        final ext = filePath.split('.').last.toLowerCase();
        final contentTypes = {
          'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
          'png': 'image/png', 'webp': 'image/webp', 'gif': 'image/gif',
        };
        images.add({
          'data': base64Encode(bytes),
          'contentType': contentTypes[ext] ?? 'image/jpeg',
        });
      }
      
      final uri = Uri.parse('$baseUrl/upload/multiple');
      debugPrint('📡 UPLOAD MULTIPLE $uri (${images.length} images)');
      
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode({'images': images}),
      );
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return List<String>.from(data['urls'] ?? []);
      }
      return [];
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      return [];
    }
  }

  /// معالجة الاستجابة
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    
    if (response.statusCode == 401) {
      // Token expired or invalid
      debugPrint('⚠️ Unauthorized - token may be expired');
    }
    
    debugPrint('📨 Response ${response.statusCode}: ${response.body.length > 200 ? '${response.body.substring(0, 200)}...' : response.body}');
    return data;
  }

  /// URL صورة محسّنة (بدل Cloudinary)
  static String getOptimizedUrl(String url, {int? width, int? height}) {
    // السيرفر الجديد يعالج الصور تلقائياً عند الرفع (sharp)
    // لا حاجة لتحويلات إضافية
    return url;
  }

  /// Thumbnail URL
  static String getThumbnailUrl(String url, {int size = 150}) {
    return url; // الصور محسّنة مسبقاً من السيرفر
  }
}
