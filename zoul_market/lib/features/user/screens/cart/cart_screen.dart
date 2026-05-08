import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة السلة
class CartScreen extends StatefulWidget {
  final bool embedded;
  
  const CartScreen({super.key, this.embedded = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> with AutomaticKeepAliveClientMixin {
  bool _isNegotiating = false;
  
  @override
  bool get wantKeepAlive => true;

  Future<void> _startNegotiation() async {
    final authProvider = context.read<AuthProvider>();
    final cartProvider = context.read<CartProvider>();
    final ordersProvider = context.read<OrdersProvider>();

    final user = authProvider.user;
    if (user == null) {
      TopSnackBar.show(context, 'يرجى تسجيل الدخول أولاً');
      context.push(AppRoutes.roleSelection);
      return;
    }

    if (cartProvider.isEmpty) return;

    setState(() => _isNegotiating = true);

    try {
      // إنشاء طلب بحالة معلقة للتفاوض
      final order = await ordersProvider.createOrder(
        userId: user.uid,
        userName: user.name,
        userPhone: user.phone,
        merchantId: cartProvider.currentMerchantId!,
        items: cartProvider.toOrderItems(),
        totalPrice: cartProvider.subtotal,
      );

      if (order != null) {
        // إفراغ السلة بعد إنشاء طلب التفاوض بنجاح
        cartProvider.clear();
        
        // الانتقال لشاشة التفاوض
        if (mounted) {
          context.push(AppRoutes.negotiationChatPath(order.id));
        }
      } else {
        if (mounted) {
                    TopSnackBar.error(context, 'حدث خطأ في إنشاء طلب التفاوض');
        }
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isNegotiating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(
        title: const Text(AppStrings.cart),
        actions: [
          Consumer<CartProvider>(
            builder: (context, cartProvider, _) {
              if (cartProvider.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('مسح السلة'),
                      content: const Text('هل أنت متأكد من مسح جميع المنتجات؟'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(AppStrings.cancel),
                        ),
                        TextButton(
                          onPressed: () {
                            cartProvider.clear();
                            Navigator.pop(context);
                          },
                          child: const Text(
                            AppStrings.delete,
                            style: TextStyle(color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('مسح الكل'),
              );
            },
          ),
        ],
      ),
      body: Consumer<CartProvider>(
        builder: (context, cartProvider, _) {
          if (cartProvider.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/empty_cart.png',
                      height: 240,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.shopping_cart_outlined,
                        size: 80,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      AppStrings.emptyCart,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'أضف منتجات للسلة للمتابعة',
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 180,
                      height: 42,
                      child: ElevatedButton(
                        onPressed: () => context.pop(),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(fontSize: 14),
                        ),
                        child: const Text('تصفح المنتجات'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              // معلومات المتجر - قابل للنقر للانتقال لصفحة المتجر
              GestureDetector(
                onTap: () {
                  if (cartProvider.currentMerchantId != null) {
                    context.push('/store/${cartProvider.currentMerchantId}');
                  }
                },
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      // سهم للفتح
                      Icon(
                        Icons.arrow_back_ios,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      
                      // اسم المتجر
                      Expanded(
                        child: Text(
                          'المتجر: ${cartProvider.currentMerchantName}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      // صورة المتجر
                      FutureBuilder<Map<String, dynamic>>(
                        future: cartProvider.currentMerchantId != null
                            ? ApiService.get('/auth/user/${cartProvider.currentMerchantId}')
                            : null,
                        builder: (context, snapshot) {
                          String? profileImage;
                          if (snapshot.hasData && snapshot.data?['success'] == true) {
                            profileImage = snapshot.data!['user']?['profileImage'] as String?;
                          }
                          
                          return Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: profileImage != null && profileImage.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: CloudinaryService.getOptimizedUrl(
                                        profileImage,
                                        width: 100,
                                        height: 100,
                                      ),
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => const Icon(
                                        Icons.store,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      errorWidget: (_, __, ___) => const Icon(
                                        Icons.store,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.store,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(),

              // قائمة المنتجات
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cartProvider.items.length,
                  itemBuilder: (context, index) {
                    final item = cartProvider.items[index];
                    return _buildCartItem(context, item, cartProvider, index);
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (cartProvider.currentMerchantId != null) {
                      context.push('/store/${cartProvider.currentMerchantId}');
                    } else {
                      context.go(AppRoutes.userHome);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text(AppStrings.addMoreProducts),
                ),
              ),

              const SizedBox(height: 8),

              // الملخص
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.subtotal,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${cartProvider.subtotal.toStringAsFixed(0)} ج.س',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isNegotiating ? null : _startNegotiation,
                            child: _isNegotiating
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text(AppStrings.negotiate),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => context.push(AppRoutes.checkout),
                            child: const Text(AppStrings.buy),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCartItem(
    BuildContext context,
    CartItem item,
    CartProvider cartProvider,
    int index,
  ) {
    return Dismissible(
      key: Key(item.productId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => cartProvider.removeItem(item.productId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // الصورة
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: item.productImage,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: AppColors.surfaceVariant,
                ),
                errorWidget: (_, __, ___) => Container(
                  color: AppColors.surfaceVariant,
                  child: const Icon(Icons.image_not_supported),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // المعلومات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.price.toStringAsFixed(0)} ج.س',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),

            // التحكم بالكمية
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove, size: 18),
                    onPressed: () => cartProvider.decrementQuantity(item.productId),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                  Text(
                    '${item.quantity}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () {
                      final success = cartProvider.incrementQuantity(item.productId);
                      if (!success) {
                                                TopSnackBar.error(context, 'لا يمكن إضافة أكثر من ${item.stock} قطعة (الحد الأقصى المتوفر)');
                      }
                    },
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: (100 * index).ms).slideX(begin: 0.1, end: 0),
    );
  }
}
