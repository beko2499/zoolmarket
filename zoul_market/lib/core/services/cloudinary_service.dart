import 'api_service.dart';

/// CloudinaryService - الآن يستخدم ApiService بدلاً من Cloudinary
/// تم الإبقاء على نفس interface لتقليل التعديلات في الشاشات
class CloudinaryService {
  /// رفع صورة واحدة
  static Future<String?> uploadImage(String filePath) async {
    return ApiService.uploadFile(filePath);
  }

  /// رفع عدة صور
  static Future<List<String>> uploadImages(List<String> filePaths) async {
    return ApiService.uploadFiles(filePaths);
  }

  /// الحصول على URL محسّن للصورة
  /// السيرفر الجديد يعالج الصور تلقائياً عند الرفع
  static String getOptimizedUrl(String originalUrl, {int? width, int? height, int? quality}) {
    return originalUrl; // الصور محسّنة مسبقاً
  }

  /// الحصول على thumbnail
  static String getThumbnailUrl(String originalUrl, {int size = 150}) {
    return originalUrl; // الصور محسّنة مسبقاً
  }
}
