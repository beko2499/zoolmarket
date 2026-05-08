import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';

/// شاشة الملف الشخصي وإعدادات المندوب
class CourierProfileScreen extends StatefulWidget {
  const CourierProfileScreen({super.key});

  @override
  State<CourierProfileScreen> createState() => _CourierProfileScreenState();
}

class _CourierProfileScreenState extends State<CourierProfileScreen> {
  bool _isUploadingImage = false;
  int _totalTrips = 0;
  double _totalEarnings = 0;
  double _balance = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    // جلب الطلبات المكتملة
    int trips = 0;
    double earnings = 0;

    final ordersResult = await ApiService.get('/orders/courier');
    if (ordersResult['success'] == true) {
      final orders = ordersResult['orders'] as List? ?? [];
      final delivered = orders.where((o) => o['status'] == 'delivered').toList();
      trips += delivered.length;
      earnings += delivered.fold<double>(0, (sum, o) => sum + ((o['deliveryPrice'] ?? 0) as num).toDouble());
    }

    // جلب الإرساليات المكتملة
    final shipmentsResult = await ApiService.get('/shipments/courier');
    if (shipmentsResult['success'] == true) {
      final shipments = shipmentsResult['shipments'] as List? ?? [];
      final delivered = shipments.where((s) => s['status'] == 'delivered').toList();
      trips += delivered.length;
      earnings += delivered.fold<double>(0, (sum, s) => sum + ((s['agreedPrice'] ?? s['proposedPrice'] ?? 0) as num).toDouble());
    }

    setState(() {
      _totalTrips = trips;
      _totalEarnings = earnings;
    });

    // جلب الرصيد
    final userResult = await ApiService.get('/auth/me');
    if (userResult['success'] == true) {
      setState(() {
        _balance = ((userResult['user']?['walletBalance'] ?? 0) as num).toDouble();
      });
    }
  }

  Future<void> _changeProfileImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image == null) return;

    setState(() => _isUploadingImage = true);

    final url = await ApiService.uploadImage(File(image.path));
    if (url != null && mounted) {
      final auth = context.read<AuthProvider>();
      await auth.updateProfile({'profileImage': url});
    }

    if (mounted) setState(() => _isUploadingImage = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final subTextColor = isDark ? Colors.grey[400]! : AppColors.textSecondary;
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final auth = context.watch<AuthProvider>();
    final user = auth.user ?? {};
    final courierInfo = user['courierInfo'] as Map<String, dynamic>? ?? {};

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF9FAFB),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 0,
            pinned: true,
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            foregroundColor: textColor,
            elevation: 0,
            title: Text('الملف الشخصي', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
            centerTitle: true,
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ======================
                // 1. البطاقة التعريفية
                // ======================
                _buildProfileCard(user, courierInfo, isDark, textColor, subTextColor, cardColor)
                    .animate().fadeIn().slideY(begin: -0.1, end: 0),
                const SizedBox(height: 20),

                // ======================
                // 2. الأرباح والمقاييس
                // ======================
                _buildSectionTitle('💰', 'الأرباح والأداء', textColor),
                const SizedBox(height: 12),
                _buildEarningsCard(isDark, textColor, subTextColor, cardColor)
                    .animate().fadeIn(delay: 100.ms),
                const SizedBox(height: 12),
                _buildPerformanceGrid(isDark, textColor, subTextColor, cardColor)
                    .animate().fadeIn(delay: 150.ms),
                const SizedBox(height: 24),

                // ======================
                // 3. إعدادات التطبيق
                // ======================
                _buildSectionTitle('⚙️', 'إعدادات التطبيق', textColor),
                const SizedBox(height: 12),
                _buildSettingsCard(isDark, textColor, subTextColor, cardColor)
                    .animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 24),

                // ======================
                // 4. الأمان وإدارة الحساب
                // ======================
                _buildSectionTitle('🔒', 'الأمان والحساب', textColor),
                const SizedBox(height: 12),
                _buildSecurityCard(isDark, textColor, subTextColor, cardColor, courierInfo)
                    .animate().fadeIn(delay: 250.ms),
                const SizedBox(height: 24),

                // ======================
                // 5. الدعم والقانونية
                // ======================
                _buildSectionTitle('💬', 'الدعم والمساعدة', textColor),
                const SizedBox(height: 12),
                _buildSupportCard(isDark, textColor, subTextColor, cardColor)
                    .animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 24),

                // ======================
                // 6. إجراءات الحساب
                // ======================
                _buildAccountActions(isDark, textColor, subTextColor)
                    .animate().fadeIn(delay: 350.ms),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ========== 1. Profile Card ==========
  Widget _buildProfileCard(Map<String, dynamic> user, Map<String, dynamic> courierInfo, bool isDark, Color textColor, Color subTextColor, Color cardColor) {
    final name = user['name'] ?? 'مندوب';
    final phone = user['phone'] ?? '';
    final email = user['email'] ?? '';
    final profileImage = user['profileImage'] ?? '';
    final vehicleType = courierInfo['vehicleType'] ?? '';
    final vehiclePlate = courierInfo['vehiclePlate'] ?? '';
    final vehicleColor = courierInfo['vehicleColor'] ?? '';

    final vehicleLabel = {
      'car': '🚗 سيارة',
      'motorcycle': '🏍️ دراجة نارية',
      'tuk_tuk': '🛺 توك توك',
    }[vehicleType] ?? vehicleType;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.africanGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          // صورة + معلومات
          Row(
            children: [
              // صورة بروفايل
              GestureDetector(
                onTap: _isUploadingImage ? null : _changeProfileImage,
                child: Stack(
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.5), width: 3),
                      ),
                      child: ClipOval(
                        child: profileImage.isNotEmpty
                            ? CachedNetworkImage(imageUrl: profileImage, fit: BoxFit.cover, width: 72, height: 72,
                                placeholder: (_, __) => Container(color: Colors.white24, child: const Icon(Icons.person, color: Colors.white, size: 36)),
                                errorWidget: (_, __, ___) => Container(color: Colors.white24, child: const Icon(Icons.person, color: Colors.white, size: 36)),
                              )
                            : Container(color: Colors.white24, child: const Icon(Icons.person, color: Colors.white, size: 36)),
                      ),
                    ),
                    Positioned(
                      bottom: 0, right: 0,
                      child: Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)],
                        ),
                        child: _isUploadingImage
                            ? const Padding(padding: EdgeInsets.all(4), child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                            : const Icon(Icons.camera_alt, size: 14, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // الاسم والمعلومات
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                    if (context.read<AuthProvider>().isBanned)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.red[700],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('🚫 محظور', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    const SizedBox(height: 4),
                    if (phone.isNotEmpty)
                      Text(phone, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                    if (email.isNotEmpty)
                      Text(email, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 12),

          // التقييم
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                      SizedBox(width: 6),
                      Text('التقييم: ', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text('5.0', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // معلومات المركبة
          if (vehicleType.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text(vehicleLabel, style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (vehicleColor.isNotEmpty) ...[
                    Text(vehicleColor, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8))),
                    const SizedBox(width: 12),
                  ],
                  if (vehiclePlate.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(vehiclePlate, style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ========== Section Title ==========
  Widget _buildSectionTitle(String emoji, String title, Color textColor) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
      ],
    );
  }

  // ========== 2. Earnings Card ==========
  Widget _buildEarningsCard(bool isDark, Color textColor, Color subTextColor, Color cardColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatItem(Icons.account_balance_wallet_rounded, '${_balance.toStringAsFixed(0)} ج.س', 'الرصيد', AppColors.primary, isDark),
              Container(width: 1, height: 40, color: isDark ? Colors.grey[700] : Colors.grey[200]),
              _buildStatItem(Icons.trending_up_rounded, '${_totalEarnings.toStringAsFixed(0)} ج.س', 'إجمالي الأرباح', AppColors.success, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color, bool isDark) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[500])),
        ],
      ),
    );
  }

  // ========== Performance Grid ==========
  Widget _buildPerformanceGrid(bool isDark, Color textColor, Color subTextColor, Color cardColor) {
    return Row(
      children: [
        _buildMetricCard(Icons.delivery_dining, '$_totalTrips', 'رحلات مكتملة', AppColors.info, isDark, cardColor),
        const SizedBox(width: 12),
        _buildMetricCard(Icons.speed, '100%', 'معدل القبول', AppColors.success, isDark, cardColor),
        const SizedBox(width: 12),
        _buildMetricCard(Icons.cancel_outlined, '0%', 'معدل الإلغاء', AppColors.error, isDark, cardColor),
      ],
    );
  }

  Widget _buildMetricCard(IconData icon, String value, String label, Color color, bool isDark, Color cardColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.15 : 0.04), blurRadius: 8)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: isDark ? Colors.grey[500] : Colors.grey[500]), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ========== 3. Settings Card ==========
  Widget _buildSettingsCard(bool isDark, Color textColor, Color subTextColor, Color cardColor) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          _buildTile(Icons.map_outlined, 'تفضيلات الملاحة', 'Google Maps', AppColors.info, isDark, textColor, subTextColor, onTap: () {}),
          _divider(isDark),
          _buildTile(Icons.notifications_outlined, 'الإشعارات', 'مفعّلة', AppColors.warning, isDark, textColor, subTextColor, onTap: () {}),
          _divider(isDark),
          _buildThemeTile(isDark, textColor, subTextColor),
        ],
      ),
    );
  }

  // ========== 4. Security Card ==========
  Widget _buildSecurityCard(bool isDark, Color textColor, Color subTextColor, Color cardColor, Map<String, dynamic> courierInfo) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          _buildTile(Icons.phone_outlined, 'تغيير رقم الهاتف', '', AppColors.info, isDark, textColor, subTextColor, onTap: () {
            _showSecurityChangeDialog(field: 'phone', title: 'تغيير رقم الهاتف', hint: 'رقم الهاتف الجديد', icon: Icons.phone, inputType: TextInputType.phone);
          }),
          _divider(isDark),
          _buildTile(Icons.email_outlined, 'تغيير البريد الإلكتروني', '', AppColors.primary, isDark, textColor, subTextColor, onTap: () {
            _showSecurityChangeDialog(field: 'email', title: 'تغيير البريد الإلكتروني', hint: 'البريد الإلكتروني الجديد', icon: Icons.email, inputType: TextInputType.emailAddress);
          }),
          _divider(isDark),
          _buildTile(Icons.lock_outlined, 'تغيير كلمة المرور', '', AppColors.warning, isDark, textColor, subTextColor, onTap: () {
            _showSecurityChangeDialog(field: 'password', title: 'تغيير كلمة المرور', hint: 'كلمة المرور الجديدة', icon: Icons.lock, isPassword: true);
          }),
        ],
      ),
    );
  }

  // ========== 5. Support Card ==========
  Widget _buildSupportCard(bool isDark, Color textColor, Color subTextColor, Color cardColor) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          _buildTile(Icons.help_outline, 'مركز المساعدة', 'الأسئلة الشائعة', AppColors.info, isDark, textColor, subTextColor, onTap: () {}),
          _divider(isDark),
          _buildTile(Icons.headset_mic_outlined, 'تواصل مع الدعم', 'محادثة مباشرة', AppColors.success, isDark, textColor, subTextColor, onTap: () {}),
          _divider(isDark),
          _buildTile(Icons.description_outlined, 'الشروط والأحكام', '', Colors.grey, isDark, textColor, subTextColor, onTap: () {}),
          _divider(isDark),
          _buildTile(Icons.privacy_tip_outlined, 'سياسة الخصوصية', '', Colors.grey, isDark, textColor, subTextColor, onTap: () {}),
        ],
      ),
    );
  }

  // ========== 6. Account Actions ==========
  Widget _buildAccountActions(bool isDark, Color textColor, Color subTextColor) {
    return Column(
      children: [
        // تسجيل الخروج
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showLogoutDialog(),
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text('تسجيل الخروج', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: isDark ? 0 : 2,
              shadowColor: Colors.black.withOpacity(0.05),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // حذف الحساب
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => _showDeleteAccountDialog(),
            icon: const Icon(Icons.delete_forever_outlined, size: 20),
            label: const Text('حذف الحساب', style: TextStyle(fontSize: 14)),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error.withOpacity(0.7),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ========== Helpers ==========
  Widget _buildTile(IconData icon, String title, String subtitle, Color color, bool isDark, Color textColor, Color subTextColor, {VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
      subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 11, color: subTextColor)) : null,
      trailing: Icon(Icons.chevron_left, color: isDark ? Colors.grey[600] : Colors.grey[400], size: 20),
    );
  }

  Widget _buildThemeTile(bool isDark, Color textColor, Color subTextColor) {
    final themeProvider = context.watch<ThemeProvider>();
    return ListTile(
      onTap: () => _showThemePicker(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.deepPurple.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.deepPurple, size: 20),
      ),
      title: Text('المظهر', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
      subtitle: Text('الوضع الحالي: ${themeProvider.currentLabel}', style: TextStyle(fontSize: 11, color: subTextColor)),
      trailing: Icon(Icons.chevron_left, color: isDark ? Colors.grey[600] : Colors.grey[400], size: 20),
    );
  }

  void _showThemePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Text('اختر المظهر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
              const SizedBox(height: 20),
              _buildThemeOption(Icons.brightness_auto, 'تلقائي', 'يتبع إعدادات الجهاز', ThemeMode.system, isDark),
              const SizedBox(height: 8),
              _buildThemeOption(Icons.light_mode, 'فاتح', 'الوضع الفاتح دائماً', ThemeMode.light, isDark),
              const SizedBox(height: 8),
              _buildThemeOption(Icons.dark_mode, 'داكن', 'الوضع الداكن دائماً', ThemeMode.dark, isDark),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeOption(IconData icon, String title, String subtitle, ThemeMode mode, bool isDark) {
    final themeProvider = context.read<ThemeProvider>();
    final isSelected = themeProvider.themeMode == mode;
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        themeProvider.setThemeMode(mode);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.1)
              : (isDark ? AppColors.surfaceVariantDark : Colors.grey[50]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? AppColors.primary : (isDark ? Colors.grey[700]! : Colors.grey[200]!), width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.textPrimary)),
                  Text(subtitle, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[500])),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.primary, size: 22)
            else
              Icon(Icons.chevron_left, color: isDark ? Colors.grey[600] : Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }

  Widget _divider(bool isDark) {
    return Divider(height: 1, indent: 60, color: isDark ? Colors.grey[700] : Colors.grey[200]);
  }

  /// حوار تغيير بيانات الأمان (هاتف/بريد/كلمة مرور) بخطوتين
  void _showSecurityChangeDialog({
    required String field,
    required String title,
    required String hint,
    IconData icon = Icons.edit,
    TextInputType inputType = TextInputType.text,
    bool isPassword = false,
  }) {
    final auth = context.read<AuthProvider>();
    final userEmail = auth.user?['email'] ?? '';

    if (userEmail.isEmpty) {
      TopSnackBar.error(context, 'لا يوجد بريد إلكتروني مسجل');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SecurityChangeSheet(
        field: field,
        title: title,
        hint: hint,
        icon: icon,
        inputType: inputType,
        isPassword: isPassword,
        userEmail: userEmail,
        onSuccess: () {
          // تحديث البيانات
          _loadStats();
          auth.refreshUser();
        },
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تسجيل الخروج', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AuthProvider>().logout();
              if (mounted) context.go(AppRoutes.auth);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 28),
            SizedBox(width: 8),
            Text('حذف الحساب', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.error)),
          ],
        ),
        content: const Text(
          'هذا الإجراء نهائي ولا يمكن التراجع عنه. سيتم حذف جميع بياناتك بما في ذلك الأرباح والمعاملات.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              TopSnackBar.info(context, 'تم إرسال طلب حذف الحساب. سيتم التواصل معك.');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
  }

  void _showDocumentsSheet(Map<String, dynamic> courierInfo) {
    final docs = [
      {'title': 'صورة الهوية (أمام)', 'url': courierInfo['idCardImage'] ?? ''},
      {'title': 'صورة الهوية (خلف)', 'url': courierInfo['idCardBackImage'] ?? ''},
      {'title': 'رخصة القيادة (أمام)', 'url': courierInfo['licenseImage'] ?? ''},
      {'title': 'رخصة القيادة (خلف)', 'url': courierInfo['licenseBackImage'] ?? ''},
      {'title': 'رخصة المركبة', 'url': courierInfo['vehicleRegImage'] ?? ''},
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text('الوثائق المرفوعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  final hasImage = (doc['url'] as String).isNotEmpty;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVariantDark : Colors.grey[50],
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey[200]!),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56, height: 56,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: Colors.grey[200]),
                          child: hasImage
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedNetworkImage(imageUrl: doc['url']!, fit: BoxFit.cover,
                                    placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                    errorWidget: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.grey),
                                  ),
                                )
                              : const Icon(Icons.image_not_supported, color: Colors.grey),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(doc['title']!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.textPrimary)),
                              const SizedBox(height: 4),
                              Text(hasImage ? 'تم الرفع ✅' : 'غير مرفوعة', style: TextStyle(fontSize: 11, color: hasImage ? AppColors.success : Colors.grey)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ورقة تغيير بيانات الأمان - خطوتين (OTP ثم تعديل)
class _SecurityChangeSheet extends StatefulWidget {
  final String field;
  final String title;
  final String hint;
  final IconData icon;
  final TextInputType inputType;
  final bool isPassword;
  final String userEmail;
  final VoidCallback onSuccess;

  const _SecurityChangeSheet({
    required this.field,
    required this.title,
    required this.hint,
    required this.icon,
    required this.inputType,
    required this.isPassword,
    required this.userEmail,
    required this.onSuccess,
  });

  @override
  State<_SecurityChangeSheet> createState() => _SecurityChangeSheetState();
}

class _SecurityChangeSheetState extends State<_SecurityChangeSheet> {
  int _step = 0; // 0 = تأكيد إرسال OTP, 1 = إدخال OTP + القيمة الجديدة
  bool _isLoading = false;
  bool _obscure = true;
  final _otpController = TextEditingController();
  final _valueController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _isLoading = true);
    final result = await ApiService.post('/auth/forgot-password', body: {
      'email': widget.userEmail,
    });
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      setState(() => _step = 1);
      _showMsg('تم إرسال كود التحقق إلى ${widget.userEmail}', isError: false);
    } else {
      _showMsg(result['error'] ?? 'فشل إرسال الكود');
    }
  }

  Future<void> _verifyAndUpdate() async {
    debugPrint('=== _verifyAndUpdate called ===');
    debugPrint('OTP: "${_otpController.text.trim()}"');
    debugPrint('Value: "${_valueController.text.trim()}"');
    debugPrint('Field: "${widget.field}"');
    debugPrint('Email: "${widget.userEmail}"');

    if (_otpController.text.trim().isEmpty) {
      _showMsg('أدخل كود التحقق');
      return;
    }
    if (_valueController.text.trim().isEmpty) {
      _showMsg('أدخل ${widget.hint}');
      return;
    }
    if (widget.isPassword && _valueController.text.length < 6) {
      _showMsg('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }

    try {
      setState(() => _isLoading = true);
      String finalValue = _valueController.text.trim();
      if (widget.field == 'phone') {
        finalValue = '+249${finalValue.replaceAll('+249', '')}';
      }
      debugPrint('Sending to /auth/verify-and-update: field=${widget.field}, value=$finalValue');

      final result = await ApiService.post('/auth/verify-and-update', body: {
        'email': widget.userEmail,
        'code': _otpController.text.trim(),
        'field': widget.field,
        'value': finalValue,
      });

      debugPrint('Result: $result');

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        widget.onSuccess();
        Navigator.pop(context);
        TopSnackBar.success(context, result['message'] ?? 'تم التحديث بنجاح');
      } else {
        _showMsg(result['error'] ?? 'فشل التحديث');
      }
    } catch (e) {
      debugPrint('ERROR in _verifyAndUpdate: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showMsg('خطأ: $e');
      }
    }
  }

  void _showMsg(String msg, {bool isError = true}) {
    if (isError) {
      TopSnackBar.error(context, msg);
    } else {
      TopSnackBar.success(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(widget.title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 20),

            if (_step == 0) ...[
              // خطوة 1: تأكيد الهوية
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.info, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'سنرسل كود تحقق إلى بريدك:\n${widget.userEmail}',
                        style: TextStyle(fontSize: 13, color: textColor, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('إرسال كود التحقق', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],

            if (_step == 1) ...[
              // خطوة 2: إدخال الكود والقيمة الجديدة
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, letterSpacing: 8, color: textColor),
                decoration: InputDecoration(
                  hintText: '- - - - - -',
                  hintStyle: TextStyle(color: Colors.grey[400], letterSpacing: 8),
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceVariantDark : Colors.grey[100],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _valueController,
                keyboardType: widget.inputType,
                obscureText: widget.isPassword && _obscure,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: Icon(widget.icon, color: AppColors.primary, size: 20),
                  prefixText: widget.field == 'phone' ? '+249 ' : null,
                  prefixStyle: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15),
                  suffixIcon: widget.isPassword
                      ? IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey[400]),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceVariantDark : Colors.grey[100],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyAndUpdate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('تأكيد التغيير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isLoading ? null : _sendOtp,
                child: Text('إعادة إرسال الكود', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              ),
            ],

            const SizedBox(height: 8),
          ],
        ),
        ),
      ),
    );
  }
}
