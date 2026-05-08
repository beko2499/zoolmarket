import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/models/models.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة تسجيل التاجر - متوافقة مع الهوية البصرية
class MerchantRegistrationScreen extends StatefulWidget {
  const MerchantRegistrationScreen({super.key});

  @override
  State<MerchantRegistrationScreen> createState() => _MerchantRegistrationScreenState();
}

class _MerchantRegistrationScreenState extends State<MerchantRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _storeDescController = TextEditingController();
  final _storeAddressController = TextEditingController();

  String? _selectedCity;
  String? _selectedBusinessType;
  String? _idCardPath;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _isGettingLocation = false;
  double? _latitude;
  double? _longitude;

  final List<String> _cities = [
    'الخرطوم', 'أم درمان', 'بحري',
  ];

  final List<String> _businessTypes = [
    'مطعم', 'ملابس', 'إلكترونيات', 'بقالة', 'صيدلية', 'مكتبة', 'أثاث', 'أجهزة منزلية', 'أخرى',
  ];

  @override
  void dispose() {
    _storeNameController.dispose();
    _storeDescController.dispose();
    _storeAddressController.dispose();
    super.dispose();
  }

  Future<void> _pickIdCard() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _idCardPath = image.path);
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          TopSnackBar.error(context, 'الرجاء تفعيل خدمة الموقع');
        }
        setState(() => _isGettingLocation = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            TopSnackBar.error(context, 'تم رفض إذن الموقع');
          }
          setState(() => _isGettingLocation = false);
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          TopSnackBar.error(context, 'إذن الموقع مرفوض نهائياً');
        }
        setState(() => _isGettingLocation = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });

      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty && mounted) {
          final place = placemarks.first;
          final address = [place.street, place.subLocality, place.locality]
              .where((s) => s != null && s.isNotEmpty).join('، ');
          _storeAddressController.text = address.isNotEmpty ? address : 'موقع محدد';
        }
      } catch (e) {
        _storeAddressController.text = 'موقع: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      }

      if (mounted) {
        TopSnackBar.success(context, 'تم تحديد الموقع بنجاح ✓');
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'فشل تحديد الموقع: $e');
      }
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // التحقق من رفع صورة الهوية
    if (_idCardPath == null) {
      TopSnackBar.error(context, 'الرجاء رفع صورة بطاقة الهوية');
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? idCardUrl;
      if (_idCardPath != null) {
        setState(() => _isUploading = true);
        idCardUrl = await CloudinaryService.uploadImage(_idCardPath!);
        setState(() => _isUploading = false);
        
        if (idCardUrl == null && mounted) {
          TopSnackBar.error(context, 'فشل رفع صورة الهوية');
          setState(() => _isLoading = false);
          return;
        }
      }

      final merchantInfo = MerchantInfo(
        storeName: _storeNameController.text.trim(),
        storeDescription: _storeDescController.text.trim(),
        storeAddress: _storeAddressController.text.trim(),
        businessType: _selectedBusinessType,
        idCardImage: idCardUrl,
        latitude: _latitude,
        longitude: _longitude,
      );

      final success = await context.read<AuthProvider>().updateMerchantInfo(merchantInfo);

      if (success && mounted) {
        await context.read<AuthProvider>().updateCity(_selectedCity ?? '');
        context.go(AppRoutes.merchantDashboard);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _logout() async {
    await context.read<AuthProvider>().signOut();
    if (mounted) context.go(AppRoutes.roleSelection);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    
    // ألوان من الهوية البصرية
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final inputBg = isDark ? AppColors.surfaceVariantDark : AppColors.surface;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final hintColor = isDark ? AppColors.textSecondaryDark : AppColors.textHint;
    final borderColor = isDark ? const Color(0xFF404040) : const Color(0xFFE8E0D4);
    
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(isDark, textColor),
                _buildHeroSection(isDark, textColor),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),

                      // ---------- بطاقة النموذج ----------
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: (isDark ? Colors.black : AppColors.primary).withOpacity(isDark ? 0.3 : 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // عنوان القسم
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.store_mall_directory_rounded, color: AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'معلومات المتجر',
                                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                                ),
                              ],
                            ).animate().fadeIn(delay: 100.ms),
                            const SizedBox(height: 20),

                            _buildTextField(
                              controller: _storeNameController,
                              icon: Icons.storefront_outlined,
                              hint: 'اسم المتجر',
                              isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor,
                              validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال اسم المتجر' : null,
                            ).animate().fadeIn(delay: 150.ms).slideX(begin: 0.05, end: 0),
                            
                            const SizedBox(height: 14),
                            
                            _buildTextField(
                              controller: _storeDescController,
                              icon: Icons.description_outlined,
                              hint: 'وصف المتجر',
                              maxLines: 2,
                              isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor,
                              validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال وصف المتجر' : null,
                            ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.05, end: 0),
                            
                            const SizedBox(height: 14),
                            
                            _buildDropdown(
                              value: _selectedBusinessType,
                              icon: Icons.business_outlined,
                              hint: 'نوع النشاط',
                              items: _businessTypes,
                              onChanged: (v) => setState(() => _selectedBusinessType = v),
                              isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor, cardBg: cardBg,
                              validator: (v) => v == null ? 'الرجاء اختيار نوع النشاط' : null,
                            ).animate().fadeIn(delay: 250.ms).slideX(begin: 0.05, end: 0),
                          ],
                        ),
                      ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.02, end: 0),

                      const SizedBox(height: 16),

                      // ---------- بطاقة الموقع ----------
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: (isDark ? Colors.black : AppColors.primary).withOpacity(isDark ? 0.3 : 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'الموقع والعنوان',
                                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                                ),
                              ],
                            ).animate().fadeIn(delay: 300.ms),
                            const SizedBox(height: 20),

                            _buildAddressField(isDark, inputBg, textColor, hintColor, borderColor)
                                .animate().fadeIn(delay: 350.ms).slideX(begin: 0.05, end: 0),

                            const SizedBox(height: 14),
                            
                            _buildDropdown(
                              value: _selectedCity,
                              icon: Icons.location_city_outlined,
                              hint: 'المدينة',
                              items: _cities,
                              onChanged: (v) => setState(() => _selectedCity = v),
                              isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor, cardBg: cardBg,
                              validator: (v) => v == null ? 'الرجاء اختيار المدينة' : null,
                            ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.05, end: 0),
                          ],
                        ),
                      ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.02, end: 0),
                      
                      const SizedBox(height: 16),

                      // ---------- بطاقة الهوية ----------
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: (isDark ? Colors.black : AppColors.primary).withOpacity(isDark ? 0.3 : 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.badge_outlined, color: AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'التحقق من الهوية',
                                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                                ),
                              ],
                            ).animate().fadeIn(delay: 450.ms),
                            const SizedBox(height: 20),

                            _buildIdCardPicker(isDark, inputBg, textColor, borderColor)
                                .animate().fadeIn(delay: 500.ms).slideX(begin: 0.05, end: 0),
                          ],
                        ),
                      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.02, end: 0),
                      
                      const SizedBox(height: 20),
                      
                      // ملاحظة
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withOpacity(0.08),
                              AppColors.secondary.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'ستتم مراجعة بياناتك وتفعيل حسابك خلال 24 ساعة',
                                style: GoogleFonts.cairo(
                                  color: isDark ? AppColors.primaryLight : AppColors.primaryDark,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 550.ms),
                      
                      const SizedBox(height: 24),
                      
                      // زر التسجيل
                      Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_circle_outline, size: 22),
                                    const SizedBox(width: 8),
                                    Text(
                                      'إكمال التسجيل',
                                      style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                        ),
                      ).animate().fadeIn(delay: 600.ms).scale(begin: const Offset(0.96, 0.96)),
                      
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: _logout,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout, color: AppColors.error.withOpacity(0.8), size: 18),
                  const SizedBox(width: 6),
                  Text('خروج', style: GoogleFonts.cairo(color: AppColors.error.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.store_rounded, color: AppColors.primary, size: 16),
                const SizedBox(width: 6),
                Text('تسجيل التاجر', style: GoogleFonts.cairo(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(bool isDark, Color textColor) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [AppColors.primary.withOpacity(0.15), AppColors.secondary.withOpacity(0.08)]
              : [AppColors.primary.withOpacity(0.08), AppColors.surfaceVariant.withOpacity(0.5)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          // صورة الهيرو
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/merchant_register_hero.png',
              height: 140,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.store_rounded, color: Colors.white, size: 40),
              ),
            ),
          ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8)),
          const SizedBox(height: 16),
          Text(
            'أهلاً بك في منصة التجار',
            style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 6),
          Text(
            'أكمل معلوماتك للبدء في البيع',
            style: GoogleFonts.cairo(fontSize: 14, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 150.ms),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    required bool isDark,
    required Color inputBg,
    required Color textColor,
    required Color hintColor,
    required Color borderColor,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: GoogleFonts.cairo(color: textColor, fontSize: 14),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(color: hintColor, fontSize: 14),
        filled: true,
        fillColor: inputBg,
        prefixIcon: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor, width: 1)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.error)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required IconData icon,
    required String hint,
    required List<String> items,
    required void Function(String?) onChanged,
    required bool isDark,
    required Color inputBg,
    required Color textColor,
    required Color hintColor,
    required Color borderColor,
    required Color cardBg,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      validator: validator,
      dropdownColor: cardBg,
      style: GoogleFonts.cairo(color: textColor, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(color: hintColor, fontSize: 14),
        filled: true,
        fillColor: inputBg,
        prefixIcon: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor, width: 1)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildAddressField(bool isDark, Color inputBg, Color textColor, Color hintColor, Color borderColor) {
    return Container(
      decoration: BoxDecoration(
        color: inputBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _latitude != null ? AppColors.success.withOpacity(0.5) : borderColor),
      ),
      child: Row(
        children: [
          Container(
            margin: const EdgeInsets.only(right: 10, left: 4),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.location_on_outlined, color: _latitude != null ? AppColors.success : AppColors.primary, size: 18),
          ),
          Expanded(
            child: TextFormField(
              controller: _storeAddressController,
              style: GoogleFonts.cairo(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'عنوان المتجر',
                hintStyle: GoogleFonts.cairo(color: hintColor, fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال العنوان' : null,
            ),
          ),
          GestureDetector(
            onTap: _isGettingLocation ? null : _getCurrentLocation,
            child: Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: _isGettingLocation
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.my_location, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text('تحديد الموقع', style: GoogleFonts.cairo(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdCardPicker(bool isDark, Color inputBg, Color textColor, Color borderColor) {
    final isSelected = _idCardPath != null;
    return GestureDetector(
      onTap: _pickIdCard,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: inputBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.success.withOpacity(0.5) : borderColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.success.withOpacity(0.1) : AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSelected ? Icons.check_circle_rounded : Icons.credit_card_outlined,
                color: isSelected ? AppColors.success : AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'صورة بطاقة الهوية',
                    style: GoogleFonts.cairo(color: textColor, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isSelected ? 'تم اختيار الصورة ✓' : 'اضغط لاختيار صورة',
                    style: GoogleFonts.cairo(
                      color: isSelected ? AppColors.success : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : AppColors.textSecondary).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.upload_rounded, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
