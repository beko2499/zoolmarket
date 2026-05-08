import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/location_picker_map.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../../core/services/api_service.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة إدخال موقع التوصيل - تصميم متوافق مع الهوية البصرية
class DeliveryLocationScreen extends StatefulWidget {
  final String orderId;

  const DeliveryLocationScreen({super.key, required this.orderId});

  @override
  State<DeliveryLocationScreen> createState() => _DeliveryLocationScreenState();
}

class _DeliveryLocationScreenState extends State<DeliveryLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _priceController = TextEditingController();

  double? _latitude;
  double? _longitude;
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  bool _locationOutOfBounds = false;

  // حدود منطقة الخرطوم الكبرى
  static const double _khartoumMinLat = 15.40;
  static const double _khartoumMaxLat = 15.85;
  static const double _khartoumMinLng = 32.30;
  static const double _khartoumMaxLng = 32.70;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user?.phone != null) {
      _phoneController.text = user!.phone!;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// التحقق من أن الموقع داخل حدود الخرطوم
  bool _isInKhartoum(double lat, double lng) {
    return lat >= _khartoumMinLat &&
        lat <= _khartoumMaxLat &&
        lng >= _khartoumMinLng &&
        lng <= _khartoumMaxLng;
  }

  /// تحديد المدينة تلقائياً بناءً على الإحداثيات
  String _detectCity(double lat, double lng) {
    // تقسيم تقريبي: بحري شمال النيل الأزرق، أم درمان غرب النيل الأبيض، الخرطوم وسط
    if (lat > 15.63 && lng < 32.52) return 'أم درمان';
    if (lat > 15.63 && lng >= 32.52) return 'بحري';
    return 'الخرطوم';
  }

  void _setLocation(double lat, double lng) {
    final inBounds = _isInKhartoum(lat, lng);
    setState(() {
      _latitude = lat;
      _longitude = lng;
      _locationOutOfBounds = !inBounds;
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('تم رفض إذن الموقع');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('تم رفض إذن الموقع نهائياً. فعّله من الإعدادات');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _setLocation(position.latitude, position.longitude);

      if (mounted) {
        if (_locationOutOfBounds) {
          _showLocationError();
        } else {
                    TopSnackBar.success(context, 'تم تحديد الموقع بنجاح ✓');
        }
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, '$e');
      }
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _openMapPicker() async {
    final result = await showDialog<LatLng>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          height: 500,
          child: LocationPickerMap(
            initialLat: _latitude,
            initialLong: _longitude,
          ),
        ),
      ),
    );

    if (result != null) {
      _setLocation(result.latitude, result.longitude);
      if (mounted && _locationOutOfBounds) {
        _showLocationError();
      }
    }
  }

  void _showLocationError() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.location_off, color: AppColors.error, size: 48),
        title: const Text('خارج نطاق الخدمة', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'الموقع المحدد خارج حدود مدينة الخرطوم الكبرى.\n\nحالياً نقدم خدمة التوصيل في الخرطوم وأم درمان وبحري فقط.',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.5),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('حسناً', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _publishOrder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_latitude == null || _longitude == null) {
            TopSnackBar.error(context, 'الرجاء تحديد موقع التوصيل أولاً');
      return;
    }

    if (_locationOutOfBounds) {
      _showLocationError();
      return;
    }

    setState(() => _isLoading = true);

    try {
      // التحقق من رصيد المحفظة
      final proposedPrice = double.parse(_priceController.text);
      final authProvider = context.read<AuthProvider>();
      final userResult = await ApiService.get('/users/${authProvider.user!.uid}');
      if (userResult['user'] != null) {
        final wallet = (userResult['user']['walletBalance'] ?? 0).toDouble();
        final locked = (userResult['user']['lockedAmount'] ?? 0).toDouble();
        final available = wallet - locked;
        if (proposedPrice > available) {
          setState(() => _isLoading = false);
          if (mounted) {
                        TopSnackBar.error(context, 'رصيد المحفظة غير كافٍ. المتاح: ${available.toStringAsFixed(0)} ج.س');
          }
          return;
        }
      }

      final city = _detectCity(_latitude!, _longitude!);

      final deliveryInfo = DeliveryInfo(
        city: city,
        address: city,
        description: '',
        phone: _phoneController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
        proposedPrice: double.parse(_priceController.text),
        isPublished: true,
      );

      final success = await context.read<OrdersProvider>().setDeliveryInfo(
        widget.orderId,
        deliveryInfo,
      );

      if (success && mounted) {
                TopSnackBar.success(context, 'تم نشر الطلب للمناديب ✓');
        context.go(AppRoutes.orderTrackingPath(widget.orderId));
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final hintColor = isDark ? AppColors.textSecondaryDark : AppColors.textHint;
    final borderColor = isDark ? Colors.white12 : Colors.grey[200]!;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // AppBar مخصص
              _buildAppBar(isDark, textColor),

              // المحتوى
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),

                      // أيقونة + عنوان
                      _buildHeader(isDark, textColor).animate().fadeIn().slideY(begin: -0.1),

                      const SizedBox(height: 24),

                      // بطاقة الموقع
                      _buildLocationCard(isDark, cardColor, textColor, borderColor)
                          .animate().fadeIn(delay: 100.ms).slideY(begin: 0.05),

                      const SizedBox(height: 16),

                      // تحذير خارج النطاق
                      if (_locationOutOfBounds)
                        _buildOutOfBoundsWarning(isDark)
                            .animate().fadeIn().shake(),

                      // رقم الهاتف
                      _buildInputField(
                        controller: _phoneController,
                        icon: Icons.phone_outlined,
                        hint: 'رقم الهاتف للتواصل',
                        cardColor: cardColor,
                        textColor: textColor,
                        hintColor: hintColor,
                        borderColor: borderColor,
                        keyboard: TextInputType.phone,
                        validator: (v) => v!.isEmpty ? 'الرجاء إدخال الرقم' : null,
                      ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.05),

                      const SizedBox(height: 12),

                      // سعر التوصيل
                      _buildInputField(
                        controller: _priceController,
                        icon: Icons.payments_outlined,
                        hint: 'سعر التوصيل المقترح (ج.س)',
                        cardColor: cardColor,
                        textColor: textColor,
                        hintColor: hintColor,
                        borderColor: borderColor,
                        keyboard: TextInputType.number,
                        validator: (v) => v!.isEmpty ? 'أدخل السعر' : null,
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05),

                      const SizedBox(height: 16),

                      // بانر معلومات
                      _buildInfoBanner(isDark).animate().fadeIn(delay: 350.ms),

                      const SizedBox(height: 24),

                      // زر النشر
                      _buildSubmitButton(isDark).animate().fadeIn(delay: 400.ms).scale(begin: const Offset(0.95, 0.95)),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back, color: AppColors.primary, size: 20),
            ),
          ),
          const Spacer(),
          Text(
            'طلب توصيل',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
          ),
          const Spacer(),
          const SizedBox(width: 48), // للتوازن
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark, Color textColor) {
    return Column(
      children: [
        Image.asset(
          'assets/images/delivery_request.png',
          height: 160,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.delivery_dining, color: Colors.white, size: 40),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'أين تريد التوصيل؟',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
        ),
        const SizedBox(height: 6),
        Text(
          'حدد موقعك وأدخل تفاصيل التوصيل',
          style: TextStyle(fontSize: 14, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildLocationCard(bool isDark, Color cardColor, Color textColor, Color borderColor) {
    final hasLocation = _latitude != null && !_locationOutOfBounds;
    
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasLocation ? AppColors.success.withOpacity(0.5) : borderColor,
          width: hasLocation ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // حالة الموقع
          if (hasLocation)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.check_circle, color: AppColors.success, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تم تحديد الموقع - ${_detectCity(_latitude!, _longitude!)}',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // أزرار تحديد الموقع
          InkWell(
            onTap: _isLoadingLocation ? null : _getCurrentLocation,
            borderRadius: hasLocation ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(19)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _isLoadingLocation
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Icon(Icons.my_location, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تحديد موقعي الحالي', style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text('عبر GPS', style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400], fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: isDark ? Colors.grey[600] : Colors.grey[300], size: 16),
                ],
              ),
            ),
          ),

          Divider(height: 1, indent: 16, endIndent: 16, color: borderColor),

          InkWell(
            onTap: _openMapPicker,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(19)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.map_outlined, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تحديد على الخريطة', style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text('اختر الموقع يدوياً', style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400], fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: isDark ? Colors.grey[600] : Colors.grey[300], size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutOfBoundsWarning(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'الموقع خارج نطاق الخدمة! نخدم حالياً الخرطوم، أم درمان، وبحري فقط.',
              style: TextStyle(
                color: isDark ? Colors.red[200] : AppColors.error,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    required Color cardColor,
    required Color textColor,
    required Color hintColor,
    required Color borderColor,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        style: TextStyle(color: textColor, fontSize: 15),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          hintText: hint,
          hintStyle: TextStyle(color: hintColor, fontSize: 14),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildInfoBanner(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'سيرى المناديب طلبك ويمكنهم التفاوض على سعر التوصيل',
              style: TextStyle(
                color: isDark ? AppColors.primaryLight : AppColors.primaryDark,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(bool isDark) {
    final isDisabled = _isLoading || _locationOutOfBounds;

    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: isDisabled ? null : AppColors.primaryGradient,
        color: isDisabled ? Colors.grey[400] : null,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDisabled
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : _publishOrder,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _isLoading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.local_shipping_outlined, color: Colors.white, size: 22),
                      SizedBox(width: 10),
                      Text(
                        'نشر للمناديب',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
