import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/api_service.dart';
import 'package:provider/provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/models/product_model.dart';
import '../../../../core/utils/top_snackbar.dart';

/// صفحة المتجر للمستخدمين - لعرض معلومات التاجر ومنتجاته
class UserMerchantStoreScreen extends StatefulWidget {
  final String merchantId;

  const UserMerchantStoreScreen({super.key, required this.merchantId});

  @override
  State<UserMerchantStoreScreen> createState() => _UserMerchantStoreScreenState();
}

class _UserMerchantStoreScreenState extends State<UserMerchantStoreScreen> {
  Map<String, dynamic>? _merchantData;
  List<ProductModel> _products = [];
  bool _isLoading = true;
  String? _error;
  
  // للتقييم
  int _userRating = 0;
  bool _hasRated = false;
  bool _isSubmittingRating = false;
  
  // التقييم المحلي (لعرضه فوراً بعد التقييم)
  double? _localRating;
  int? _localRatingCount;

  @override
  void initState() {
    super.initState();
    _loadMerchantData();
    _checkUserRating();
  }

  Future<void> _loadMerchantData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // جلب بيانات التاجر
      final merchantResult = await ApiService.get('/auth/user/${widget.merchantId}');

      if (merchantResult['success'] != true || merchantResult['user'] == null) {
        setState(() {
          _error = 'لم يتم العثور على المتجر';
          _isLoading = false;
        });
        return;
      }

      final merchantData = merchantResult['user'] as Map<String, dynamic>;

      // جلب منتجات التاجر
      final productsResult = await ApiService.get('/products/merchant/${widget.merchantId}');

      final products = ((productsResult['products'] as List?) ?? [])
          .map((p) => ProductModel.fromJson(p))
          .toList();

      if (mounted) {
        setState(() {
          _merchantData = merchantData;
          _products = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'حدث خطأ في تحميل البيانات: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkUserRating() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    try {
      final result = await ApiService.get('/ratings/${widget.merchantId}/${currentUser.uid}');

      if (result['success'] == true && result['rating'] != null && mounted) {
        setState(() {
          _userRating = result['rating']['rating'] ?? 0;
          _hasRated = true;
        });
      }
    } catch (e) {
      debugPrint('Error checking user rating: $e');
    }
  }

  Future<void> _submitRating(int rating) async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) {
            TopSnackBar.error(context, 'يجب تسجيل الدخول لتقييم المتجر');
      return;
    }

    setState(() => _isSubmittingRating = true);

    try {
      final result = await ApiService.post('/ratings', body: {
        'merchantId': widget.merchantId,
        'userId': currentUser.uid,
        'rating': rating,
      });

      if (result['success'] == true && mounted) {
        // تحديث القيم المحلية
        if (result['averageRating'] != null) {
          setState(() {
            _localRating = (result['averageRating'] as num).toDouble();
            _localRatingCount = result['ratingCount'] ?? 0;
          });
        }

        setState(() {
          _userRating = rating;
          _hasRated = true;
          _isSubmittingRating = false;
        });

                TopSnackBar.success(context, 'شكراً لتقييمك!');

        _loadMerchantData();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmittingRating = false);
                TopSnackBar.error(context, 'خطأ في إرسال التقييم: $e');
      }
    }
  }

  void _showRatingDialog() {
    int tempRating = _userRating;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'تقييم المتجر',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'كيف كانت تجربتك مع هذا المتجر؟',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return GestureDetector(
                    onTap: () => setDialogState(() => tempRating = starIndex),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        starIndex <= tempRating ? Icons.star : Icons.star_border,
                        color: AppColors.warning,
                        size: 40,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(
                _getRatingText(tempRating),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: tempRating > 0
                  ? () {
                      Navigator.pop(context);
                      _submitRating(tempRating);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('إرسال التقييم'),
            ),
          ],
        ),
      ),
    );
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'سيء جداً';
      case 2:
        return 'سيء';
      case 3:
        return 'متوسط';
      case 4:
        return 'جيد';
      case 5:
        return 'ممتاز';
      default:
        return 'اختر تقييمك';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFFAFAFA),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFFAFAFA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.store_mall_directory_outlined, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadMerchantData,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    final merchantInfo = _merchantData?['merchantInfo'] as Map<String, dynamic>?;
    final storeName = merchantInfo?['storeName'] ?? 'متجر';
    final storeDescription = merchantInfo?['storeDescription'] ?? '';
    final coverImage = merchantInfo?['coverImage'];
    final profileImage = _merchantData?['profileImage'];
    // استخدام التقييم المحلي إذا كان موجوداً، وإلا استخدام التقييم من الخادم
    final rating = _localRating ?? (merchantInfo?['rating'] ?? 0.0).toDouble();
    final ratingCount = _localRatingCount ?? (merchantInfo?['ratingCount'] ?? 0);
    final isVerified = _merchantData?['accountStatus'] == 'approved';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFFAFAFA),
      floatingActionButton: Builder(
        builder: (context) {
          final currentUser = context.read<AuthProvider>().user;
          // لا نعرض زر الدردشة إذا كان المستخدم هو التاجر نفسه أو غير مسجل
          if (currentUser == null || currentUser.uid == widget.merchantId) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton(
            onPressed: () {
              context.push(AppRoutes.directChatPath(widget.merchantId));
            },
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
          );
        },
      ),
      body: CustomScrollView(
        slivers: [
          // Hero Section
          SliverToBoxAdapter(
            child: _buildHeroSection(
              isDark: isDark,
              coverImage: coverImage,
              profileImage: profileImage,
              storeName: storeName,
              storeDescription: storeDescription,
              rating: rating,
              isVerified: isVerified,
            ),
          ),

          // Stats Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _buildStatsRow(isDark, rating, ratingCount),
            ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0),
          ),

          // Rating Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: _buildRatingSection(isDark),
            ).animate().fadeIn(delay: 350.ms),
          ),

          // Products Section Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text(
                    'منتجات المتجر',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_products.length} منتج',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 400.ms),
            ),
          ),

          // Products Grid
          _products.isEmpty
              ? SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'لا توجد منتجات حالياً',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.7,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final product = _products[index];
                        return _buildProductCard(product, isDark, index);
                      },
                      childCount: _products.length,
                    ),
                  ),
                ),

          // Bottom Padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 40),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection(bool isDark) {
    return GestureDetector(
      onTap: _isSubmittingRating ? null : _showRatingDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // أيقونة السهم
            Icon(
              Icons.arrow_back_ios,
              size: 14,
              color: AppColors.primary,
            ),
            
            const SizedBox(width: 8),
            
            // النصوص
            Expanded(
              child: Text(
                _hasRated ? 'تقييمك' : 'قيّم المتجر',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
            
            // النجوم
            if (_isSubmittingRating)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Row(
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return Icon(
                    starIndex <= _userRating ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                    size: 18,
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection({
    required bool isDark,
    String? coverImage,
    String? profileImage,
    required String storeName,
    required String storeDescription,
    required double rating,
    required bool isVerified,
  }) {
    // حساب الارتفاع الإضافي للوصف
    final hasDescription = storeDescription.isNotEmpty;
    final totalHeight = hasDescription ? 380.0 : 340.0;
    
    return SizedBox(
      height: totalHeight,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          // Cover Image with Wave Clip
          ClipPath(
            clipper: _WaveClipper(),
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: 220,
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

          // Safe Area + Back Button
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
                        color: Colors.black.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Profile Info - يتداخل مع الغلاف
          Positioned(
            top: 140,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // Logo Circle
                _buildLogoCircle(profileImage, isDark),

                const SizedBox(height: 12),

                // Store Name with Verification Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isVerified) ...[
                      const Icon(Icons.verified, color: AppColors.primary, size: 20),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      storeName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 200.ms),

                // Store Description
                if (storeDescription.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width - 60,
                      child: Text(
                        storeDescription,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: (isDark ? Colors.white : AppColors.textPrimary).withValues(alpha: 0.6),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 250.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoCircle(String? profileImage, bool isDark) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: (profileImage != null && profileImage.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: CloudinaryService.getOptimizedUrl(
                  profileImage,
                  width: 200,
                  height: 200,
                ),
                fit: BoxFit.cover,
                placeholder: (_, __) => _buildDefaultLogo(isDark),
                errorWidget: (_, __, ___) => _buildDefaultLogo(isDark),
              )
            : _buildDefaultLogo(isDark),
      ),
    ).animate().fadeIn(delay: 100.ms).scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
  }

  Widget _buildDefaultLogo(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0F3460) : AppColors.primary.withValues(alpha: 0.1),
      child: const Icon(Icons.store, size: 40, color: AppColors.primary),
    );
  }

  Widget _buildStatsRow(bool isDark, double rating, int ratingCount) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.inventory_2_outlined,
            value: '${_products.length}',
            label: 'منتجات',
            color: AppColors.primary,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.star_outline_rounded,
            value: rating.toStringAsFixed(1),
            label: '$ratingCount تقييم',
            color: const Color(0xFFFFB74D),
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(ProductModel product, bool isDark, int index) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetailsPath(product.id)),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    product.images.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: CloudinaryService.getOptimizedUrl(
                              product.images.first,
                              width: 300,
                              height: 300,
                            ),
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: isDark ? Colors.grey[800] : Colors.grey[200],
                              child: const Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: isDark ? Colors.grey[800] : Colors.grey[200],
                              child: const Icon(Icons.image, size: 40),
                            ),
                          )
                        : Container(
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                            child: const Icon(Icons.image, size: 40),
                          ),
                  ],
                ),
              ),
            ),

            // Product Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${product.price.toInt()} ج.س',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: (100 + index * 50).ms).slideY(begin: 0.1, end: 0);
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ],
      ),
    );
  }
}
