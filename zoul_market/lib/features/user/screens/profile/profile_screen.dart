import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/models/models.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة الحساب الشخصي - تصميم تيليجرام
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isUploadingImage = false;
  final ImagePicker _picker = ImagePicker();
  String _selectedLanguage = 'ar';
  late ScrollController _scrollController;
  double _scrollOffset = 0;

  static const double _expandedHeight = 300;
  static const double _collapsedHeight = 100;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()
      ..addListener(() {
        setState(() {
          _scrollOffset = _scrollController.offset;
        });
      });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  double get _shrinkRatio {
    final scrollRange = _expandedHeight - _collapsedHeight;
    return (_scrollOffset / scrollRange).clamp(0.0, 1.0);
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 90,
      );

      if (image == null) return;

      setState(() => _isUploadingImage = true);

      final imageUrl = await CloudinaryService.uploadImage(image.path);

      if (imageUrl != null && mounted) {
        await context.read<AuthProvider>().updateProfileImage(imageUrl);
        TopSnackBar.success(context, 'تم تحديث الصورة بنجاح');
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'خطأ في رفع الصورة: $e');
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  void _showEditProfileDialog(BuildContext context, UserModel user, AuthProvider authProvider) {
    final nameController = TextEditingController(text: user.name ?? '');
    final phoneController = TextEditingController(text: user.phone ?? '');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20, right: 20, top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('تعديل الملف الشخصي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 20),
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'الاسم', prefixIcon: Icon(Icons.person_outline))),
            const SizedBox(height: 16),
            TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone_outlined))),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameController.text.isNotEmpty) await authProvider.updateName(nameController.text);
                  if (phoneController.text.isNotEmpty) await authProvider.updatePhone(phoneController.text);
                  if (context.mounted) {
                    Navigator.pop(context);
                    TopSnackBar.success(context, 'تم تحديث البيانات');
                  }
                },
                child: const Text('حفظ التغييرات'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اختر اللغة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Text('🇸🇦', style: TextStyle(fontSize: 28)),
              title: const Text('العربية'),
              trailing: _selectedLanguage == 'ar' ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
              onTap: () { setState(() => _selectedLanguage = 'ar'); Navigator.pop(context); },
            ),
            ListTile(
              leading: const Text('🇺🇸', style: TextStyle(fontSize: 28)),
              title: const Text('English'),
              trailing: _selectedLanguage == 'en' ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
              onTap: () { setState(() => _selectedLanguage = 'en'); Navigator.pop(context); },
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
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
              : (isDark ? AppColors.surfaceDark : Colors.grey[50]),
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
                  Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : Colors.grey[100],
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          if (authProvider.isGuest) return _buildGuestView(context);
          final user = authProvider.user;
          if (user == null) return const Center(child: LoadingIndicator());

          return Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: _expandedHeight + 30)),
                  SliverToBoxAdapter(child: _buildContent(context, user, authProvider, isDark)),
                ],
              ),
              _buildAnimatedHeader(context, user, isDark, authProvider),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAnimatedHeader(BuildContext context, UserModel user, bool isDark, AuthProvider authProvider) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final screenWidth = MediaQuery.of(context).size.width;
    
    final currentHeight = (_expandedHeight - _scrollOffset).clamp(_collapsedHeight, _expandedHeight);
    final textOpacity = (1 - _shrinkRatio * 1.5).clamp(0.0, 1.0);
    final clipRadius = screenWidth * (1 - _shrinkRatio);
    
    final collapsedCenterX = 70.0;
    final collapsedCenterY = statusBarHeight + 28;
    final expandedCenterX = screenWidth / 2;
    final expandedCenterY = currentHeight / 2;
    
    final currentCenterX = expandedCenterX + (collapsedCenterX - expandedCenterX) * _shrinkRatio;
    final currentCenterY = expandedCenterY + (collapsedCenterY - expandedCenterY) * _shrinkRatio;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SizedBox(
        height: currentHeight + 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (_shrinkRatio < 0.95)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Opacity(
                  opacity: (1 - _shrinkRatio).clamp(0.0, 1.0),
                  child: ClipPath(
                    clipper: _CircleRevealClipper(
                      center: Offset(currentCenterX, currentCenterY),
                      radius: clipRadius,
                      shrinkRatio: _shrinkRatio,
                    ),
                    child: GestureDetector(
                  onTap: _shrinkRatio < 0.5 && !_isUploadingImage ? _pickAndUploadImage : null,
                  child: Container(
                    height: currentHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Transform.translate(
                          offset: Offset(
                            (collapsedCenterX - expandedCenterX) * _shrinkRatio,
                            (collapsedCenterY - expandedCenterY) * _shrinkRatio,
                          ),
                          child: Transform.scale(
                            scale: 1 + (_shrinkRatio * 0.5),
                            child: user.profileImage != null && user.profileImage!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: CloudinaryService.getOptimizedUrl(user.profileImage!, width: 800, height: 800),
                                    fit: BoxFit.cover,
                                    alignment: Alignment.center,
                                    placeholder: (_, __) => Container(
                                      color: isDark ? AppColors.surfaceDark : AppColors.primary,
                                      child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                                    ),
                                    errorWidget: (_, __, ___) => _buildDefaultBackground(user, isDark),
                                  )
                                : _buildDefaultBackground(user, isDark),
                          ),
                        ),
                        
                        if (_isUploadingImage)
                          Container(
                            color: Colors.black54,
                            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                          ),
                      ],
                    ),
                  ),
                ),
                ),
              ),
            ),
            
            if (textOpacity > 0)
              Positioned(
                bottom: 45,
                right: 16,
                left: 16,
                child: Opacity(
                  opacity: textOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user.name ?? (user.email.isNotEmpty ? user.email.split('@').first : 'مستخدم'),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 8, color: Colors.black54)],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.phone ?? user.email,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            
            if (_shrinkRatio < 0.5)
              Positioned(
                bottom: 5,
                right: 16,
                child: Opacity(
                  opacity: (1 - _shrinkRatio * 2).clamp(0.0, 1.0),
                  child: GestureDetector(
                    onTap: _isUploadingImage ? null : _pickAndUploadImage,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ),
            
            // شريط الأزرار في الأعلى - بدون زر النقاط الثلاث
            Positioned(
              top: statusBarHeight + 8,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBlurButton(
                    icon: Icons.arrow_back,
                    onPressed: () => context.pop(),
                    showBlur: _shrinkRatio > 0.3,
                    isDark: isDark,
                  ),
                  _buildBlurButton(
                    icon: Icons.edit,
                    onPressed: () => _showEditProfileDialog(context, user, authProvider),
                    showBlur: _shrinkRatio > 0.3,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            
            if (_shrinkRatio > 0.5)
              Positioned(
                top: statusBarHeight + 12,
                left: 0,
                right: 0,
                child: Center(
                  child: Opacity(
                    opacity: ((_shrinkRatio - 0.5) * 2).clamp(0.0, 1.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: (isDark ? Colors.black : Colors.white).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                             user.name ?? (user.email.isNotEmpty ? user.email.split('@').first : 'مستخدم'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlurButton({
    required IconData icon,
    required VoidCallback onPressed,
    required bool showBlur,
    required bool isDark,
  }) {
    if (showBlur) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isDark ? Colors.black : Colors.white).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: onPressed,
              icon: Icon(icon, color: Colors.white, size: 22),
            ),
          ),
        ),
      );
    }
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white, shadows: const [Shadow(blurRadius: 8, color: Colors.black54)]),
    );
  }

  Widget _buildDefaultBackground(UserModel user, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark 
              ? [const Color(0xFF1a1a2e), const Color(0xFF16213e)]
              : [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: Center(
        child: Text(
           ((user.name ?? user.email).isNotEmpty ? (user.name ?? user.email).substring(0, 1).toUpperCase() : '?'),
          style: TextStyle(
            fontSize: 100,
            fontWeight: FontWeight.bold,
            color: Colors.white.withOpacity(0.3),
          ),
        ),
      ),
    );
  }

  Widget _buildGuestView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.person_outline, size: 80, color: AppColors.textHint),
          const SizedBox(height: 24),
          Text('سجل دخولك للوصول للملف الشخصي', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.push(AppRoutes.roleSelection),
            icon: const Icon(Icons.login),
            label: const Text('تسجيل الدخول'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, UserModel user, AuthProvider authProvider, bool isDark) {
    final themeProvider = context.watch<ThemeProvider>();
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.backgroundDark : Colors.grey[100],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // الحساب - بدون المدينة
            _buildSection(context, title: 'الحساب', isDark: isDark, items: [
              _SettingItem(icon: Icons.phone_outlined, title: 'رقم الهاتف', subtitle: user.phone ?? 'غير محدد', onTap: () => _showEditProfileDialog(context, user, authProvider)),
            ]),
            const SizedBox(height: 16),
            
            // الإعدادات - المظهر بدل الوضع الليلي
            _buildSection(context, title: 'الإعدادات', isDark: isDark, items: [
              _SettingItem(icon: Icons.notifications_outlined, title: 'الإشعارات', onTap: () {}),
              _SettingItem(
                icon: Icons.palette_outlined,
                title: 'المظهر',
                subtitle: themeProvider.currentLabel,
                onTap: () => _showThemeDialog(context),
              ),
              _SettingItem(icon: Icons.language_outlined, title: 'اللغة', subtitle: _selectedLanguage == 'ar' ? 'العربية' : 'English', onTap: () => _showLanguageDialog(context)),
            ]),
            const SizedBox(height: 16),
            
            // الطلبات
            _buildSection(context, title: 'الطلبات', isDark: isDark, items: [
              _SettingItem(icon: Icons.receipt_long_outlined, title: 'طلباتي', onTap: () => context.push(AppRoutes.userOrders)),
              _SettingItem(icon: Icons.favorite_outline, title: 'المفضلة', onTap: () => context.push(AppRoutes.userFavorites)),
            ]),
            const SizedBox(height: 16),
            
            // المساعدة
            _buildSection(context, isDark: isDark, items: [
              _SettingItem(icon: Icons.help_outline, title: 'المساعدة والدعم', onTap: () {}),
              _SettingItem(icon: Icons.info_outline, title: 'حول التطبيق', onTap: () {}),
            ]),
            const SizedBox(height: 24),

            // تسجيل الخروج
            _buildActionButton(
              context,
              icon: Icons.logout,
              title: 'تسجيل الخروج',
              color: AppColors.error,
              isDark: isDark,
              onTap: () => _showLogoutDialog(context, authProvider),
            ),
            const SizedBox(height: 12),

            // حذف الحساب
            _buildActionButton(
              context,
              icon: Icons.delete_forever_outlined,
              title: 'حذف الحساب',
              color: Colors.red[800]!,
              isDark: isDark,
              isDestructive: true,
              onTap: () => _showDeleteAccountDialog(context, authProvider),
            ),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required bool isDark,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {String? title, required bool isDark, required List<_SettingItem> items}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary))),
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            return Column(
              children: [
                ListTile(
                  leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(item.icon, color: AppColors.primary, size: 22)),
                  title: Text(item.title),
                  subtitle: item.subtitle != null ? Text(item.subtitle!) : null,
                  trailing: item.trailing ?? const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: item.onTap,
                ),
                if (index < items.length - 1) Divider(height: 1, indent: 70, color: isDark ? Colors.white12 : Colors.grey[200]),
              ],
            );
          }),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
          ElevatedButton(
            onPressed: () async {
              final goRouter = GoRouter.of(context);
              Navigator.pop(context);
              await authProvider.signOut();
              goRouter.go(AppRoutes.roleSelection);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 48),
        title: const Text('حذف الحساب نهائياً'),
        content: const Text(
          'سيتم حذف حسابك وجميع بياناتك بشكل نهائي ولا يمكن التراجع عن هذا الإجراء.\n\nهل أنت متأكد؟',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final goRouter = GoRouter.of(context);
              Navigator.pop(context);
              
              try {
                // حذف الحساب من السيرفر
                final userId = authProvider.user?.uid;
                if (userId != null) {
                  await ApiService.delete('/auth/user/$userId');
                }
                await authProvider.signOut();
                goRouter.go(AppRoutes.roleSelection);
              } catch (e) {
                if (mounted) {
                  TopSnackBar.error(context, 'خطأ في حذف الحساب: $e');
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
            child: const Text('حذف الحساب', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Custom clipper للتحول من مستطيل كامل إلى دائرة
class _CircleRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;
  final double shrinkRatio;

  _CircleRevealClipper({
    required this.center,
    required this.radius,
    required this.shrinkRatio,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    
    if (shrinkRatio < 0.1) {
      path.addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    } else {
      final effectiveRadius = radius.clamp(25.0, size.width);
      path.addOval(Rect.fromCircle(center: center, radius: effectiveRadius));
    }
    
    return path;
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) {
    return center != oldClipper.center || 
           radius != oldClipper.radius || 
           shrinkRatio != oldClipper.shrinkRatio;
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  _SettingItem({required this.icon, required this.title, this.subtitle, this.trailing, this.onTap});
}
