import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة تأكيد الشراء
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _isProcessing = false;

  Future<void> _processPayment() async {
    final authProvider = context.read<AuthProvider>();
    final cartProvider = context.read<CartProvider>();
    final walletProvider = context.read<WalletProvider>();
    final ordersProvider = context.read<OrdersProvider>();

    final user = authProvider.user;
    if (user == null) return;

    // التحقق من الرصيد
    if (walletProvider.availableBalance < cartProvider.subtotal) {
            TopSnackBar.error(context, AppStrings.insufficientBalance);
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // إنشاء الطلب
      final order = await ordersProvider.createOrder(
        userId: user.uid,
        userName: user.name,
        userPhone: user.phone,
        merchantId: cartProvider.currentMerchantId!,
        items: cartProvider.toOrderItems(),
        totalPrice: cartProvider.subtotal,
      );

      if (order == null) {
        throw Exception('فشل إنشاء الطلب');
      }

      // خصم المبلغ من المحفظة
      final deducted = await walletProvider.deductBalance(
        userId: user.uid,
        amount: cartProvider.subtotal,
        description: 'شراء - طلب ${order.oderId}',
        orderId: order.id,
      );

      if (!deducted) {
        throw Exception('فشل خصم المبلغ');
      }

      // إضافة المبلغ للتاجر كرصيد محجوز
      await walletProvider.addLockedBalance(
        userId: cartProvider.currentMerchantId!,
        amount: cartProvider.subtotal,
        description: 'بيع - طلب ${order.oderId}',
        orderId: order.id,
      );

      // تحديث حالة الطلب إلى مدفوع
      await ordersProvider.updateOrderStatus(order.id, OrderStatus.paid);

      // مسح السلة
      cartProvider.clear();

      // إعادة تحميل بيانات المستخدم
      await authProvider.refreshUser();

      if (mounted) {
        // الانتقال للفاتورة
        context.go(AppRoutes.invoicePath(order.id));
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'حدث خطأ: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تأكيد الشراء'),
      ),
      body: Consumer3<CartProvider, WalletProvider, AuthProvider>(
        builder: (context, cartProvider, walletProvider, authProvider, _) {
          if (cartProvider.isEmpty) {
            return const EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'السلة فارغة',
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // صورة تأكيد الشراء
                Center(
                  child: Image.asset(
                    'assets/images/checkout_confirm.png',
                    height: 220,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ).animate().fadeIn().scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1.0, 1.0),
                ),

                const SizedBox(height: 8),

                // ملخص الطلب
                Text(
                  'ملخص الطلب',
                  style: Theme.of(context).textTheme.titleLarge,
                ).animate().fadeIn(),

                const SizedBox(height: 16),

                // قائمة المنتجات
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      // المتجر
                      Row(
                        children: [
                          const Icon(Icons.store, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            cartProvider.currentMerchantName ?? '',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const Divider(height: 24),

                      // المنتجات
                      ...cartProvider.items.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.productName,
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                      Text(
                                        'الكمية: ${item.quantity}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${item.total.toStringAsFixed(0)} ج.س',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ],
                            ),
                          )),

                      const Divider(height: 24),

                      // المجموع
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.total,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${cartProvider.subtotal.toStringAsFixed(0)} ج.س',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 24),

                // رصيد المحفظة
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('رصيد المحفظة'),
                            Text(
                              '${walletProvider.availableBalance.toStringAsFixed(0)} ج.س',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (walletProvider.availableBalance < cartProvider.subtotal)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'غير كافٍ',
                            style: TextStyle(color: AppColors.error, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ).animate().fadeIn(delay: 200.ms),

                // رسالة نقص الرصيد
                if (walletProvider.availableBalance < cartProvider.subtotal) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: AppColors.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'رصيدك غير كافٍ. يرجى شحن المحفظة أولاً.',
                            style: TextStyle(color: AppColors.warning),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push(AppRoutes.userWallet),
                          child: const Text('شحن'),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // زر التأكيد
                PrimaryButton(
                  text: AppStrings.confirmPayment,
                  isLoading: _isProcessing,
                  onPressed: walletProvider.availableBalance >= cartProvider.subtotal
                      ? _processPayment
                      : null,
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 16),

                // ملاحظة
                Center(
                  child: Text(
                    'سيتم خصم المبلغ من محفظتك',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
