import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/api_service.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../providers/products_provider.dart';
import '../../../../shared/models/product_model.dart';

/// شاشة البحث مع نتائج منتجات ومتاجر
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  final _debouncer = _Debouncer(milliseconds: 400);

  // فلاتر
  String? _selectedCity;
  String? _selectedCategory;
  double _minPrice = 0;
  double _maxPrice = 10000;
  bool _filtersApplied = false;

  // نتائج المتاجر
  List<Map<String, dynamic>> _merchantResults = [];

  final List<String> _cities = [
    'الكل', 'الخرطوم', 'أم درمان', 'بحري', 'الخرطوم شرق',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    _debouncer.run(() {
      if (!mounted) return;
      context.read<ProductsProvider>().search(query);
      // البحث عن المتاجر
      if (query.isNotEmpty) {
        _searchMerchants(query);
      } else {
        setState(() => _merchantResults = []);
      }
    });
  }

  Future<void> _searchMerchants(String query) async {
    try {
      final result = await ApiService.get('/auth/merchants/search', queryParams: {'q': query});
      if (result['success'] == true && mounted) {
        final merchants = (result['merchants'] as List<dynamic>?)?.map((m) {
          return <String, dynamic>{
            'id': m['id'] ?? '',
            'name': m['storeName'] ?? m['name'] ?? '',
            'city': m['city'] ?? '',
            'profileImage': m['profileImage'] ?? '',
            'coverImage': m['coverImage'] ?? '',
            'rating': (m['rating'] ?? 0).toDouble(),
            'totalOrders': m['totalOrders'] ?? 0,
            'verified': m['verified'] ?? false,
          };
        }).toList() ?? [];
        setState(() {
          _merchantResults = merchants;
        });
      }
    } catch (e) {
      debugPrint('Merchant search error: $e');
    }
  }

  List<ProductModel> _applyFilters(List<ProductModel> products) {
    return products.where((p) {
      // فلتر المدينة
      if (_selectedCity != null && _selectedCity != 'الكل') {
        if (p.city != _selectedCity) return false;
      }
      // فلتر السعر
      if (p.price < _minPrice || p.price > _maxPrice) return false;
      // فلتر التصنيف
      if (_selectedCategory != null && p.categoryId != _selectedCategory) return false;
      return true;
    }).toList();
  }

  void _showFilters() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categories = context.read<ProductsProvider>().categories;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الفلاتر', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  if (_filtersApplied)
                    TextButton(
                      onPressed: () {
                        setModalState(() {
                          _selectedCity = null;
                          _selectedCategory = null;
                          _minPrice = 0;
                          _maxPrice = 10000;
                        });
                        setState(() => _filtersApplied = false);
                      },
                      child: const Text('إعادة تعيين'),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // المدينة
              Text('المدينة', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[300] : Colors.grey[700])),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _cities.length,
                  itemBuilder: (context, index) {
                    final city = _cities[index];
                    final isActive = _selectedCity == city || (_selectedCity == null && city == 'الكل');
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: GestureDetector(
                        onTap: () {
                          setModalState(() {
                            _selectedCity = city == 'الكل' ? null : city;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: isActive ? AppColors.primary : (isDark ? Colors.grey[800] : Colors.grey[100]),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isActive ? AppColors.primary : Colors.transparent),
                          ),
                          child: Text(
                            city,
                            style: TextStyle(
                              color: isActive ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[700]),
                              fontSize: 13,
                              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // التصنيف
              if (categories.isNotEmpty) ...[
                Text('التصنيف', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[300] : Colors.grey[700])),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final isActive = _selectedCategory == null;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: GestureDetector(
                            onTap: () => setModalState(() => _selectedCategory = null),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: isActive ? AppColors.primary : (isDark ? Colors.grey[800] : Colors.grey[100]),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('الكل', style: TextStyle(
                                color: isActive ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[700]),
                                fontSize: 13, fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                              )),
                            ),
                          ),
                        );
                      }
                      final cat = categories[index - 1];
                      final isActive = _selectedCategory == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: GestureDetector(
                          onTap: () => setModalState(() => _selectedCategory = cat.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive ? AppColors.primary : (isDark ? Colors.grey[800] : Colors.grey[100]),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(cat.name, style: TextStyle(
                              color: isActive ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[700]),
                              fontSize: 13, fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                            )),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // السعر
              Text('نطاق السعر', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[300] : Colors.grey[700])),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${_minPrice.toInt()} ج.س', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  Text('${_maxPrice.toInt()} ج.س', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                ],
              ),
              RangeSlider(
                values: RangeValues(_minPrice, _maxPrice),
                min: 0, max: 10000, divisions: 100,
                activeColor: AppColors.primary,
                labels: RangeLabels('${_minPrice.toInt()}', '${_maxPrice.toInt()}'),
                onChanged: (values) {
                  setModalState(() {
                    _minPrice = values.start;
                    _maxPrice = values.end;
                  });
                },
              ),

              const SizedBox(height: 20),

              // زر تطبيق
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => _filtersApplied = true);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('تطبيق الفلاتر', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('البحث'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: _showFilters,
                icon: const Icon(Icons.tune_rounded),
              ),
              if (_filtersApplied)
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // شريط البحث
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'ابحث عن منتج أو متجر...',
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear, color: Colors.grey[400]),
                          onPressed: () {
                            _searchController.clear();
                            context.read<ProductsProvider>().search('');
                            setState(() => _merchantResults = []);
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onChanged: (value) {
                  setState(() {}); // لتحديث suffixIcon
                  _performSearch(value);
                },
              ),
            ),
          ),

          // النتائج
          Expanded(
            child: Consumer<ProductsProvider>(
              builder: (context, productsProvider, _) {
                if (productsProvider.isLoading) {
                  return const LoadingIndicator();
                }

                final query = _searchController.text;
                if (query.isEmpty) {
                  return _buildEmptySearch(isDark);
                }

                final allProducts = productsProvider.searchResults;
                final products = _applyFilters(allProducts);
                final merchants = _merchantResults;

                if (products.isEmpty && merchants.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off,
                    title: 'لا توجد نتائج',
                    subtitle: 'جرب كلمات بحث مختلفة أو غيّر الفلاتر',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    // نتائج المتاجر
                    if (merchants.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 12),
                        child: Row(
                          children: [
                            Icon(Icons.store, size: 18, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'المتاجر (${merchants.length})',
                              style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...merchants.asMap().entries.map((entry) =>
                        _buildMerchantTile(entry.value, entry.key, isDark),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // نتائج المنتجات
                    if (products.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 12),
                        child: Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined, size: 18, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'المنتجات (${products.length})',
                              style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...products.asMap().entries.map((entry) =>
                        _buildProductTile(entry.value, entry.key, isDark),
                      ),
                    ],

                    const SizedBox(height: 30),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySearch(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'ابحث عن منتج أو متجر',
            style: TextStyle(fontSize: 16, color: Colors.grey[500], fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            'اكتب اسم المنتج أو المتجر للبحث',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  // بطاقة متجر (شريط أفقي)
  Widget _buildMerchantTile(Map<String, dynamic> merchant, int index, bool isDark) {
    final profileImage = merchant['profileImage'] ?? '';
    final rating = (merchant['rating'] ?? 0).toDouble();
    final totalOrders = merchant['totalOrders'] ?? 0;

    return GestureDetector(
      onTap: () => context.push(AppRoutes.storePath(merchant['id'])),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // صورة المتجر
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: profileImage.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: profileImage,
                      width: 50, height: 50,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 50, height: 50,
                        color: AppColors.primary.withOpacity(0.1),
                        child: Icon(Icons.storefront, color: AppColors.primary, size: 26),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 50, height: 50,
                        color: AppColors.primary.withOpacity(0.1),
                        child: Icon(Icons.storefront, color: AppColors.primary, size: 26),
                      ),
                    )
                  : Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.storefront, color: AppColors.primary, size: 26),
                    ),
            ),
            const SizedBox(width: 14),
            // تفاصيل المتجر
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          merchant['name'] ?? '',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (merchant['verified'] == true) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified, size: 16, color: AppColors.primary),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if ((merchant['city'] ?? '').isNotEmpty) ...[
                        Icon(Icons.location_on, size: 13, color: Colors.grey[500]),
                        const SizedBox(width: 2),
                        Text(
                          merchant['city'],
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (rating > 0) ...[
                        Icon(Icons.star, size: 13, color: AppColors.warning),
                        const SizedBox(width: 2),
                        Text(
                          rating.toStringAsFixed(1),
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (totalOrders > 0) ...[
                        Icon(Icons.shopping_bag_outlined, size: 13, color: Colors.grey[500]),
                        const SizedBox(width: 2),
                        Text(
                          '$totalOrders طلب',
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // سهم التنقل
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 60 * index)).slideX(begin: 0.05, end: 0);
  }

  // بطاقة منتج (شريط أفقي)
  Widget _buildProductTile(ProductModel product, int index, bool isDark) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetailsPath(product.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // صورة المنتج
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: product.images.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: product.images.first,
                      width: 70, height: 70,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 70, height: 70,
                        color: isDark ? Colors.grey[800] : Colors.grey[100],
                        child: Icon(Icons.image, color: Colors.grey[400]),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 70, height: 70,
                        color: isDark ? Colors.grey[800] : Colors.grey[100],
                        child: Icon(Icons.image, color: Colors.grey[400]),
                      ),
                    )
                  : Container(
                      width: 70, height: 70,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[800] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.image, color: Colors.grey[400]),
                    ),
            ),
            const SizedBox(width: 12),
            // تفاصيل المنتج
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.merchantName,
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '${product.price.toStringAsFixed(0)} ج.س',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      if (product.rating > 0) ...[
                        Icon(Icons.star, size: 14, color: AppColors.warning),
                        const SizedBox(width: 2),
                        Text(
                          product.rating.toStringAsFixed(1),
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideX(begin: 0.05, end: 0);
  }
}

/// Debouncer لتأخير البحث
class _Debouncer {
  final int milliseconds;
  VoidCallback? _action;
  bool _disposed = false;
  
  _Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _action = action;
    Future.delayed(Duration(milliseconds: milliseconds), () {
      if (!_disposed) _action?.call();
    });
  }

  void dispose() => _disposed = true;
}
