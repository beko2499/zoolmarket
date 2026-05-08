import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة تفاصيل التوصيل
class DeliveryDetailsScreen extends StatefulWidget {
  final String orderId;

  const DeliveryDetailsScreen({super.key, required this.orderId});

  @override
  State<DeliveryDetailsScreen> createState() => _DeliveryDetailsScreenState();
}

class _DeliveryDetailsScreenState extends State<DeliveryDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _priceController = TextEditingController();

  Position? _userPosition;
  Position? _merchantPosition;
  double? _distance;
  bool _isLoadingLocation = false;
  bool _isSubmitting = false;
  OrderModel? _order;

  @override
  void initState() {
    super.initState();
    _loadOrderAndPhone();
  }

  Future<void> _loadOrderAndPhone() async {
    final ordersProvider = context.read<OrdersProvider>();
    await ordersProvider.getOrder(widget.orderId);
    _order = ordersProvider.currentOrder;

    final user = context.read<AuthProvider>().user;
    if (user?.phone != null) {
      _phoneController.text = user!.phone!;
    }

    // حساب سعر مقترح إذا كان لدينا موقع التاجر
    if (_order != null) {
      _loadMerchantLocation();
    }
  }

  Future<void> _loadMerchantLocation() async {
    if (_order == null) return;

    try {
      // جلب بيانات التاجر من API
      final result = await ApiService.get('/auth/user/${_order!.merchantId}');

      if (result['success'] == true && result['user'] != null) {
        final merchantInfo = result['user']['merchantInfo'] as Map<String, dynamic>?;
        
        if (merchantInfo != null) {
          final lat = (merchantInfo['latitude'] as num?)?.toDouble();
          final lng = (merchantInfo['longitude'] as num?)?.toDouble();
          
          if (lat != null && lng != null) {
            setState(() {
              _merchantPosition = Position(
                latitude: lat,
                longitude: lng,
                timestamp: DateTime.now(),
                accuracy: 0,
                altitude: 0,
                altitudeAccuracy: 0,
                heading: 0,
                headingAccuracy: 0,
                speed: 0,
                speedAccuracy: 0,
              );
            });
            debugPrint('Merchant location loaded: $lat, $lng');
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading merchant location: $e');
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      // التحقق من الصلاحيات
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showError('يجب السماح بالوصول للموقع');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showError('يجب السماح بالوصول للموقع من إعدادات الجهاز');
        return;
      }

      // الحصول على الموقع
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userPosition = position;
      });

      // حساب المسافة إذا كان لدينا موقع التاجر
      _calculateDistance();

    } catch (e) {
      _showError('فشل الحصول على الموقع: $e');
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _calculateDistance() {
    if (_userPosition != null && _merchantPosition != null) {
      final distanceInMeters = Geolocator.distanceBetween(
        _merchantPosition!.latitude,
        _merchantPosition!.longitude,
        _userPosition!.latitude,
        _userPosition!.longitude,
      );
      setState(() {
        _distance = distanceInMeters / 1000; // تحويل لكيلومتر
        // حساب سعر مقترح: 10 ج.س لكل كيلومتر (الحد الأدنى 20)
        final suggestedPrice = (_distance! * 10).clamp(20, 500);
        _priceController.text = suggestedPrice.toStringAsFixed(0);
      });
    }
  }

  void _showError(String message) {
    if (mounted) {
      TopSnackBar.error(context, message);
    }
  }

  Future<void> _submitDeliveryRequest() async {
    if (!_formKey.currentState!.validate()) return;

    if (_userPosition == null) {
      _showError('يرجى تحديد موقعك أولاً');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final ordersProvider = context.read<OrdersProvider>();
      final user = context.read<AuthProvider>().user;

      final deliveryInfo = DeliveryInfo(
        city: user?.city ?? '',
        address: _addressController.text.trim(),
        description: _descriptionController.text.trim(),
        phone: _phoneController.text.trim(),
        latitude: _userPosition!.latitude,
        longitude: _userPosition!.longitude,
        merchantLatitude: _merchantPosition?.latitude,
        merchantLongitude: _merchantPosition?.longitude,
        distance: _distance,
        proposedPrice: double.tryParse(_priceController.text) ?? 0,
        isPublished: true, // نشر للمندوبين
      );

      await ordersProvider.setDeliveryInfo(widget.orderId, deliveryInfo);

      if (mounted) {
                TopSnackBar.success(context, 'تم إرسال الطلب للمندوبين!');
        context.go(AppRoutes.userOrders);
      }
    } catch (e) {
      _showError('حدث خطأ: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل التوصيل'),
      ),
      body: Consumer<OrdersProvider>(
        builder: (context, ordersProvider, _) {
          if (ordersProvider.isLoading) {
            return const LoadingIndicator();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // عنوان
                  Text(
                    'أين تريد التوصيل؟',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ).animate().fadeIn(),

                  const SizedBox(height: 24),

                  // زر تحديد الموقع
                  _buildLocationSection(),

                  const SizedBox(height: 24),

                  // حقل العنوان
                  _buildTextField(
                    controller: _addressController,
                    label: 'العنوان التفصيلي',
                    hint: 'مثال: شارع النيل، عمارة 5، شقة 10',
                    icon: Icons.location_on_outlined,
                    validator: (v) => v?.isEmpty == true ? 'مطلوب' : null,
                  ),

                  const SizedBox(height: 16),

                  // وصف إضافي
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'وصف إضافي (اختياري)',
                    hint: 'مثال: بجانب المسجد الكبير',
                    icon: Icons.description_outlined,
                    maxLines: 2,
                  ),

                  const SizedBox(height: 16),

                  // رقم الهاتف
                  _buildTextField(
                    controller: _phoneController,
                    label: 'رقم الهاتف للتواصل',
                    hint: '09XXXXXXXX',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (v) => v?.isEmpty == true ? 'مطلوب' : null,
                  ),

                  const SizedBox(height: 24),

                  // المسافة والسعر
                  _buildPriceSection(),

                  const SizedBox(height: 32),

                  // زر الإرسال
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitDeliveryRequest,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.send),
                                SizedBox(width: 8),
                                Text('إرسال للمندوبين'),
                              ],
                            ),
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _userPosition != null ? AppColors.success : AppColors.textHint,
          width: _userPosition != null ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _userPosition != null
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _userPosition != null ? Icons.check_circle : Icons.gps_fixed,
                  color: _userPosition != null ? AppColors.success : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _userPosition != null ? 'تم تحديد الموقع' : 'تحديد موقعك',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (_userPosition != null)
                      Text(
                        '${_userPosition!.latitude.toStringAsFixed(4)}, ${_userPosition!.longitude.toStringAsFixed(4)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
              if (_isLoadingLocation)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton.icon(
                  onPressed: _getCurrentLocation,
                  icon: const Icon(Icons.my_location, size: 18),
                  label: Text(_userPosition != null ? 'تحديث' : 'تحديد'),
                ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn().slideX(begin: -0.1);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ).animate().fadeIn().slideX(begin: 0.1);
  }

  Widget _buildPriceSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.1),
            AppColors.secondary.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.delivery_dining, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'تكلفة التوصيل',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),

          if (_distance != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.straighten, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'المسافة: ${_distance!.toStringAsFixed(1)} كم',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          TextFormField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'السعر المقترح (ج.س)',
              hintText: 'أدخل السعر الذي تقترحه',
              prefixIcon: const Icon(Icons.attach_money),
              suffixText: 'ج.س',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (v) {
              if (v?.isEmpty == true) return 'مطلوب';
              final price = double.tryParse(v!);
              if (price == null || price < 10) return 'الحد الأدنى 10 ج.س';
              return null;
            },
          ),

          const SizedBox(height: 8),
          Text(
            'ملاحظة: المندوب قد يتفاوض معك على السعر',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms);
  }
}
