import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/widgets/location_picker_map.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة إنشاء إرسالية جديدة - 3 خطوات
/// الخطوة 1: تحديد موقع الاستلام
/// الخطوة 2: تحديد موقع التوصيل
/// الخطوة 3: تفاصيل الإرسالية
class CreateShipmentScreen extends StatefulWidget {
  const CreateShipmentScreen({super.key});

  @override
  State<CreateShipmentScreen> createState() => _CreateShipmentScreenState();
}

class _CreateShipmentScreenState extends State<CreateShipmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pageController = PageController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _phoneController = TextEditingController();

  int _currentStep = 0;
  String _size = 'small';
  bool _isLoading = false;

  // صورة الإرسالية (اختيارية)
  File? _shipmentImage;
  String? _uploadedImageUrl;
  bool _isUploadingImage = false;

  // موقع الاستلام
  double? _pickupLat;
  double? _pickupLng;
  bool _pickupOutOfBounds = false;
  bool _isLoadingPickupLocation = false;

  // موقع التوصيل
  double? _deliveryLat;
  double? _deliveryLng;
  bool _deliveryOutOfBounds = false;
  bool _isLoadingDeliveryLocation = false;

  // حدود منطقة الخرطوم الكبرى
  static const double _khartoumMinLat = 15.40;
  static const double _khartoumMaxLat = 15.85;
  static const double _khartoumMinLng = 32.30;
  static const double _khartoumMaxLng = 32.70;

  final _sizes = [
    {'value': 'small', 'label': 'صغير', 'icon': Icons.inventory_2_outlined, 'desc': 'ظرف أو علبة صغيرة'},
    {'value': 'medium', 'label': 'متوسط', 'icon': Icons.inventory_2, 'desc': 'صندوق متوسط الحجم'},
    {'value': 'large', 'label': 'كبير', 'icon': Icons.local_shipping, 'desc': 'طرد كبير أو ثقيل'},
  ];

  final _stepTitles = ['موقع الاستلام', 'موقع التوصيل', 'تفاصيل الإرسالية'];
  final _stepIcons = [Icons.location_on, Icons.flag, Icons.description];

  @override
  void dispose() {
    _pageController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ─── Location Helpers ───────────────────────────────

  bool _isInKhartoum(double lat, double lng) {
    return lat >= _khartoumMinLat &&
        lat <= _khartoumMaxLat &&
        lng >= _khartoumMinLng &&
        lng <= _khartoumMaxLng;
  }

  String _detectCity(double lat, double lng) {
    if (lat > 15.63 && lng < 32.52) return 'أم درمان';
    if (lat > 15.63 && lng >= 32.52) return 'بحري';
    return 'الخرطوم';
  }

  Future<void> _getCurrentLocation({required bool isPickup}) async {
    setState(() {
      if (isPickup) {
        _isLoadingPickupLocation = true;
      } else {
        _isLoadingDeliveryLocation = true;
      }
    });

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

      final inBounds = _isInKhartoum(position.latitude, position.longitude);

      setState(() {
        if (isPickup) {
          _pickupLat = position.latitude;
          _pickupLng = position.longitude;
          _pickupOutOfBounds = !inBounds;
        } else {
          _deliveryLat = position.latitude;
          _deliveryLng = position.longitude;
          _deliveryOutOfBounds = !inBounds;
        }
      });

      if (mounted) {
        if (!inBounds) {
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
      setState(() {
        if (isPickup) {
          _isLoadingPickupLocation = false;
        } else {
          _isLoadingDeliveryLocation = false;
        }
      });
    }
  }

  Future<void> _openMapPicker({required bool isPickup}) async {
    final initialLat = isPickup ? _pickupLat : _deliveryLat;
    final initialLng = isPickup ? _pickupLng : _deliveryLng;

    final result = await showDialog<LatLng>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          height: 500,
          child: LocationPickerMap(
            initialLat: initialLat,
            initialLong: initialLng,
          ),
        ),
      ),
    );

    if (result != null) {
      final inBounds = _isInKhartoum(result.latitude, result.longitude);
      setState(() {
        if (isPickup) {
          _pickupLat = result.latitude;
          _pickupLng = result.longitude;
          _pickupOutOfBounds = !inBounds;
        } else {
          _deliveryLat = result.latitude;
          _deliveryLng = result.longitude;
          _deliveryOutOfBounds = !inBounds;
        }
      });
      if (mounted && !inBounds) {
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

  // ─── Navigation ─────────────────────────────────────

  void _nextStep() {
    if (_currentStep == 0 && (_pickupLat == null || _pickupOutOfBounds)) {
            TopSnackBar.error(context, 'الرجاء تحديد موقع الاستلام أولاً');
      return;
    }
    if (_currentStep == 1 && (_deliveryLat == null || _deliveryOutOfBounds)) {
            TopSnackBar.error(context, 'الرجاء تحديد موقع التوصيل أولاً');
      return;
    }

    if (_currentStep < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  // ─── Image Picker ───────────────────────────────────

  Future<void> _pickShipmentImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _shipmentImage = File(picked.path));
    }
  }

  // ─── Submit ─────────────────────────────────────────

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // رفع الصورة إذا وجدت
    String? imageUrl;
    if (_shipmentImage != null) {
      imageUrl = await CloudinaryService.uploadImage(_shipmentImage!.path);
    }

    final pickupCity = _detectCity(_pickupLat!, _pickupLng!);
    final deliveryCity = _detectCity(_deliveryLat!, _deliveryLng!);

    final result = await ApiService.post('/shipments', body: {
      'pickupAddress': '$pickupCity',
      'pickupCity': pickupCity,
      'pickupLatitude': _pickupLat,
      'pickupLongitude': _pickupLng,
      'deliveryAddress': '$deliveryCity',
      'deliveryCity': deliveryCity,
      'deliveryLatitude': _deliveryLat,
      'deliveryLongitude': _deliveryLng,
      'description': _descriptionController.text.trim(),
      'size': _size,
      'proposedPrice': int.tryParse(_priceController.text.trim()) ?? 0,
      'phone': _phoneController.text.trim(),
      'image': imageUrl ?? '',
    });

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result['success'] == true) {
            TopSnackBar.show(context, '✅ تم نشر الإرسالية بنجاح');
      Navigator.of(context).pop(true);
    } else {
            TopSnackBar.error(context, '❌ ${result['error'] ?? 'فشل إنشاء الإرسالية'}');
    }
  }

  // ─── BUILD ──────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar
            _buildAppBar(textColor),

            // Step Indicator
            _buildStepIndicator(isDark).animate().fadeIn(),

            const SizedBox(height: 8),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1PickupLocation(isDark),
                  _buildStep2DeliveryLocation(isDark),
                  _buildStep3Details(isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── App Bar ────────────────────────────────────────

  Widget _buildAppBar(Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (_currentStep > 0) {
                _prevStep();
              } else {
                Navigator.of(context).pop();
              }
            },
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
            '📦 إرسالية جديدة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
          ),
          const Spacer(),
          // Step counter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${_currentStep + 1}/3',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ─── Step Indicator ─────────────────────────────────

  Widget _buildStepIndicator(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
      child: Row(
        children: List.generate(5, (i) {
          // i=0 circle, i=1 line, i=2 circle, i=3 line, i=4 circle
          if (i.isEven) {
            final stepIndex = i ~/ 2;
            final isActive = stepIndex == _currentStep;
            final isCompleted = stepIndex < _currentStep;
            final color = isCompleted
                ? AppColors.success
                : isActive
                    ? AppColors.primary
                    : (isDark ? Colors.grey[700]! : Colors.grey[300]!);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isActive ? 40 : 32,
              height: isActive ? 40 : 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? AppColors.success
                    : isActive
                        ? AppColors.primary
                        : Colors.transparent,
                border: Border.all(color: color, width: 2),
                boxShadow: isActive
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 8)]
                    : null,
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _stepIcons[stepIndex],
                            color: isActive ? Colors.white : color,
                            size: isActive ? 18 : 14,
                          ),
                        ],
                      ),
              ),
            );
          } else {
            // Line
            final beforeStepIndex = i ~/ 2;
            final lineCompleted = beforeStepIndex < _currentStep;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: lineCompleted
                      ? AppColors.success
                      : (isDark ? Colors.grey[700] : Colors.grey[300]),
                ),
              ),
            );
          }
        }),
      ),
    );
  }

  // ─── Step 1: Pickup Location ────────────────────────

  Widget _buildStep1PickupLocation(bool isDark) {
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final borderColor = isDark ? Colors.white12 : Colors.grey[200]!;
    final hasLocation = _pickupLat != null && !_pickupOutOfBounds;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Header
          _buildStepHeader(
            icon: Icons.location_on,
            title: 'أين موقع الاستلام؟',
            subtitle: 'حدد الموقع الذي سيتم استلام الإرسالية منه',
            isDark: isDark,
            textColor: textColor,
            imagePath: 'assets/images/shipment_pickup_location.png',
          ).animate().fadeIn().slideY(begin: -0.1),

          const SizedBox(height: 24),

          // Location Card
          _buildLocationCard(
            isDark: isDark,
            cardColor: cardColor,
            textColor: textColor,
            borderColor: borderColor,
            hasLocation: hasLocation,
            lat: _pickupLat,
            lng: _pickupLng,
            isLoading: _isLoadingPickupLocation,
            onGpsTap: () => _getCurrentLocation(isPickup: true),
            onMapTap: () => _openMapPicker(isPickup: true),
          ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05),

          const SizedBox(height: 16),

          // Out of bounds warning
          if (_pickupOutOfBounds)
            _buildOutOfBoundsWarning(isDark).animate().fadeIn().shake(),

          const SizedBox(height: 24),

          // Next Button
          _buildNavigationButtons(isDark, showBack: false, canProceed: hasLocation),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ─── Step 2: Delivery Location ──────────────────────

  Widget _buildStep2DeliveryLocation(bool isDark) {
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final borderColor = isDark ? Colors.white12 : Colors.grey[200]!;
    final hasLocation = _deliveryLat != null && !_deliveryOutOfBounds;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Header
          _buildStepHeader(
            icon: Icons.flag,
            title: 'أين موقع التوصيل؟',
            subtitle: 'حدد الموقع الذي سيتم توصيل الإرسالية إليه',
            isDark: isDark,
            textColor: textColor,
            imagePath: 'assets/images/shipment_delivery_location.png',
          ).animate().fadeIn().slideY(begin: -0.1),

          const SizedBox(height: 24),

          // Location Card
          _buildLocationCard(
            isDark: isDark,
            cardColor: cardColor,
            textColor: textColor,
            borderColor: borderColor,
            hasLocation: hasLocation,
            lat: _deliveryLat,
            lng: _deliveryLng,
            isLoading: _isLoadingDeliveryLocation,
            onGpsTap: () => _getCurrentLocation(isPickup: false),
            onMapTap: () => _openMapPicker(isPickup: false),
          ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05),

          const SizedBox(height: 16),

          // Out of bounds warning
          if (_deliveryOutOfBounds)
            _buildOutOfBoundsWarning(isDark).animate().fadeIn().shake(),

          const SizedBox(height: 24),

          // Navigation Buttons
          _buildNavigationButtons(isDark, showBack: true, canProceed: hasLocation),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ─── Step 3: Shipment Details ───────────────────────

  Widget _buildStep3Details(bool isDark) {
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final borderColor = isDark ? Colors.white12 : Colors.grey[200]!;
    final hintColor = isDark ? AppColors.textSecondaryDark : AppColors.textHint;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),

            // Header
            _buildStepHeader(
              icon: Icons.description,
              title: 'تفاصيل الإرسالية',
              subtitle: 'أدخل وصف الإرسالية وحدد حجمها والسعر المقترح',
              isDark: isDark,
              textColor: textColor,
              imagePath: 'assets/images/shipment_details_banner.png',
            ).animate().fadeIn().slideY(begin: -0.1),

            const SizedBox(height: 20),

            // Route Summary
            _buildRouteSummary(isDark, cardColor, textColor, borderColor)
                .animate().fadeIn(delay: 50.ms),

            const SizedBox(height: 20),

            // Description Field
            _buildSectionLabel('📝 وصف الإرسالية', textColor),
            const SizedBox(height: 8),
            _buildInputField(
              controller: _descriptionController,
              icon: Icons.description_outlined,
              hint: 'مثال: ظرف مستندات، علبة هدية، طرد ملابس...',
              cardColor: cardColor,
              textColor: textColor,
              hintColor: hintColor,
              borderColor: borderColor,
              maxLines: 2,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'هذا الحقل مطلوب' : null,
            ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05),

            const SizedBox(height: 20),

            // Size Selection
            _buildSectionLabel('📏 حجم الإرسالية', textColor),
            const SizedBox(height: 10),
            _buildSizeSelector(isDark, cardColor, textColor)
                .animate().fadeIn(delay: 150.ms).slideY(begin: 0.05),

            const SizedBox(height: 20),

            // Price Field
            _buildSectionLabel('💰 سعر التوصيل المقترح', textColor),
            const SizedBox(height: 8),
            _buildInputField(
              controller: _priceController,
              icon: Icons.monetization_on_outlined,
              hint: 'مثال: 5000',
              cardColor: cardColor,
              textColor: textColor,
              hintColor: hintColor,
              borderColor: borderColor,
              keyboard: TextInputType.number,
              suffix: 'ج.س',
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'هذا الحقل مطلوب';
                final price = int.tryParse(v.trim());
                if (price == null || price < 10) return 'الحد الأدنى 10 ج.س';
                return null;
              },
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05),

            const SizedBox(height: 20),

            // Phone Field
            _buildSectionLabel('📱 رقم الهاتف للتواصل', textColor),
            const SizedBox(height: 8),
            _buildInputField(
              controller: _phoneController,
              icon: Icons.phone_outlined,
              hint: 'رقم الهاتف للتواصل',
              cardColor: cardColor,
              textColor: textColor,
              hintColor: hintColor,
              borderColor: borderColor,
              keyboard: TextInputType.phone,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'الرجاء إدخال رقم الهاتف' : null,
            ).animate().fadeIn(delay: 230.ms).slideY(begin: 0.05),

            const SizedBox(height: 20),

            // Image Picker (optional)
            _buildSectionLabel('📷 صورة الإرسالية (اختياري)', textColor),
            const SizedBox(height: 8),
            _buildImagePicker(isDark, cardColor, borderColor)
                .animate().fadeIn(delay: 260.ms).slideY(begin: 0.05),

            const SizedBox(height: 16),

            // Info Banner
            _buildInfoBanner(isDark).animate().fadeIn(delay: 280.ms),

            const SizedBox(height: 24),

            // Submit + Back
            Row(
              children: [
                // Back
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: _prevStep,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: const Text('السابق'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Submit
                Expanded(
                  flex: 2,
                  child: _buildSubmitButton(isDark),
                ),
              ],
            ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ─── Shared Widgets ─────────────────────────────────

  Widget _buildStepHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required Color textColor,
    String? imagePath,
  }) {
    return Column(
      children: [
        if (imagePath != null)
          Image.asset(
            imagePath,
            height: 140,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, color: Colors.white, size: 34),
            ),
          )
        else
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 34),
          ),
        const SizedBox(height: 16),
        Text(
          title,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildLocationCard({
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color borderColor,
    required bool hasLocation,
    required double? lat,
    required double? lng,
    required bool isLoading,
    required VoidCallback onGpsTap,
    required VoidCallback onMapTap,
  }) {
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
                          'تم تحديد الموقع - ${_detectCity(lat!, lng!)}',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                          style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // زر GPS
          InkWell(
            onTap: isLoading ? null : onGpsTap,
            borderRadius: hasLocation
                ? BorderRadius.zero
                : const BorderRadius.vertical(top: Radius.circular(19)),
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
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Icon(Icons.my_location, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تحديد موقعي الحالي',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'عبر GPS',
                          style: TextStyle(
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: isDark ? Colors.grey[600] : Colors.grey[300],
                    size: 16,
                  ),
                ],
              ),
            ),
          ),

          Divider(height: 1, indent: 16, endIndent: 16, color: borderColor),

          // زر الخريطة
          InkWell(
            onTap: onMapTap,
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
                    child: const Icon(Icons.map_outlined, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تحديد على الخريطة',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'اختر الموقع يدوياً',
                          style: TextStyle(
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: isDark ? Colors.grey[600] : Colors.grey[300],
                    size: 16,
                  ),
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

  Widget _buildNavigationButtons(bool isDark, {required bool showBack, required bool canProceed}) {
    return Row(
      children: [
        if (showBack) ...[
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                onPressed: _prevStep,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: const Text('السابق'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: showBack ? 2 : 1,
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              gradient: canProceed ? AppColors.primaryGradient : null,
              color: canProceed ? null : Colors.grey[400],
              borderRadius: BorderRadius.circular(14),
              boxShadow: canProceed
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: canProceed ? _nextStep : null,
                borderRadius: BorderRadius.circular(14),
                child: const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'التالي',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_back, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1);
  }

  Widget _buildRouteSummary(bool isDark, Color cardColor, Color textColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // From
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'من: ${_pickupLat != null ? _detectCity(_pickupLat!, _pickupLng!) : "---"}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (_pickupLat != null)
                Icon(Icons.check_circle, color: AppColors.success, size: 18),
            ],
          ),

          // Connector
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Row(
              children: [
                Column(
                  children: List.generate(3, (_) => Container(
                    width: 2,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 1),
                    color: isDark ? Colors.grey[600] : Colors.grey[300],
                  )),
                ),
              ],
            ),
          ),

          // To
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'إلى: ${_deliveryLat != null ? _detectCity(_deliveryLat!, _deliveryLng!) : "---"}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (_deliveryLat != null)
                Icon(Icons.check_circle, color: AppColors.success, size: 18),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label, Color textColor) {
    return Text(
      label,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
    );
  }

  Widget _buildSizeSelector(bool isDark, Color cardColor, Color textColor) {
    return Row(
      children: _sizes.map((s) {
        final isSelected = _size == s['value'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _size = s['value'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withOpacity(0.1)
                    : cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.primary : (isDark ? Colors.white12 : Colors.grey[200]!),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 8)]
                    : null,
              ),
              child: Column(
                children: [
                  Icon(
                    s['icon'] as IconData,
                    color: isSelected ? AppColors.primary : Colors.grey,
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s['label'] as String,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? AppColors.primary
                          : (isDark ? Colors.white70 : Colors.grey[700]),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s['desc'] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.grey[500] : Colors.grey[400],
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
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
    String? suffix,
    int maxLines = 1,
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
        maxLines: maxLines,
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
          suffixText: suffix,
          suffixStyle: TextStyle(color: textColor, fontWeight: FontWeight.w600),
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
              'سيرى المناديب إرساليتك ويمكنهم قبولها أو التفاوض على السعر',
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
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: _isLoading ? null : AppColors.primaryGradient,
        color: _isLoading ? Colors.grey[400] : null,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _isLoading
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
          onTap: _isLoading ? null : _submit,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.rocket_launch, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'نشر الإرسالية',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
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

  Widget _buildImagePicker(bool isDark, Color cardColor, Color borderColor) {
    return GestureDetector(
      onTap: _pickShipmentImage,
      child: Container(
        height: _shipmentImage != null ? 200 : 120,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _shipmentImage != null ? AppColors.primary : borderColor,
            width: _shipmentImage != null ? 2 : 1,
          ),
        ),
        child: _shipmentImage != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      _shipmentImage!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Remove button
                  Positioned(
                    top: 8,
                    left: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _shipmentImage = null),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                  // Change button
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text('تغيير', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_photo_alternate_outlined,
                        color: AppColors.primary, size: 28),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'اضغط لإضافة صورة',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'اختياري - تساعد المندوب في التعرف على الإرسالية',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
