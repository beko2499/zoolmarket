import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/top_snackbar.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../shared/widgets/country_picker.dart';

/// شاشة المصادقة (تسجيل الدخول / إنشاء حساب) - متصلة بالسيرفر
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLogin = true;
  bool _isForgotPassword = false;
  int _forgotStep = 0;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _otpSent = false;
  bool _isLoading = false;
  Country _selectedCountry = allCountries.first; // السودان افتراضياً

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _emailController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    if (isError) {
      TopSnackBar.error(context, message);
    } else {
      TopSnackBar.success(context, message);
    }
  }

  /// توجيه المستخدم بناءً على حالته
  void _navigateByStatus(AuthProvider auth) {
    if (auth.isCourier && auth.isApproved) {
      context.go(AppRoutes.home);
    } else if (auth.isCourier && auth.isPending) {
      context.go(AppRoutes.pendingApproval);
    } else if (auth.hasCompletedRegistration) {
      context.go(AppRoutes.pendingApproval);
    } else {
      context.go(AppRoutes.registration);
    }
  }

  /// تسجيل الدخول
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final result = await auth.login(
      '${_selectedCountry.dialCode}${_phoneController.text.trim()}',
      _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      _navigateByStatus(auth);
    } else {
      _showSnackBar(result['error'] ?? 'فشل تسجيل الدخول');
    }
  }

  /// إرسال كود التحقق
  Future<void> _handleSendOtp() async {
    if (_phoneController.text.trim().isEmpty || _emailController.text.trim().isEmpty) {
      _showSnackBar('أدخل رقم الهاتف والبريد الإلكتروني');
      return;
    }
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final result = await auth.sendOtp(
      '${_selectedCountry.dialCode}${_phoneController.text.trim()}',
      email: _emailController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      setState(() => _otpSent = true);
      _showSnackBar('تم إرسال كود التحقق على بريدك الإلكتروني', isError: false);
    } else {
      _showSnackBar(result['error'] ?? 'فشل إرسال كود التحقق');
    }
  }

  /// التحقق من الكود وإنشاء الحساب
  Future<void> _handleVerifyAndRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final result = await auth.verifyOtpAndRegister(
      '${_selectedCountry.dialCode}${_phoneController.text.trim()}',
      _otpController.text.trim(),
      _passwordController.text,
      '',
      email: _emailController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      context.go(AppRoutes.registration);
    } else {
      _showSnackBar(result['error'] ?? 'فشل التحقق');
    }
  }

  /// إرسال كود نسيت كلمة المرور
  Future<void> _handleForgotPassword() async {
    if (_emailController.text.trim().isEmpty) {
      _showSnackBar('أدخل البريد الإلكتروني');
      return;
    }
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final result = await auth.forgotPassword(_emailController.text.trim());

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      setState(() => _forgotStep = 1);
      _showSnackBar('تم إرسال كود التحقق على بريدك', isError: false);
    } else {
      _showSnackBar(result['error'] ?? 'فشل إرسال كود التحقق');
    }
  }

  /// إعادة تعيين كلمة المرور
  Future<void> _handleResetPassword() async {
    if (_otpController.text.trim().isEmpty || _newPasswordController.text.isEmpty) {
      _showSnackBar('أدخل كود التحقق وكلمة المرور الجديدة');
      return;
    }
    if (_newPasswordController.text.length < 6) {
      _showSnackBar('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final result = await auth.resetPassword(
      _emailController.text.trim(),
      _otpController.text.trim(),
      _newPasswordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      _showSnackBar('تم تغيير كلمة المرور بنجاح! سجل دخولك الآن', isError: false);
      setState(() {
        _isForgotPassword = false;
        _forgotStep = 0;
        _otpController.clear();
        _newPasswordController.clear();
        _emailController.clear();
      });
      auth.clearError();
    } else {
      _showSnackBar(result['error'] ?? 'فشل تغيير كلمة المرور');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E2E) : Colors.white;
    final fieldFill = isDark ? const Color(0xFF2A2A3E) : Colors.grey[100]!;
    final fieldFillDisabled = isDark ? const Color(0xFF222236) : Colors.grey[200]!;
    final hintColor = isDark ? Colors.grey[500]! : Colors.grey[400]!;
    final textSecondary = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    final prefixColor = isDark ? Colors.grey[300]! : Colors.grey[700]!;
    final dividerColor = isDark ? Colors.grey[600]! : Colors.grey[300]!;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF121220) : null,
          image: isDark ? null : const DecorationImage(
            image: AssetImage('assets/images/splash_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Header Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8734A), Color(0xFFF5A623)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE8734A).withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -20, right: -20,
                        child: Container(width: 80, height: 80,
                          decoration: BoxDecoration(color: const Color(0xFF4CAF9A).withOpacity(0.6), shape: BoxShape.circle)),
                      ),
                      Positioned(
                        bottom: -10, left: -10,
                        child: Container(width: 50, height: 50,
                          decoration: BoxDecoration(color: const Color(0xFFD4A84B).withOpacity(0.7), shape: BoxShape.circle)),
                      ),
                      Column(
                        children: [
                          Text(
                            'حبابك عشرة في زول كابتن',
                            style: TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white,
                              shadows: [Shadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, 2))],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'حوّل وقتك لدخل إضافي',
                            style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w500),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn().slideY(begin: -0.2, end: 0),

              const SizedBox(height: 24),

              // Form Card
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.1), blurRadius: 20, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // Email field (registration only)
                            if (!_isLogin && !_otpSent) ...[
                              _buildTextField(
                                controller: _emailController,
                                hint: 'البريد الإلكتروني',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'البريد الإلكتروني مطلوب';
                                  if (!value.contains('@')) return 'بريد إلكتروني غير صالح';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Phone field with +249 prefix
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              enabled: !_otpSent,
                              textDirection: TextDirection.ltr,
                              validator: (value) => value == null || value.isEmpty ? 'مطلوب' : null,
                              decoration: InputDecoration(
                                hintText: '9XXXXXXXX',
                                hintStyle: TextStyle(color: hintColor),
                                prefixIcon: GestureDetector(
                                  onTap: _otpSent ? null : () async {
                                    final country = await showCountryPicker(context);
                                    if (country != null) {
                                      setState(() => _selectedCountry = country);
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.only(left: 16, right: 8),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(_selectedCountry.flag, style: const TextStyle(fontSize: 20)),
                                        const SizedBox(width: 4),
                                        Icon(Icons.arrow_drop_down, size: 18, color: hintColor),
                                        const SizedBox(width: 2),
                                        Text(_selectedCountry.dialCode, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: prefixColor)),
                                        const SizedBox(width: 8),
                                        Container(width: 1, height: 24, color: dividerColor),
                                      ],
                                    ),
                                  ),
                                ),
                                filled: true,
                                fillColor: !_otpSent ? fieldFill : fieldFillDisabled,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                                errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.error)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              ),
                            ),

                            // OTP field
                            if (!_isLogin && _otpSent) ...[
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _otpController, hint: 'كود التحقق (6 أرقام)', icon: Icons.lock_clock,
                                keyboardType: TextInputType.number,
                                validator: (v) { if (v == null || v.isEmpty) return 'أدخل كود التحقق'; if (v.length != 6) return 'الكود 6 أرقام'; return null; },
                              ),
                            ],

                            // Password field
                            if ((_isLogin || _otpSent) && !_isForgotPassword) ...[
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _passwordController, hint: 'كلمة المرور', icon: Icons.lock,
                                obscureText: _obscurePassword,
                                suffixIcon: IconButton(
                                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey[400]),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                                validator: (v) { if (v == null || v.isEmpty) return 'مطلوب'; if (!_isLogin && v.length < 6) return 'كلمة المرور ضعيفة'; return null; },
                              ),
                            ],

                            // Forgot Password UI
                            if (_isForgotPassword) ...[
                              if (_forgotStep == 0) ...[
                                _buildTextField(
                                  controller: _emailController,
                                  hint: 'البريد الإلكتروني المسجل به',
                                  icon: Icons.email_outlined,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                              ],
                              if (_forgotStep == 1) ...[
                                _buildTextField(
                                  controller: _otpController,
                                  hint: 'كود التحقق (6 أرقام)',
                                  icon: Icons.lock_clock,
                                  keyboardType: TextInputType.number,
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _newPasswordController,
                                  hint: 'كلمة المرور الجديدة',
                                  icon: Icons.lock,
                                  obscureText: _obscurePassword,
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey[400]),
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                              ],
                            ],

                            const SizedBox(height: 24),

                            // Submit Button
                            _buildSubmitButton(),

                            // Forgot Password Link (login mode only)
                            if (_isLogin && !_isForgotPassword)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isForgotPassword = true;
                                      _forgotStep = 0;
                                      _emailController.clear();
                                      _otpController.clear();
                                      _newPasswordController.clear();
                                    });
                                  },
                                  child: const Text(
                                    'هل نسيت كلمة المرور؟',
                                    style: TextStyle(color: AppColors.primary, fontSize: 13),
                                  ),
                                ),
                              ),

                            const SizedBox(height: 16),

                            // Toggle Login/Register
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_isForgotPassword ? '' : (_isLogin ? 'ليس لديك حساب؟' : 'لديك حساب بالفعل؟'), style: TextStyle(color: textSecondary)),
                                TextButton(
                                  onPressed: () => setState(() {
                                    if (_isForgotPassword) {
                                      _isForgotPassword = false;
                                      _forgotStep = 0;
                                    } else {
                                      _isLogin = !_isLogin;
                                    }
                                    _otpSent = false; _otpController.clear(); _passwordController.clear(); _newPasswordController.clear(); _isLoading = false;
                                  }),
                                  child: Text(_isForgotPassword ? 'العودة لتسجيل الدخول' : (_isLogin ? 'أنشئ حساب' : 'سجل دخول'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),

                            // Resend OTP
                            if (!_isLogin && _otpSent)
                              TextButton(
                                onPressed: _isLoading ? null : _handleSendOtp,
                                child: Text('إعادة إرسال الكود', style: TextStyle(color: textSecondary, fontSize: 13)),
                              ),

                            // Lottie Animation
                            const SizedBox(height: 16),
                            Align(
                              alignment: const Alignment(-2.0, 0),
                              child: Lottie.asset(
                                'assets/animations/ZOOL.json',
                                height: 100,
                                fit: BoxFit.contain,
                                repeat: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }



  Widget _buildTextField({
    required TextEditingController controller, required String hint, IconData? icon,
    TextInputType? keyboardType, bool obscureText = false, bool enabled = true,
    Widget? suffixIcon, String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller, keyboardType: keyboardType, obscureText: obscureText,
      enabled: enabled, validator: validator, textDirection: TextDirection.ltr, textAlign: TextAlign.right,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
        prefixIcon: icon != null ? Icon(icon, color: isDark ? Colors.grey[500] : Colors.grey[400]) : null,
        filled: true, fillColor: enabled ? (isDark ? const Color(0xFF2A2A3E) : Colors.grey[100]) : (isDark ? const Color(0xFF222236) : Colors.grey[200]),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.error)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _buildSubmitButton() {
    String label;
    VoidCallback? onPressed;
    if (_isForgotPassword) {
      if (_forgotStep == 0) { label = 'إرسال كود التحقق'; onPressed = _handleForgotPassword; }
      else { label = 'تغيير كلمة المرور'; onPressed = _handleResetPassword; }
    } else if (_isLogin) { label = 'تسجيل الدخول'; onPressed = _handleLogin; }
    else if (!_otpSent) { label = 'إرسال كود التحقق'; onPressed = _handleSendOtp; }
    else { label = 'إنشاء حساب'; onPressed = _handleVerifyAndRegister; }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black87, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
