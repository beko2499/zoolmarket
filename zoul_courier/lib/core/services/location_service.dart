import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'api_service.dart';

/// خدمة تتبع موقع المندوب - ترسل الموقع للسيرفر كل 5 ثوانٍ
class LocationService {
  static Timer? _timer;
  static bool _isTracking = false;

  /// بدء التتبع
  static Future<void> startTracking() async {
    if (_isTracking) return;

    // التحقق من الأذونات
    final permission = await _checkPermission();
    if (!permission) return;

    _isTracking = true;
    // إرسال فوري أول مرة
    _sendLocation();
    // ثم كل 5 ثوانٍ
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _sendLocation());
  }

  /// إيقاف التتبع
  static void stopTracking() {
    _timer?.cancel();
    _timer = null;
    _isTracking = false;
  }

  /// هل التتبع نشط؟
  static bool get isTracking => _isTracking;

  /// التحقق من الأذونات وتمكين الموقع
  static Future<bool> _checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }

    if (permission == LocationPermission.deniedForever) return false;

    return true;
  }

  /// إرسال الموقع الحالي للسيرفر
  static Future<void> _sendLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 4),
      );

      await ApiService.put('/auth/courier-location', body: {
        'latitude': position.latitude,
        'longitude': position.longitude,
      });
    } catch (_) {
      // تجاهل الأخطاء - سيحاول مرة أخرى بعد 5 ثوانٍ
    }
  }
}
