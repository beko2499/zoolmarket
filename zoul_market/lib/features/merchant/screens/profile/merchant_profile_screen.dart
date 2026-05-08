import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/models/user_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// صفحة الملف الشخصي للتاجر - تصميم عصري
class MerchantProfileScreen extends StatefulWidget {
  const MerchantProfileScreen({super.key});

  @override
  State<MerchantProfileScreen> createState() => _MerchantProfileScreenState();
}

class _MerchantProfileScreenState extends State<MerchantProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploadingProfile = false;
  bool _isUploadingCover = false;

  Future<void> _pickAndUploadImage({bool isCover = false}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: isCover ? 1200 : 800,
        maxHeight: isCover ? 800 : 800,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        if (isCover) {
          _isUploadingCover = true;
        } else {
          _isUploadingProfile = true;
        }
      });

      final imageUrl = await CloudinaryService.uploadImage(image.path);

      if (imageUrl != null && mounted) {
        if (isCover) {
          await context.read<AuthProvider>().updateMerchantCoverImage(imageUrl);
        } else {
          await context.read<AuthProvider>().updateProfileImage(imageUrl);
        }
        
                TopSnackBar.success(context, isCover ? 'تم تحديث صورة الغلاف' : 'تم تحديث شعار المتجر');
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'خطأ في رفع الصورة: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          if (isCover) {
            _isUploadingCover = false;
          } else {
            _isUploadingProfile = false;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFFAFAFA),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final user = auth.user;
          if (user == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final merchant = user.merchantInfo;
          final isVerified = user.accountStatus == AccountStatus.approved;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Hero Section with Wave
                _buildHeroSection(isDark, user),

                // Profile Card overlapping the wave - أقرب للغلاف
                Transform.translate(
                  offset: const Offset(0, -70),
                  child: Column(
                    children: [
                      // Logo Circle
                      _buildLogoCircle(user, isDark),
                      
                      const SizedBox(height: 12),
                      
                      // Store Name with Verification Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            merchant?.storeName ?? 'متجري',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (user.accountStatus == AccountStatus.banned)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.red[700],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('🚫 محظور', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                            )
                          else if (isVerified)
                            const Icon(Icons.verified, color: Colors.blue, size: 24),
                        ],
                      ).animate().fadeIn(delay: 200.ms),
                      
                      // Store Description
                      if (merchant?.storeDescription != null && merchant!.storeDescription!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 40, right: 40),
                          child: Text(
                            merchant.storeDescription!,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: (isDark ? Colors.white : AppColors.textPrimary).withOpacity(0.6),
                              height: 1.4,
                            ),
                          ),
                        ).animate().fadeIn(delay: 250.ms),
                      
                      const SizedBox(height: 24),
                      
                      // Stats Cards - الآن ديناميكية
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildStatsRow(user, merchant, isDark),
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0),
                      
                      const SizedBox(height: 24),
                      
                      // Menu Items
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildMenuSection(isDark, auth),
                      ).animate().fadeIn(delay: 400.ms),
                      
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroSection(bool isDark, UserModel user) {
    final coverImage = user.merchantInfo?.coverImage;
    
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        // Cover Image with Wave Clip - قابل للضغط
        GestureDetector(
          onTap: () => _showCoverOptions(coverImage),
          child: ClipPath(
            clipper: _WaveClipper(),
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: 280,
              decoration: BoxDecoration(
                gradient: coverImage == null || coverImage.isEmpty
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? [const Color(0xFFE67E22), const Color(0xFFD35400)]
                            : [const Color(0xFFFFB74D), const Color(0xFFFF9800)],
                      )
                    : null,
              ),
              child: coverImage != null && coverImage.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: CloudinaryService.getOptimizedUrl(coverImage, width: 1200, height: 800),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isDark
                                ? [const Color(0xFFE67E22), const Color(0xFFD35400)]
                                : [const Color(0xFFFFB74D), const Color(0xFFFF9800)],
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isDark
                                ? [const Color(0xFFE67E22), const Color(0xFFD35400)]
                                : [const Color(0xFFFFB74D), const Color(0xFFFF9800)],
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
        
        // Loading overlay for cover upload
        if (_isUploadingCover)
          ClipPath(
            clipper: _WaveClipper(),
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: 280,
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
          ),
        
        // Safe Area + Back Button فقط
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCoverOptions(String? coverImage) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1A1A2E)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'صورة الغلاف',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.visibility, color: AppColors.primary),
              title: const Text('عرض الصورة'),
              onTap: () {
                Navigator.pop(context);
                if (coverImage != null && coverImage.isNotEmpty) {
                  _showFullImage(coverImage, 'صورة الغلاف');
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: const Text('تغيير الصورة'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadImage(isCover: true);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showProfileOptions(String? profileImage) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1A1A2E)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'شعار المتجر',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.visibility, color: AppColors.primary),
              title: const Text('عرض الصورة'),
              onTap: () {
                Navigator.pop(context);
                if (profileImage != null && profileImage.isNotEmpty) {
                  _showFullImage(profileImage, 'شعار المتجر');
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: const Text('تغيير الصورة'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadImage(isCover: false);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showFullImage(String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) => Container(
                  height: 300,
                  color: Colors.black,
                  child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                ),
                errorWidget: (_, __, ___) => Container(
                  height: 300,
                  color: Colors.black,
                  child: const Center(child: Icon(Icons.error, color: Colors.white, size: 50)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoCircle(UserModel user, bool isDark) {
    return GestureDetector(
      onTap: () => _showProfileOptions(user.profileImage),
      child: Container(
        width: 110,
        height: 110,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? AppColors.surfaceDark : Colors.white,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipOval(
          child: _isUploadingProfile
              ? const Center(child: CircularProgressIndicator())
              : (user.profileImage != null && user.profileImage!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: CloudinaryService.getOptimizedUrl(
                        user.profileImage!,
                        width: 200,
                        height: 200,
                      ),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => _buildDefaultLogo(isDark),
                      errorWidget: (_, __, ___) => _buildDefaultLogo(isDark),
                    )
                  : _buildDefaultLogo(isDark),
        ),
      ),
    ).animate().fadeIn(delay: 100.ms).scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
  }

  Widget _buildDefaultLogo(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0F3460) : AppColors.primary.withOpacity(0.1),
      child: Icon(Icons.store, size: 45, color: AppColors.primary),
    );
  }

  Widget _buildStatsRow(UserModel user, dynamic merchant, bool isDark) {
    return FutureBuilder<List<int>>(
      future: _getStats(user.uid),
      builder: (context, snapshot) {
        final productsCount = snapshot.data?[0] ?? 0;
        final ordersCount = snapshot.data?[1] ?? 0;
        
        return Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.inventory_2_outlined,
                value: '$productsCount',
                label: 'منتجات',
                color: AppColors.primary,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.star_outline_rounded,
                value: '${(merchant?.rating ?? 0.0).toStringAsFixed(1)}',
                label: 'تقييم',
                color: const Color(0xFFFFB74D),
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.receipt_long_outlined,
                value: '$ordersCount',
                label: 'طلبات',
                color: const Color(0xFF4DB6AC),
                isDark: isDark,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<List<int>> _getStats(String merchantId) async {
    try {
      final productsResult = await ApiService.get('/products/merchant/$merchantId');
      final ordersResult = await ApiService.get('/orders/merchant');
      
      final productsCount = (productsResult['products'] as List?)?.length ?? 0;
      final ordersCount = (ordersResult['orders'] as List?)?.length ?? 0;
      
      return [productsCount, ordersCount];
    } catch (e) {
      debugPrint('Error getting stats: $e');
      return [0, 0];
    }
  }

  Widget _buildMenuSection(bool isDark, AuthProvider auth) {
    return Column(
      children: [
        // Main Menu Card
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.edit_outlined,
                title: 'تعديل المتجر',
                onTap: () {
                  context.push(AppRoutes.editMerchant);
                },
                isDark: isDark,
              ),
              _buildDivider(isDark),
              _MenuTile(
                icon: Icons.settings_outlined,
                title: 'إعدادات الحساب',
                onTap: () {
                  // TODO: Navigate to account settings
                },
                isDark: isDark,
              ),
              _buildDivider(isDark),
              _MenuTile(
                icon: Icons.headset_mic_outlined,
                title: 'الدعم والمساعدة',
                onTap: () {
                  // TODO: Navigate to support
                },
                isDark: isDark,
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Logout Button
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: _MenuTile(
            icon: Icons.logout,
            title: 'تسجيل الخروج',
            onTap: () => _showLogoutDialog(context, auth),
            isDark: isDark,
            isLogout: true,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 56,
      color: isDark ? Colors.grey[800] : Colors.grey[200],
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              final goRouter = GoRouter.of(context);
              Navigator.pop(context);
              
              await authProvider.signOut();
              goRouter.go(AppRoutes.roleSelection);
            },
            child: const Text('خروج', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// Wave Clipper for the cover image
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(0, size.height * 0.75);
    
    // Wave curve
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.85,
      size.width * 0.5,
      size.height * 0.75,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.65,
      size.width,
      size.height * 0.75,
    );
    
    path.lineTo(size.width, 0);
    path.close();
    
    return path;
  }
  
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Stat Card Widget
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool isDark;
  
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.isDark,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

// Menu Tile Widget
class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDark;
  final bool isLogout;
  
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.isDark,
    this.isLogout = false,
  });
  
  @override
  Widget build(BuildContext context) {
    final color = isLogout ? Colors.red : (isDark ? Colors.white : AppColors.textPrimary);
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (isLogout ? Colors.red : AppColors.primary).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: isLogout ? Colors.red : AppColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_left,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
