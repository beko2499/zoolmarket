import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';

/// شاشة تفاصيل الطلب الملغي
class OrderCancelledScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderCancelledScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    final items = order['itemsList'] as List? ?? [];

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textColor, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('طلب ملغي', style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // أيقونة الإلغاء
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cancel_outlined, color: Colors.red, size: 56),
            ).animate().fadeIn().scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1)),

            const SizedBox(height: 16),
            Text('تم إلغاء هذا الطلب',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red[400]))
                .animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 6),
            Text('#${order['id'] ?? ''}',
                style: TextStyle(fontSize: 13, color: subtleColor, fontFamily: 'monospace'))
                .animate().fadeIn(delay: 300.ms),

            const SizedBox(height: 28),

            // بطاقة التفاصيل
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.15 : 0.06), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  _row(Icons.store_outlined, 'المتجر', order['storeName'] ?? '', textColor, subtleColor),
                  const SizedBox(height: 14),
                  _row(Icons.person_outline, 'العميل', order['customerName'] ?? '', textColor, subtleColor),
                  const SizedBox(height: 14),
                  _row(Icons.location_on_outlined, 'من', order['merchantAddress'] ?? '', textColor, subtleColor),
                  const SizedBox(height: 14),
                  _row(Icons.pin_drop_outlined, 'إلى', order['customerArea'] ?? '', textColor, subtleColor),
                  const SizedBox(height: 14),
                  Divider(color: isDark ? Colors.grey[700] : Colors.grey[200]),
                  const SizedBox(height: 14),
                  _row(Icons.inventory_2_outlined, 'المنتجات', '${order['items'] ?? items.length} منتج', textColor, subtleColor),
                  const SizedBox(height: 14),
                  _row(Icons.payments_outlined, 'رسوم التوصيل', '${order['deliveryFee'] ?? 0} ج.س', textColor, subtleColor, valueColor: AppColors.primary),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.05, end: 0),

            // المنتجات
            if (items.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.15 : 0.06), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text('المنتجات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text('${item['quantity'] ?? 1}x',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(item['productName'] ?? 'منتج',
                                style: TextStyle(fontSize: 14, color: textColor)),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.05, end: 0),
            ],

            const SizedBox(height: 24),

            // زر العودة
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                label: const Text('العودة لطلباتي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ).animate().fadeIn(delay: 600.ms),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, Color textColor, Color subtleColor, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: subtleColor),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 13, color: subtleColor)),
        const Spacer(),
        Flexible(
          child: Text(value,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: valueColor ?? textColor),
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
