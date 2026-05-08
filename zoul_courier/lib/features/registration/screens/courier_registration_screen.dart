import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/top_snackbar.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';

/// شاشة تسجيل المندوب - 6 خطوات - متصلة بالسيرفر
class CourierRegistrationScreen extends StatefulWidget {
  const CourierRegistrationScreen({super.key});

  @override
  State<CourierRegistrationScreen> createState() => _CourierRegistrationScreenState();
}

class _CourierRegistrationScreenState extends State<CourierRegistrationScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 6;
  bool _isSubmitting = false;
  String _submitStatus = '';

  // Step 1: Personal Info
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  String? _selectedCity;

  // Step 2: ID Card
  File? _idFrontImage;
  File? _idBackImage;

  // Step 3: Selfie
  File? _selfieImage;

  // Step 3: License
  File? _licenseFrontImage;
  File? _licenseBackImage;

  // Step 4: Vehicle Registration
  File? _vehicleRegImage;

  // Step 5: Vehicle Info & Photos
  String? _vehicleType;
  final _vehicleColorController = TextEditingController();
  final _vehicleModelController = TextEditingController();
  final _vehiclePlateController = TextEditingController();
  File? _vehiclePhoto1;
  File? _vehiclePhoto2;
  File? _vehiclePhoto3;
  File? _vehiclePhoto4;

  final _formKeys = List.generate(6, (_) => GlobalKey<FormState>());

  final List<String> _cities = [
    'الخرطوم', 'أم درمان', 'بحري',
  ];

  @override
  void initState() {
    super.initState();
    // ملء البيانات من الحساب الحالي
    final auth = context.read<AuthProvider>();
    if (auth.userName.isNotEmpty) {
      _nameController.text = auth.userName;
    }
    if (auth.userPhone.isNotEmpty) {
      _phoneController.text = auth.userPhone;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _vehicleColorController.dispose();
    _vehicleModelController.dispose();
    _vehiclePlateController.dispose();
    super.dispose();
  }

  Future<File?> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 80);
    if (picked != null) return File(picked.path);
    return null;
  }

  void _nextStep() {
    if (_formKeys[_currentStep].currentState?.validate() ?? false) {
      if (!_validateCurrentStep()) return;
      if (_currentStep < _totalSteps - 1) {
        _pageController.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
        setState(() => _currentStep++);
      } else {
        _submit();
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
      setState(() => _currentStep--);
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 1:
        if (_idFrontImage == null || _idBackImage == null) { _showError('يرجى إضافة صورتي الهوية'); return false; }
        return true;
      case 2:
        if (_selfieImage == null) { _showError('يرجى التقاط صورة سيلفي'); return false; }
        return true;
      case 3:
        if (_licenseFrontImage == null || _licenseBackImage == null) { _showError('يرجى إضافة صورتي الرخصة'); return false; }
        return true;
      case 4:
        if (_vehicleRegImage == null) { _showError('يرجى إضافة صورة ترخيص المركبة'); return false; }
        return true;
      case 5:
        if (_vehiclePhoto1 == null || _vehiclePhoto2 == null || _vehiclePhoto3 == null || _vehiclePhoto4 == null) { _showError('يرجى إضافة 4 صور للمركبة'); return false; }
        return true;
      default:
        return true;
    }
  }

  void _showError(String msg) {
    TopSnackBar.error(context, msg);
  }

  /// رفع صورة واحدة مع عرض الحالة
  Future<String?> _uploadSingleImage(File file, String label) async {
    setState(() => _submitStatus = 'جاري رفع $label...');
    final url = await ApiService.uploadImage(file);
    if (url == null) {
      _showError('فشل رفع $label');
    }
    return url;
  }

  /// الإرسال الحقيقي للسيرفر
  Future<void> _submit() async {
    setState(() { _isSubmitting = true; _submitStatus = 'جاري رفع الصور...'; });

    try {
      // رفع جميع الصور
      final idFrontUrl = await _uploadSingleImage(_idFrontImage!, 'صورة الهوية الأمامية');
      if (idFrontUrl == null) { setState(() => _isSubmitting = false); return; }

      final idBackUrl = await _uploadSingleImage(_idBackImage!, 'صورة الهوية الخلفية');
      if (idBackUrl == null) { setState(() => _isSubmitting = false); return; }

      final selfieUrl = await _uploadSingleImage(_selfieImage!, 'صورة السيلفي');
      if (selfieUrl == null) { setState(() => _isSubmitting = false); return; }

      final licenseFrontUrl = await _uploadSingleImage(_licenseFrontImage!, 'صورة الرخصة الأمامية');
      if (licenseFrontUrl == null) { setState(() => _isSubmitting = false); return; }

      final licenseBackUrl = await _uploadSingleImage(_licenseBackImage!, 'صورة الرخصة الخلفية');
      if (licenseBackUrl == null) { setState(() => _isSubmitting = false); return; }

      final vehicleRegUrl = await _uploadSingleImage(_vehicleRegImage!, 'صورة ترخيص المركبة');
      if (vehicleRegUrl == null) { setState(() => _isSubmitting = false); return; }

      final vehiclePhoto1Url = await _uploadSingleImage(_vehiclePhoto1!, 'صورة المركبة 1');
      if (vehiclePhoto1Url == null) { setState(() => _isSubmitting = false); return; }

      final vehiclePhoto2Url = await _uploadSingleImage(_vehiclePhoto2!, 'صورة المركبة 2');
      if (vehiclePhoto2Url == null) { setState(() => _isSubmitting = false); return; }

      final vehiclePhoto3Url = await _uploadSingleImage(_vehiclePhoto3!, 'صورة المركبة 3');
      if (vehiclePhoto3Url == null) { setState(() => _isSubmitting = false); return; }

      final vehiclePhoto4Url = await _uploadSingleImage(_vehiclePhoto4!, 'صورة المركبة 4');
      if (vehiclePhoto4Url == null) { setState(() => _isSubmitting = false); return; }

      // إرسال البيانات للسيرفر
      setState(() => _submitStatus = 'جاري إرسال البيانات...');

      final auth = context.read<AuthProvider>();
      final result = await auth.updateProfile({
        'name': _nameController.text.trim(),
        'city': _selectedCity ?? '',
        'role': 'courier',
        'profileImage': selfieUrl,
        'courierInfo': {
          'vehicleType': _vehicleType ?? '',
          'vehiclePlate': _vehiclePlateController.text.trim(),
          'vehicleColor': _vehicleColorController.text.trim(),
          'vehicleModel': _vehicleModelController.text.trim(),
          'licenseImage': licenseFrontUrl,
          'licenseBackImage': licenseBackUrl,
          'vehicleImage': vehiclePhoto1Url,
          'vehicleImage2': vehiclePhoto2Url,
          'vehicleImage3': vehiclePhoto3Url,
          'vehicleImage4': vehiclePhoto4Url,
          'vehicleRegImage': vehicleRegUrl,
          'idCardImage': idFrontUrl,
          'idCardBackImage': idBackUrl,
          'selfieImage': selfieUrl,
          'workCity': _selectedCity ?? '',
          'address': _addressController.text.trim(),
        },
      });

      if (!mounted) return;

      if (result['success'] == true) {
        context.go(AppRoutes.pendingApproval);
      } else {
        _showError(result['error'] ?? 'فشل إرسال الطلب');
        setState(() => _isSubmitting = false);
      }
    } catch (e) {
      if (mounted) {
        _showError('حدث خطأ: ${e.toString()}');
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);
    final hintColor = isDark ? Colors.grey[500]! : Colors.grey[400]!;
    final inputBg = isDark ? const Color(0xFF0F3460) : const Color(0xFFF5F5F5);
    final borderColor = isDark ? Colors.grey[700]! : Colors.grey[200]!;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(isDark, textColor),
                _buildStepIndicator(isDark),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildStep1(isDark, textColor, hintColor, inputBg, borderColor),
                      _buildStep2(isDark, textColor, borderColor),
                      _buildStepSelfie(isDark, textColor, borderColor),
                      _buildStep3(isDark, textColor, borderColor),
                      _buildStep4(isDark, textColor, borderColor),
                      _buildStep5(isDark, textColor, hintColor, inputBg, borderColor),
                    ],
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: _buildNavButtons(isDark),
            ),
            // شاشة التحميل
            if (_isSubmitting)
              Container(
                color: Colors.black54,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: AppColors.primary),
                        const SizedBox(height: 20),
                        Text(_submitStatus, style: TextStyle(color: textColor, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
          Text('تسجيل مندوب', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 4),
          Text('الخطوة ${_currentStep + 1} من $_totalSteps',
            style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1, end: 0);
  }

  Widget _buildStepIndicator(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Row(
        children: List.generate(_totalSteps * 2 - 1, (index) {
          if (index.isOdd) {
            final s = index ~/ 2;
            return Expanded(child: Container(height: 3, color: s < _currentStep ? AppColors.primary : (isDark ? Colors.grey[700] : Colors.grey[300])));
          }
          final step = index ~/ 2;
          final isActive = step == _currentStep;
          final isCompleted = step < _currentStep;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: isActive ? 36 : 28, height: isActive ? 36 : 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted ? AppColors.primary : (isActive ? AppColors.primary.withOpacity(0.15) : (isDark ? AppColors.surfaceDark : Colors.grey[200])),
              border: isActive ? Border.all(color: AppColors.primary, width: 2.5) : null,
              boxShadow: isActive ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 8)] : null,
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : Text('${step + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? AppColors.primary : Colors.grey[500])),
            ),
          );
        }),
      ),
    ).animate().fadeIn(delay: 100.ms);
  }

  // ===== STEP 1: Personal Info =====
  Widget _buildStep1(bool isDark, Color textColor, Color hintColor, Color inputBg, Color borderColor) {
    return Form(
      key: _formKeys[0],
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _stepTitle('المعلومات الشخصية', Icons.person_outline, textColor),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset('assets/images/registration/step1_personal.png', height: 150, width: double.infinity, fit: BoxFit.contain),
          ),
          const SizedBox(height: 20),
          _input(_nameController, 'الاسم الكامل', Icons.person_outline, isDark, inputBg, textColor, hintColor, borderColor),
          const SizedBox(height: 14),
          _input(_phoneController, 'رقم الهاتف', Icons.phone_outlined, isDark, inputBg, textColor, hintColor, borderColor, keyboard: TextInputType.phone),
          const SizedBox(height: 14),
          _dropdown(isDark, inputBg, textColor, hintColor, borderColor),
          const SizedBox(height: 14),
          _input(_addressController, 'عنوان السكن', Icons.home_outlined, isDark, inputBg, textColor, hintColor, borderColor, lines: 2),
        ]),
      ),
    ).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== STEP 2: ID =====
  Widget _buildStep2(bool isDark, Color textColor, Color borderColor) {
    return Form(key: _formKeys[1], child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepTitle('بطاقة الهوية', Icons.badge_outlined, textColor),
        const SizedBox(height: 8),
        Text('قم بتصوير الوجه الأمامي والخلفي لبطاقة الهوية', style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]), textAlign: TextAlign.right),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/images/registration/step2_id.png', height: 150, width: double.infinity, fit: BoxFit.contain),
        ),
        const SizedBox(height: 24),
        _imagePicker('الوجه الأمامي', _idFrontImage, () async { final f = await _pickImage(); if (f != null) setState(() => _idFrontImage = f); }, isDark, borderColor),
        const SizedBox(height: 16),
        _imagePicker('الوجه الخلفي', _idBackImage, () async { final f = await _pickImage(); if (f != null) setState(() => _idBackImage = f); }, isDark, borderColor),
      ]),
    )).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== STEP 3: Selfie =====
  Widget _buildStepSelfie(bool isDark, Color textColor, Color borderColor) {
    return Form(key: _formKeys[2], child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepTitle('صورة سيلفي', Icons.camera_front_outlined, textColor),
        const SizedBox(height: 8),
        Text('التقط صورة سيلفي واضحة لوجهك للتحقق من هويتك', style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]), textAlign: TextAlign.right),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/images/registration/step3_selfie.png', height: 150, width: double.infinity, fit: BoxFit.contain),
        ),
        const SizedBox(height: 24),
        _imagePicker('صورة سيلفي', _selfieImage, () async { final f = await _pickImage(); if (f != null) setState(() => _selfieImage = f); }, isDark, borderColor, height: 240),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(Icons.info_outline, color: AppColors.info, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text('تأكد أن وجهك واضح والإضاءة جيدة', style: TextStyle(fontSize: 12, color: AppColors.info))),
          ]),
        ),
      ]),
    )).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== STEP 4: License =====
  Widget _buildStep3(bool isDark, Color textColor, Color borderColor) {
    return Form(key: _formKeys[3], child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepTitle('رخصة القيادة', Icons.card_membership, textColor),
        const SizedBox(height: 8),
        Text('قم بتصوير الوجه الأمامي والخلفي لرخصة القيادة', style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]), textAlign: TextAlign.right),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/images/registration/step4_license.png', height: 150, width: double.infinity, fit: BoxFit.contain),
        ),
        const SizedBox(height: 24),
        _imagePicker('الوجه الأمامي', _licenseFrontImage, () async { final f = await _pickImage(); if (f != null) setState(() => _licenseFrontImage = f); }, isDark, borderColor),
        const SizedBox(height: 16),
        _imagePicker('الوجه الخلفي', _licenseBackImage, () async { final f = await _pickImage(); if (f != null) setState(() => _licenseBackImage = f); }, isDark, borderColor),
      ]),
    )).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== STEP 4: Vehicle Reg =====
  Widget _buildStep4(bool isDark, Color textColor, Color borderColor) {
    return Form(key: _formKeys[4], child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepTitle('ترخيص المركبة', Icons.description_outlined, textColor),
        const SizedBox(height: 8),
        Text('قم بتصوير وثيقة ترخيص المركبة', style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]), textAlign: TextAlign.right),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/images/registration/step5_vehicle_reg.png', height: 150, width: double.infinity, fit: BoxFit.contain),
        ),
        const SizedBox(height: 24),
        _imagePicker('صورة الترخيص', _vehicleRegImage, () async { final f = await _pickImage(); if (f != null) setState(() => _vehicleRegImage = f); }, isDark, borderColor, height: 220),
      ]),
    )).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== STEP 5: Vehicle Info =====
  Widget _buildStep5(bool isDark, Color textColor, Color hintColor, Color inputBg, Color borderColor) {
    return Form(key: _formKeys[5], child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepTitle('معلومات المركبة', Icons.directions_car_outlined, textColor),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/images/registration/step6_vehicle_info.png', height: 150, width: double.infinity, fit: BoxFit.contain),
        ),
        const SizedBox(height: 20),
        _vehicleDropdown(isDark, inputBg, textColor, hintColor, borderColor),
        const SizedBox(height: 14),
        _input(_vehicleModelController, 'موديل المركبة', Icons.directions_car, isDark, inputBg, textColor, hintColor, borderColor),
        const SizedBox(height: 14),
        _input(_vehicleColorController, 'لون المركبة', Icons.palette_outlined, isDark, inputBg, textColor, hintColor, borderColor),
        const SizedBox(height: 14),
        _input(_vehiclePlateController, 'رقم اللوحة', Icons.pin_outlined, isDark, inputBg, textColor, hintColor, borderColor),
        const SizedBox(height: 20),
        Text('صور المركبة (4 صور إجبارية)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor), textAlign: TextAlign.right),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _imagePicker('صورة 1', _vehiclePhoto1, () async { final f = await _pickImage(); if (f != null) setState(() => _vehiclePhoto1 = f); }, isDark, borderColor, height: 130)),
          const SizedBox(width: 12),
          Expanded(child: _imagePicker('صورة 2', _vehiclePhoto2, () async { final f = await _pickImage(); if (f != null) setState(() => _vehiclePhoto2 = f); }, isDark, borderColor, height: 130)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _imagePicker('صورة 3', _vehiclePhoto3, () async { final f = await _pickImage(); if (f != null) setState(() => _vehiclePhoto3 = f); }, isDark, borderColor, height: 130)),
          const SizedBox(width: 12),
          Expanded(child: _imagePicker('صورة 4', _vehiclePhoto4, () async { final f = await _pickImage(); if (f != null) setState(() => _vehiclePhoto4 = f); }, isDark, borderColor, height: 130)),
        ]),
        const SizedBox(height: 20),
      ]),
    )).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  // ===== SHARED WIDGETS =====
  Widget _stepTitle(String title, IconData icon, Color textColor) {
    return Row(mainAxisAlignment: MainAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: AppColors.primary, size: 22),
      ),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
    ]);
  }

  Widget _input(TextEditingController controller, String hint, IconData icon, bool isDark, Color inputBg, Color textColor, Color hintColor, Color borderColor, {TextInputType? keyboard, int lines = 1}) {
    return TextFormField(
      controller: controller, keyboardType: keyboard, maxLines: lines,
      style: TextStyle(color: textColor, fontSize: 14), textAlign: TextAlign.right, textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: hintColor, fontSize: 14),
        prefixIcon: Icon(icon, color: hintColor, size: 20), filled: true, fillColor: inputBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
    );
  }

  Widget _dropdown(bool isDark, Color inputBg, Color textColor, Color hintColor, Color borderColor) {
    return Container(
      decoration: BoxDecoration(color: inputBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
      child: DropdownButtonFormField<String>(
        value: _selectedCity,
        decoration: InputDecoration(prefixIcon: Icon(Icons.location_city, color: hintColor, size: 20), hintText: 'المدينة', hintStyle: TextStyle(color: hintColor, fontSize: 14), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        dropdownColor: isDark ? AppColors.surfaceDark : Colors.white,
        style: TextStyle(color: textColor, fontSize: 14),
        items: _cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) => setState(() => _selectedCity = v),
        validator: (v) => v == null ? 'اختر المدينة' : null,
      ),
    );
  }

  Widget _vehicleDropdown(bool isDark, Color inputBg, Color textColor, Color hintColor, Color borderColor) {
    return Container(
      decoration: BoxDecoration(color: inputBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
      child: DropdownButtonFormField<String>(
        value: _vehicleType,
        decoration: InputDecoration(prefixIcon: Icon(Icons.two_wheeler, color: hintColor, size: 20), hintText: 'نوع المركبة', hintStyle: TextStyle(color: hintColor, fontSize: 14), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        dropdownColor: isDark ? AppColors.surfaceDark : Colors.white,
        style: TextStyle(color: textColor, fontSize: 14),
        items: const [
          DropdownMenuItem(value: 'motorcycle', child: Text('دراجة نارية')),
          DropdownMenuItem(value: 'car', child: Text('سيارة')),
          DropdownMenuItem(value: 'tuk_tuk', child: Text('ركشة / توك توك')),
        ],
        onChanged: (v) => setState(() => _vehicleType = v),
        validator: (v) => v == null ? 'اختر نوع المركبة' : null,
      ),
    );
  }

  Widget _imagePicker(String label, File? image, VoidCallback onPick, bool isDark, Color borderColor, {double height = 160}) {
    return GestureDetector(
      onTap: onPick,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height, width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F3460) : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: image != null ? AppColors.primary : borderColor, width: image != null ? 2 : 1),
        ),
        child: image != null
            ? Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(image, width: double.infinity, height: double.infinity, fit: BoxFit.cover)),
                Positioned(top: 8, left: 8, child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle), child: const Icon(Icons.check, color: Colors.white, size: 16))),
                Positioned(bottom: 8, right: 8, child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), shape: BoxShape.circle), child: const Icon(Icons.camera_alt, color: Colors.white, size: 16))),
              ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 28)),
                const SizedBox(height: 10),
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                const SizedBox(height: 4),
                Text('اضغط للإضافة', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[600] : Colors.grey[400])),
              ]),
      ),
    );
  }

  Widget _buildNavButtons(bool isDark) {
    final isLast = _currentStep == _totalSteps - 1;
    return Row(children: [
        if (_currentStep > 0) ...[
          Expanded(child: OutlinedButton(
            onPressed: _previousStep,
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), side: BorderSide(color: isDark ? Colors.grey[600]! : Colors.grey[300]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: Text('السابق', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.w600, fontSize: 15)),
          )),
          const SizedBox(width: 12),
        ],
        Expanded(flex: 2, child: Container(
          height: 50,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: isLast ? [const Color(0xFF4CAF50), const Color(0xFF2E7D32)] : [const Color(0xFFFF9A3C), const Color(0xFFFF7A00)]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: (isLast ? AppColors.success : AppColors.primary).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Material(color: Colors.transparent, child: InkWell(
            onTap: _isSubmitting ? null : _nextStep,
            borderRadius: BorderRadius.circular(14),
            child: Center(child: _isSubmitting
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(isLast ? 'إرسال الطلب' : 'التالي', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(width: 8),
                    Icon(isLast ? Icons.send : Icons.arrow_forward, color: Colors.white, size: 18),
                  ])),
          )),
        )),
      ]);
  }
}
