import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// صفحة تعديل معلومات المتجر - متوافقة مع الهوية البصرية
class EditMerchantScreen extends StatefulWidget {
  const EditMerchantScreen({super.key});

  @override
  State<EditMerchantScreen> createState() => _EditMerchantScreenState();
}

class _EditMerchantScreenState extends State<EditMerchantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _storeDescController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _phoneController = TextEditingController();
  
  String? _selectedCity;
  String? _selectedBusinessType;
  bool _isLoading = false;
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
  void initState() {
    super.initState();
    _loadCurrentData();
  }

  void _loadCurrentData() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      final merchant = user.merchantInfo;
      _storeNameController.text = merchant?.storeName ?? '';
      _storeDescController.text = merchant?.storeDescription ?? '';
      _storeAddressController.text = merchant?.storeAddress ?? '';
      _phoneController.text = user.phone ?? '';
      _selectedCity = user.city;
      _selectedBusinessType = merchant?.businessType;
      _latitude = merchant?.latitude;
      _longitude = merchant?.longitude;
    }
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _storeDescController.dispose();
    _storeAddressController.dispose();
    _phoneController.dispose();
    super.dispose();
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
    setState(() => _isLoading = true);

    try {
      final merchantInfo = MerchantInfo(
        storeName: _storeNameController.text.trim(),
        storeDescription: _storeDescController.text.trim(),
        storeAddress: _storeAddressController.text.trim(),
        businessType: _selectedBusinessType,
        latitude: _latitude,
        longitude: _longitude,
        // الحفاظ على البيانات الموجودة
        idCardImage: context.read<AuthProvider>().user?.merchantInfo?.idCardImage,
        coverImage: context.read<AuthProvider>().user?.merchantInfo?.coverImage,
      );

      final success = await context.read<AuthProvider>().updateMerchantInfo(merchantInfo);
      
      if (success && _phoneController.text.isNotEmpty) {
        await context.read<AuthProvider>().updatePhone(_phoneController.text.trim());
      }

      if (success && mounted) {
        await context.read<AuthProvider>().updateCity(_selectedCity ?? '');
        
        TopSnackBar.success(context, 'تم تحديث معلومات المتجر بنجاح ✓');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'حدث خطأ: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // ألوان من الهوية البصرية
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final inputBg = isDark ? AppColors.surfaceVariantDark : AppColors.surface;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final hintColor = isDark ? AppColors.textSecondaryDark : AppColors.textHint;
    final borderColor = isDark ? const Color(0xFF404040) : const Color(0xFFE8E0D4);
    
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'تعديل معلومات المتجر',
          style: GoogleFonts.cairo(color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : AppColors.textPrimary).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.arrow_forward_ios, color: textColor, size: 18),
          ),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  // ---------- بطاقة معلومات المتجر ----------
                  _buildSectionCard(
                    isDark: isDark,
                    cardBg: cardBg,
                    icon: Icons.store_mall_directory_rounded,
                    title: 'معلومات المتجر',
                    delay: 100,
                    children: [
                      _buildTextField(
                        controller: _storeNameController,
                        icon: Icons.storefront_outlined,
                        hint: 'اسم المتجر',
                        isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor,
                        validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال اسم المتجر' : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _storeDescController,
                        icon: Icons.description_outlined,
                        hint: 'وصف المتجر',
                        maxLines: 2,
                        isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor,
                        validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال وصف المتجر' : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _phoneController,
                        icon: Icons.phone_outlined,
                        hint: 'رقم الهاتف',
                        keyboardType: TextInputType.phone,
                        isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor,
                        validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال رقم الهاتف' : null,
                      ),
                      const SizedBox(height: 14),
                      _buildDropdown(
                        value: _selectedBusinessType,
                        icon: Icons.business_outlined,
                        hint: 'نوع النشاط',
                        items: _businessTypes,
                        onChanged: (v) => setState(() => _selectedBusinessType = v),
                        isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor, cardBg: cardBg,
                        validator: (v) => v == null ? 'الرجاء اختيار نوع النشاط' : null,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ---------- بطاقة الموقع ----------
                  _buildSectionCard(
                    isDark: isDark,
                    cardBg: cardBg,
                    icon: Icons.location_on_rounded,
                    title: 'الموقع والعنوان',
                    delay: 250,
                    children: [
                      _buildAddressField(isDark, inputBg, textColor, hintColor, borderColor),
                      const SizedBox(height: 14),
                      _buildDropdown(
                        value: _selectedCity,
                        icon: Icons.location_city_outlined,
                        hint: 'المدينة',
                        items: _cities,
                        onChanged: (v) => setState(() => _selectedCity = v),
                        isDark: isDark, inputBg: inputBg, textColor: textColor, hintColor: hintColor, borderColor: borderColor, cardBg: cardBg,
                        validator: (v) => v == null ? 'الرجاء اختيار المدينة' : null,
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // زر الحفظ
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
                                const Icon(Icons.save_outlined, size: 22),
                                const SizedBox(width: 8),
                                Text(
                                  'حفظ التغييرات',
                                  style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                    ),
                  ).animate().fadeIn(delay: 400.ms).scale(begin: const Offset(0.96, 0.96)),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required bool isDark,
    required Color cardBg,
    required IconData icon,
    required String title,
    required int delay,
    required List<Widget> children,
  }) {
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return Container(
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
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(begin: 0.02, end: 0);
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
                        Text('تحديد', style: GoogleFonts.cairo(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
