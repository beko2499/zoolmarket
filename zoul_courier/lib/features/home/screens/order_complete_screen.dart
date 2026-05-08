import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';

/// شاشة اكتمال الطلب - شاشة النصر 🎉
class OrderCompleteScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OrderCompleteScreen({super.key, required this.order});

  @override
  State<OrderCompleteScreen> createState() => _OrderCompleteScreenState();
}

class _OrderCompleteScreenState extends State<OrderCompleteScreen> with TickerProviderStateMixin {
  late final AnimationController _lottieController;
  int _selectedRating = 0;
  bool _ratingSubmitted = false;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get order => widget.order;

  /// حساب عدد المنتجات
  int get _itemsCount {
    final items = order['items'];
    final itemsList = order['itemsList'];
    if (itemsList is List) return itemsList.length;
    if (items is List) return items.length;
    if (items is int) return items;
    return 0;
  }

  /// إرسال التقييم للسيرفر
  Future<void> _submitRating(int rating) async {
    setState(() {
      _selectedRating = rating;
    });

    final orderId = order['_id'] ?? '';
    if (orderId.isEmpty) return;

    final result = await ApiService.post('/orders/$orderId/rate', body: {
      'rating': rating,
    });

    if (mounted && result['success'] == true) {
      setState(() => _ratingSubmitted = true);
      TopSnackBar.success(context, 'شكراً لتقييمك! ⭐');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    final deliveryFee = order['deliveryFee'] ?? order['deliveryPrice'] ?? 0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              // ===== أنيميشن النجاح =====
              ClipRect(
                child: SizedBox(
                  width: 180,
                  height: 150,
                  child: Transform.scale(
                    scale: 1.6,
                    child: Lottie.asset(
                      'assets/images/registration/complete.json',
                      controller: _lottieController,
                      fit: BoxFit.contain,
                      onLoaded: (composition) {
                        _lottieController.duration = composition.duration;
                        _lottieController.animateTo(0.70);
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // سعر التوصيل
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$deliveryFee', style: TextStyle(fontSize: 52, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  const SizedBox(width: 8),
                  Text('ج.س', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.primary.withOpacity(0.7))),
                ],
              ).animate().fadeIn(delay: 400.ms).scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),

              const SizedBox(height: 6),

              Text(
                'تمت إضافتها لمحفظتك',
                style: TextStyle(fontSize: 15, color: subtleColor),
              ).animate().fadeIn(delay: 500.ms),

              const SizedBox(height: 28),

              // ===== تفاصيل الطلب =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12),
                  ],
                ),
                child: Column(
                  children: [
                    _detailRow(Icons.receipt_outlined, 'رقم الطلب', order['orderId'] ?? order['id'] ?? '', textColor, subtleColor),
                    Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1)),
                    _detailRow(Icons.store, 'المتجر', order['storeName'] ?? order['merchantName'] ?? 'المتجر', textColor, subtleColor),
                    Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1)),
                    _detailRow(Icons.person, 'العميل', order['customerName'] ?? order['userName'] ?? 'العميل', textColor, subtleColor),
                    Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1)),
                    _detailRow(Icons.shopping_bag_outlined, 'المنتجات', '$_itemsCount منتج', textColor, subtleColor),
                  ],
                ),
              ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.05, end: 0),

              const SizedBox(height: 24),

              // ===== تقييم تفاعلي =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      _ratingSubmitted ? 'شكراً لتقييمك! ⭐' : 'كيف كانت تجربتك؟',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        final starIndex = i + 1;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: GestureDetector(
                            onTap: _ratingSubmitted ? null : () => _submitRating(starIndex),
                            child: Icon(
                              _selectedRating >= starIndex ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 40,
                              color: _selectedRating >= starIndex ? Colors.amber[400] : Colors.grey[300],
                            ).animate().scale(delay: (800 + i * 100).ms, duration: 300.ms, curve: Curves.bounceOut),
                          ),
                        );
                      }),
                    ),
                    if (_selectedRating > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        _getRatingText(_selectedRating),
                        style: TextStyle(fontSize: 13, color: subtleColor),
                      ),
                    ],
                  ],
                ),
              ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.05, end: 0),

              const SizedBox(height: 28),

              // ===== زر العودة للرئيسية =====
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  icon: const Icon(Icons.home_outlined, size: 22, color: Colors.white),
                  label: const Text('العودة للرئيسية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: AppColors.primary.withOpacity(0.3),
                  ),
                ),
              ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1: return 'سيئة 😞';
      case 2: return 'مقبولة 😐';
      case 3: return 'جيدة 🙂';
      case 4: return 'رائعة 😊';
      case 5: return 'ممتازة! 🤩';
      default: return '';
    }
  }

  Widget _detailRow(IconData icon, String label, String value, Color textColor, Color subtleColor) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 13, color: subtleColor)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor), textAlign: TextAlign.left, overflow: TextOverflow.ellipsis, maxLines: 1),
        ),
      ],
    );
  }
}
