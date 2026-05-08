import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../providers/products_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة تفاصيل المنتج - تصميم جديد
class ProductDetailsScreen extends StatefulWidget {
  final String productId;

  const ProductDetailsScreen({super.key, required this.productId});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  ProductModel? _product;
  bool _isLoading = true;
  int _selectedImageIndex = 0;
  bool _isFavorite = false;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadProduct();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadProduct() async {
    final product = await context.read<ProductsProvider>().getProduct(widget.productId);
    if (mounted) {
      setState(() {
        _product = product;
        _isLoading = false;
      });
    }
  }

  void _addToCart() {
    if (_product == null) return;

    // التحقق من تسجيل الدخول
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isGuest) {
      context.push(AppRoutes.roleSelection);
      return;
    }

    final cartProvider = context.read<CartProvider>();
    final result = cartProvider.addItem(_product!);

    if (result == 1) {
      TopSnackBar.success(context, 'تمت الإضافة للسلة ✓');
      context.push(AppRoutes.userCart);
    } else if (result == 0) {
      TopSnackBar.error(context, AppStrings.cannotMixStores);
    } else if (result == -1) {
      TopSnackBar.error(context, 'الكمية المطلوبة تتجاوز المخزون المتاح (${_product!.stock} قطعة)');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: LoadingIndicator(),
      );
    }

    if (_product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'المنتج غير موجود',
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // المحتوى القابل للتمرير
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // قسم الصورة الكبير في الأعلى
                _buildHeroImageSection(),
                
                // الصور المصغرة
                if (_product!.images.length > 1)
                  _buildThumbnails(),
                
                // فراغ بسيط إذا كانت هناك صور مصغرة (لأنها تتداخل)
                SizedBox(height: _product!.images.length > 1 ? 0 : 20),
                
                // المعلومات
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // اسم المتجر مع صورة البروفايل
                      _buildStoreSection(),
                      
                      const SizedBox(height: 12),
                      
                      Text(
                        _product!.name,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: context.textColor,
                        ),
                      ).animate().fadeIn(delay: 50.ms),
                      
                      const SizedBox(height: 12),
                      
                      // التقييم والمخزون
                      if (_product!.rating > 0 || _product!.stock > 0)
                        Row(
                          children: [
                            if (_product!.rating > 0) ...[
                              const Icon(Icons.star, color: AppColors.warning, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                _product!.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Text(
                              '${_product!.stock} قطعة متوفرة',
                              style: TextStyle(
                                color: context.textSecondaryColor,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ).animate().fadeIn(delay: 100.ms),
                      
                      const SizedBox(height: 16),
                      
                      // بطاقات المعلومات البارزة
                      _buildInfoBadges(),
                      
                      const SizedBox(height: 24),
                      
                      // معلومات المنتج
                      Text(
                        'معلومات المنتج',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.textColor,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      Text(
                        _product!.description,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 14,
                          color: context.textSecondaryColor,
                          height: 1.6,
                        ),
                      ).animate().fadeIn(delay: 150.ms),
                      
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // شريط الأزرار العلوي مع blur فوق الصورة
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildFloatingAppBar(),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildFloatingAppBar() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20,
        right: 20,
        bottom: 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // زر المفضلة (على اليسار في RTL)
          Consumer<FavoritesProvider>(
            builder: (context, favoritesProvider, _) {
              final isFav = _product != null && favoritesProvider.isFavorite(_product!.id);
              return GestureDetector(
                onTap: () {
                  if (_product != null) {
                    favoritesProvider.toggleFavorite(_product!);
                                        TopSnackBar.show(context, isFav ? 'تم الإزالة من المفضلة' : 'تم الإضافة للمفضلة');
                  }
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    isFav ? Icons.favorite : Icons.favorite_border,
                    size: 22,
                    color: isFav ? AppColors.error : Colors.grey[700],
                  ),
                ),
              );
            },
          ),
          
          // زر الرجوع (على اليمين في RTL)
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroImageSection() {
    final images = _product!.images;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (images.isEmpty) {
      return Container(
        width: screenWidth,
        height: 420,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : const Color(0xFFF5F5F5),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(40),
            bottomRight: Radius.circular(40),
          ),
        ),
        child: Center(
          child: Icon(
            Icons.image_not_supported,
            size: 80,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
      );
    }
    
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(40),
        bottomRight: Radius.circular(40),
      ),
      child: SizedBox(
        width: screenWidth,
        height: 420,
        child: Stack(
          children: [
            // الصور القابلة للتمرير
            PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (index) {
                setState(() => _selectedImageIndex = index);
              },
              itemBuilder: (context, index) {
                return Hero(
                  tag: index == 0 ? 'product_${_product!.id}' : 'product_${_product!.id}_$index',
                  child: CachedNetworkImage(
                    imageUrl: images[index],
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: isDark ? AppColors.surfaceDark : const Color(0xFFF5F5F5),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: isDark ? AppColors.surfaceDark : const Color(0xFFF5F5F5),
                      child: const Icon(
                        Icons.image_not_supported,
                        size: 60,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                );
              },
            ),
            
            // مؤشر الصفحات
            if (images.length > 1)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    images.length,
                    (index) => Container(
                      width: _selectedImageIndex == index ? 24 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: _selectedImageIndex == index
                            ? Colors.white
                            : Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                          ),
                        ],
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

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // زر الرجوع
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.surfaceVariantColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new, size: 18),
            ),
          ),
          
          // العنوان
          const Text(
            'تفاصيل المنتج',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          
          // زر المفضلة
          Consumer<FavoritesProvider>(
            builder: (context, favoritesProvider, _) {
              final isFav = _product != null && favoritesProvider.isFavorite(_product!.id);
              return GestureDetector(
                onTap: () {
                  if (_product != null) {
                    favoritesProvider.toggleFavorite(_product!);
                                        TopSnackBar.show(context, isFav ? 'تم الإزالة من المفضلة' : 'تم الإضافة للمفضلة');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.surfaceVariantColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isFav ? Icons.favorite : Icons.favorite_border,
                    size: 20,
                    color: isFav ? AppColors.error : context.iconSecondaryColor,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMainImage() {
    final images = _product!.images;
    
    if (images.isEmpty) {
      return Container(
        height: 280,
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.surfaceVariantColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Icon(
            Icons.image_not_supported,
            size: 60,
            color: context.iconSecondaryColor,
          ),
        ),
      );
    }
    
    return Container(
      height: 280,
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceVariantColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          // الصور القابلة للتمرير
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: PageView.builder(
              itemCount: images.length,
              onPageChanged: (index) {
                setState(() => _selectedImageIndex = index);
              },
              itemBuilder: (context, index) {
                return Hero(
                  tag: index == 0 ? 'product_${_product!.id}' : 'product_${_product!.id}_$index',
                  child: CachedNetworkImage(
                    imageUrl: images[index],
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.image_not_supported,
                      size: 60,
                      color: Colors.grey,
                    ),
                  ),
                );
              },
            ),
          ),
          
          // مؤشر الصفحات
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (index) => Container(
                    width: _selectedImageIndex == index ? 20 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: _selectedImageIndex == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThumbnails() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Transform.translate(
      offset: const Offset(0, -32), // تداخل مع الصورة الرئيسية
      child: SizedBox(
        height: 72,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: _product!.images.length,
          itemBuilder: (context, index) {
            final isSelected = index == _selectedImageIndex;
            return GestureDetector(
              onTap: () {
                setState(() => _selectedImageIndex = index);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              child: Container(
                width: 64,
                height: 64,
                margin: const EdgeInsets.only(left: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? Border.all(color: AppColors.primary, width: 2)
                      : Border.all(color: Colors.transparent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Opacity(
                    opacity: isSelected ? 1.0 : 0.7,
                    child: CachedNetworkImage(
                      imageUrl: _product!.images[index],
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: isDark ? Colors.grey[800] : Colors.grey[200],
                      ),
                      errorWidget: (_, __, ___) => const Icon(Icons.image, size: 24),
                    ),
                  ),
                ),
              ),
            ).animate().fadeIn(delay: (50 * index).ms);
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  // قسم المتجر مع صورة البروفايل
  Widget _buildStoreSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      children: [
        // زر الدردشة في الجهة المعاكسة
        GestureDetector(
          onTap: () {
            if (_product != null) {
              context.push(AppRoutes.directChatPath(_product!.merchantId));
            }
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.chat_bubble_outline,
              color: AppColors.primary,
              size: 17,
            ),
          ),
        ),
        
        const Spacer(),
        
        // اسم المتجر (قابل للضغط لفتح البروفايل)
        GestureDetector(
          onTap: () => _openStoreProfile(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_back_ios,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_product!.merchantVerified)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      child: const Icon(
                        Icons.verified,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                  Text(
                    _product!.merchantName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              FutureBuilder<String?>(
                future: _getMerchantImage(),
                builder: (context, snapshot) {
                  return Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: snapshot.hasData && snapshot.data != null
                          ? CachedNetworkImage(
                              imageUrl: snapshot.data!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => _buildDefaultStoreIcon(),
                              errorWidget: (_, __, ___) => _buildDefaultStoreIcon(),
                            )
                          : _buildDefaultStoreIcon(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn();
  }

  Widget _buildDefaultStoreIcon() {
    return Container(
      color: AppColors.primary.withOpacity(0.1),
      child: const Icon(
        Icons.store,
        size: 22,
        color: AppColors.primary,
      ),
    );
  }

  Future<String?> _getMerchantImage() async {
    try {
      final result = await ApiService.get('/auth/user/${_product!.merchantId}');
      if (result['success'] == true && result['user'] != null) {
        return result['user']['profileImage'] as String?;
      }
    } catch (e) {
      // تجاهل الأخطاء
    }
    return null;
  }

  void _openStoreProfile() {
    context.push('/store/${_product!.merchantId}');
  }

  // بطاقات المعلومات البارزة
  Widget _buildInfoBadges() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        // التصنيف
        _buildBadge(
          icon: Icons.category_outlined,
          label: _getCategoryName(_product!.categoryId),
          isDark: isDark,
        ),
        
        // المدينة
        if (_product!.city != null && _product!.city!.isNotEmpty)
          _buildBadge(
            icon: Icons.location_on_outlined,
            label: _product!.city!,
            isDark: isDark,
          ),
        
        // قابل للتفاوض
        if (_product!.isNegotiable)
          _buildBadge(
            icon: Icons.handshake_outlined,
            label: 'قابل للتفاوض',
            isDark: isDark,
            isHighlight: true,
          ),
      ],
    ).animate().fadeIn(delay: 120.ms);
  }

  Widget _buildBadge({
    required IconData icon,
    required String label,
    required bool isDark,
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlight
            ? AppColors.primary.withOpacity(0.15)
            : (isDark ? AppColors.surfaceDark : Colors.grey[100]),
        borderRadius: BorderRadius.circular(20),
        border: isHighlight
            ? Border.all(color: AppColors.primary.withOpacity(0.3))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isHighlight
                  ? AppColors.primary
                  : (isDark ? Colors.white : Colors.grey[700]),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            icon,
            size: 16,
            color: isHighlight
                ? AppColors.primary
                : (isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            // السعر
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'السعر الإجمالي',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _product!.price.toStringAsFixed(0),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ج.س',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // زر الشراء
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF4A236), Color(0xFFE8912D)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _addToCart,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text(
                          'أضف للسلة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.shopping_bag, size: 20, color: Colors.white),
                      ],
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

  String _getCategoryName(String categoryId) {
    final categories = {
      'electronics': 'إلكترونيات',
      'clothing': 'ملابس',
      'food': 'أغذية',
      'home': 'منزل ومطبخ',
      'beauty': 'تجميل وعناية',
      'sports': 'رياضة',
      'other': 'أخرى',
    };
    return categories[categoryId] ?? categoryId;
  }
}
