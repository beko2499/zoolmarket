import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/cart_provider.dart';
import '../shipment/create_shipment_screen.dart';
import '../shipment/my_shipments_screen.dart';

/// الصفحة الرئيسية للمستخدم
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final _searchController = TextEditingController();
  String? _selectedCity;

  @override
  void initState() {
    super.initState();
    // تأخير تحميل البيانات لما بعد البناء لتجنب خطأ setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // تعيين المدينة الافتراضية من المستخدم
      final userCity = context.read<AuthProvider>().user?.city;
      if (userCity != null && userCity.isNotEmpty) {
        _selectedCity = userCity;
      }
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final productsProvider = context.read<ProductsProvider>();
    await Future.wait([
      productsProvider.loadProducts(city: _selectedCity),
      productsProvider.loadCategories(),
    ]);
  }

  void _showCitySelector() {
    final cities = [
      'الخرطوم',
      'أم درمان',
      'بحري',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختر المدينة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            // خيار "الكل"
            ListTile(
              leading: Icon(
                Icons.public,
                color: _selectedCity == null ? AppColors.primary : Colors.grey,
              ),
              title: const Text('جميع المدن'),
              trailing: _selectedCity == null
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedCity = null);
                _loadData();
              },
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: cities.length,
                itemBuilder: (context, index) {
                  final city = cities[index];
                  final isSelected = _selectedCity == city;
                  return ListTile(
                    leading: Icon(
                      Icons.location_city,
                      color: isSelected ? AppColors.primary : Colors.grey,
                    ),
                    title: Text(city),
                    trailing: isSelected
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _selectedCity = city);
                      _loadData();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: CustomScrollView(
            slivers: [
              // AppBar
              SliverToBoxAdapter(
                child: _buildAppBar(),
              ),

              // بحث
              SliverToBoxAdapter(
                child: _buildSearchBar(),
              ),

              // التصنيفات
              SliverToBoxAdapter(
                child: _buildCategories(),
              ),

              // البانر
              SliverToBoxAdapter(
                child: _buildBanner(),
              ),

              // كارت الإرسالية
              SliverToBoxAdapter(
                child: _buildShipmentCard(),
              ),

              // عنوان المنتجات
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'المنتجات',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        onPressed: () => context.push(AppRoutes.userSearch),
                        child: const Text('عرض الكل'),
                      ),
                    ],
                  ),
                ),
              ),

              // شبكة المنتجات
              _buildProductsGrid(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAppBar() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final isGuest = authProvider.isGuest;
        final user = authProvider.user;
        
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // الموقع
              GestureDetector(
                onTap: _showCitySelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: AppColors.primary, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        _selectedCity ?? 'جميع المدن',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, color: AppColors.primary, size: 18),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // زر المحفظة
              if (!isGuest)
                GestureDetector(
                  onTap: () => context.push(AppRoutes.userWallet),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),

              // زر تسجيل الدخول أو البروفايل
              if (isGuest)
                GestureDetector(
                  onTap: () => context.push(AppRoutes.roleSelection),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person_outline, color: AppColors.primary, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'تسجيل / دخول',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                GestureDetector(
                  onTap: () => context.push(AppRoutes.userProfile),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        (user?.name?.isNotEmpty == true) 
                            ? user!.name![0].toUpperCase() 
                            : 'U',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ).animate().fadeIn().slideY(begin: -0.2, end: 0);
      },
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
              const Icon(Icons.search, color: AppColors.textHint),
              const SizedBox(width: 12),
              Text(
                'ابحث عن منتج...',
                style: TextStyle(color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildCategories() {
    return Consumer<ProductsProvider>(
      builder: (context, productsProvider, _) {
        // تصنيفات افتراضية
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
          height: 50,
          margin: const EdgeInsets.only(top: 16),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final (label, icon, id) = categories[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: CategoryChip(
                  label: label,
                  icon: icon,
                  isSelected: productsProvider.selectedCategory == id,
                  onTap: () => productsProvider.filterByCategory(id),
                ),
              );
            },
          ),
        ).animate().fadeIn(delay: 200.ms);
      },
    );
  }

  Widget _buildBanner() {
    return Container(
      height: 150,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Icon(
              Icons.shopping_bag_rounded,
              size: 150,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'عروض حصرية',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'خصم يصل إلى 50% على منتجات مختارة',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'تسوق الآن',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildShipmentCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateShipmentScreen()),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2D1B69) : const Color(0xFFF3EEFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '📦 اطلب إرسالية',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'وصّل أي شيء من مكان لمكان بسرعة',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 350.ms).slideX(begin: 0.05, end: 0);
  }

  Widget _buildProductsGrid() {
    return Consumer<ProductsProvider>(
      builder: (context, productsProvider, _) {
        if (productsProvider.isLoading) {
          return SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.7,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => const ProductCardShimmer(),
                childCount: 6,
              ),
            ),
          );
        }

        final products = productsProvider.filteredProducts;

        if (products.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'لا توجد منتجات',
              subtitle: 'جرب البحث أو تغيير التصنيف',
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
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
                  rating: product.rating > 0 ? product.rating : null,
                  onTap: () => context.push(AppRoutes.productDetailsPath(product.id)),
                ).animate().fadeIn(delay: (100 * (index % 6)).ms);
              },
              childCount: products.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Consumer<CartProvider>(
      builder: (context, cartProvider, _) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: isDark 
                    ? AppColors.primary.withOpacity(0.2) 
                    : Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'الرئيسية',
                isSelected: true,
                onTap: () {},
              ),
              _buildNavItem(
                icon: Icons.shopping_cart_outlined,
                activeIcon: Icons.shopping_cart_rounded,
                label: 'السلة',
                isSelected: false,
                badge: cartProvider.itemCount > 0 ? cartProvider.itemCount : null,
                onTap: () => context.push(AppRoutes.userCart),
              ),
              _buildNavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long_rounded,
                label: 'الفواتير',
                isSelected: false,
                onTap: () => context.push(AppRoutes.userInvoices),
              ),
              _buildNavItem(
                icon: Icons.local_shipping_outlined,
                activeIcon: Icons.local_shipping_rounded,
                label: 'إرسالية',
                isSelected: false,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyShipmentsScreen()),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.chat_bubble_outline,
                activeIcon: Icons.chat_bubble_rounded,
                label: 'المحادثات',
                isSelected: false,
                onTap: () => context.push(AppRoutes.userChats),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    IconData? activeIcon,
    required String label,
    required bool isSelected,
    int? badge,
    required VoidCallback onTap,
  }) {
    const activeColor = AppColors.primary;
    final displayIcon = isSelected ? (activeIcon ?? icon) : icon;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            badge != null
                ? Badge(
                    label: Text('$badge'),
                    child: Icon(
                      displayIcon,
                      color: isSelected ? activeColor : Colors.grey[400],
                      size: 24,
                    ),
                  )
                : Icon(
                    displayIcon,
                    color: isSelected ? activeColor : Colors.grey[400],
                    size: 24,
                  ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: activeColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
