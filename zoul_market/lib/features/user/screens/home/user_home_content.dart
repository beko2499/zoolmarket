import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/products_provider.dart';
import '../shipment/create_shipment_screen.dart';

/// محتوى الصفحة الرئيسية (بدون شريط التنقل)
class UserHomeContent extends StatefulWidget {
  const UserHomeContent({super.key});

  @override
  State<UserHomeContent> createState() => _UserHomeContentState();
}

class _UserHomeContentState extends State<UserHomeContent> with AutomaticKeepAliveClientMixin {
  final _searchController = TextEditingController();
  String? _selectedCity;
  String? _selectedCategory;
  
  // للعروض المتحركة
  late PageController _offersController;
  Timer? _autoScrollTimer;
  int _currentOfferIndex = 0;

  // بيانات العروض
  final List<Map<String, dynamic>> _offers = [
    {
      'image': 'assets/images/banner_dark.png',
      'darkImage': 'assets/images/banner_light.png',
      'route': 'search', // يوجه لصفحة البحث كما كان سابقاً
    },
    {
      'image': 'assets/images/banner_free_shipping_light.png',
      'darkImage': 'assets/images/banner_free_shipping_dark.png',
      'route': 'search', 
    },
    {
      'image': 'assets/images/banner_new_products_light.png',
      'darkImage': 'assets/images/banner_new_products_dark.png',
      'route': 'search',
    },
    {
      'image': 'assets/images/banner_season_sale_light.png',
      'darkImage': 'assets/images/banner_season_sale_dark.png',
      'route': 'search',
    },
    {
      'image': 'assets/images/banner_shipment_light.png',
      'darkImage': 'assets/images/banner_shipment_dark.png',
      'route': 'shipment',
    },
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _offersController = PageController(viewportFraction: 0.92);
    _startAutoScroll();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userCity = context.read<AuthProvider>().user?.city;
      if (userCity != null && userCity.isNotEmpty) {
        setState(() => _selectedCity = userCity);
      }
      _loadData();
    });
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (_offersController.hasClients) {
        final nextPage = (_currentOfferIndex + 1) % _offers.length;
        _offersController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _loadData() async {
    final productsProvider = context.read<ProductsProvider>();
    await Future.wait([
      productsProvider.loadProducts(city: _selectedCity),
      productsProvider.loadCategories(),
    ]);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _offersController.dispose();
    _autoScrollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        slivers: [
          // بحث
          SliverToBoxAdapter(
            child: _buildSearchBar(),
          ),

          // العروض (البانر) - تم تبديله مع التصنيفات
          SliverToBoxAdapter(
            child: _buildOffersCarousel(),
          ),

          // التصنيفات
          SliverToBoxAdapter(
            child: _buildCategories(),
          ),

          // عنوان المنتجات
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'المنتجات',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.userSearch),
                    child: Text(
                      'عرض الكل',
                      style: TextStyle(
                        inherit: true,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // شبكة المنتجات
          _buildProductsGrid(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => context.push(AppRoutes.userSearch),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(Icons.search, color: AppColors.textHint),
              const SizedBox(width: 12),
              Text(
                'ابحث عن منتج...',
                style: TextStyle(color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn().slideY(begin: 0.1, end: 0);
  }

  Widget _buildOffersCarousel() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16),
          height: 160,
          child: PageView.builder(
            controller: _offersController,
            itemCount: _offers.length,
            onPageChanged: (index) {
              setState(() => _currentOfferIndex = index);
            },
            itemBuilder: (context, index) {
              final offer = _offers[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildOfferCard(offer),
              );
            },
          ),
        ),
        
        // مؤشرات الصفحات
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_offers.length, (index) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _currentOfferIndex == index ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _currentOfferIndex == index 
                    ? AppColors.primary 
                    : AppColors.primary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildOfferCard(Map<String, dynamic> offer) {
    if (offer.containsKey('image')) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final imagePath = isDark ? offer['darkImage'] : offer['image'];
      
      return GestureDetector(
        onTap: () {
          if (offer['route'] == 'shipment') {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateShipmentScreen()),
            );
          } else {
            context.push(AppRoutes.userSearch);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              imagePath as String,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                // عنصر نائب في حالة خطأ تحميل الصورة
                return Container(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceVariant,
                  child: const Center(child: Icon(Icons.image_not_supported)),
                );
              },
            ),
          ),
        ),
      );
    }

    // التصميم الافتراضي للعروض الأخرى
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: offer['colors'] as List<Color>,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (offer['colors'] as List<Color>).first.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: 10,
            child: Icon(
              offer['icon'] as IconData,
              size: 120,
              color: Colors.white.withOpacity(0.15),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  offer['title'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  offer['subtitle'] as String,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    if (offer['route'] == 'shipment') {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreateShipmentScreen()),
                      );
                    } else {
                      context.push(AppRoutes.userSearch);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: (offer['colors'] as List<Color>).first,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    offer['route'] == 'shipment' ? 'اطلب الآن' : 'تسوق الآن',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    final categories = [
      ('الكل', Icons.apps, null),
      ('إلكترونيات', Icons.phone_android, 'electronics'),
      ('ملابس', Icons.checkroom, 'clothing'),
      ('أغذية', Icons.restaurant, 'food'),
      ('منزل ومطبخ', Icons.home, 'home'),
      ('تجميل وعناية', Icons.face_retouching_natural, 'beauty'),
      ('رياضة', Icons.sports_soccer, 'sports'),
      ('أخرى', Icons.more_horiz, 'other'),
    ];

    return Container(
      height: 100,
      margin: const EdgeInsets.only(top: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final (name, icon, category) = categories[index];
          final isSelected = _selectedCategory == category;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = category);
              context.read<ProductsProvider>().loadProducts(
                city: _selectedCity,
              );
            },
            child: Container(
              width: 70,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppColors.primary : AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildProductsGrid() {
    return Consumer<ProductsProvider>(
      builder: (context, productsProvider, _) {
        if (productsProvider.isLoading && productsProvider.products.isEmpty) {
          return const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        var products = productsProvider.products;
        
        // تصفية حسب التصنيف
        if (_selectedCategory != null) {
          products = products.where((p) => p.categoryId == _selectedCategory).toList();
        }

        if (products.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text('لا توجد منتجات', style: TextStyle(color: AppColors.textHint)),
                ],
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.75,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = products[index];
                return ProductCard(
                  id: product.id,
                  name: product.name,
                  image: product.images.isNotEmpty ? product.images.first : '',
                  price: product.price,
                  merchantName: product.merchantName,
                  rating: product.rating,
                  onTap: () => context.push(AppRoutes.productDetailsPath(product.id)),
                ).animate().fadeIn(delay: Duration(milliseconds: 50 * (index % 4)));
              },
              childCount: products.length,
            ),
          ),
        );
      },
    );
  }
}
