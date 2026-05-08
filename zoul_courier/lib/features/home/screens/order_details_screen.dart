import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';
import 'order_pickup_screen.dart';
import 'courier_negotiation_chat_screen.dart';

/// شاشة تفاصيل الطلب - متصلة بالسيرفر
class OrderDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  double _slideProgress = 0.0;
  bool _confirmed = false;

  // المنتجات من بيانات الطلب الحقيقية
  List<Map<String, dynamic>> get _products {
    final itemsList = widget.order['itemsList'];
    if (itemsList != null && itemsList is List && itemsList.isNotEmpty) {
      return itemsList.map<Map<String, dynamic>>((item) {
        return {
          'name': item['productName'] ?? 'منتج',
          'qty': item['quantity'] ?? 1,
          'type': item['note'] ?? '',
        };
      }).toList();
    }
    // fallback
    return [{'name': 'منتج', 'qty': widget.order['items'] ?? 1, 'type': ''}];
  }

  /// قبول الطلب عبر API
  Future<void> _acceptOrder() async {
    final auth = context.read<AuthProvider>();
    final orderId = widget.order['_id'] ?? '';

    if (orderId.isEmpty) {
      TopSnackBar.error(context, 'خطأ: معرف الطلب غير موجود');
      return;
    }

    final result = await ApiService.put('/orders/$orderId', body: {
      'courierId': auth.userId,
      'status': 'pickup',
    });

    if (!mounted) return;

    if (result['success'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderPickupScreen(order: {
            ...widget.order,
            ...?result['order'],
          }),
        ),
      );
    } else {
      TopSnackBar.error(context, result['error'] ?? 'فشل قبول الطلب');
      setState(() {
        _confirmed = false;
        _slideProgress = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // ===== بطاقة تفاصيل المنتجات =====
                  _buildProductsCard(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 20),

                  // ===== المتجر والعميل =====
                  _buildStoreCustomerSection(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 20),

                  // ===== ملخص المبالغ =====
                  _buildSummaryCard(isDark, textColor, cardBg, subtleColor),
                ],
              ),
            ),

            // زر الإغلاق في الأعلى
            Positioned(
              top: 12,
              right: 16,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cardBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
                    ],
                  ),
                  child: Icon(Icons.close, color: textColor, size: 22),
                ),
              ).animate().fadeIn(),
            ),

            // ===== زر السحب للتأكيد =====
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: _buildSlideToConfirm(isDark, textColor, cardBg),
            ),
          ],
        ),
      ),
    );
  }

  // ===== بطاقة المنتجات =====
  Widget _buildProductsCard(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // العنوان
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Text('تفاصيل المنتجات', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textColor)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${_products.length} منتج', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
          const SizedBox(height: 12),

          // قائمة المنتجات
          ...List.generate(_products.length, (i) {
            final p = _products[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  // أيقونة المنتج
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text('${p['qty']}x', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // تفاصيل المنتج
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p['name'], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor)),
                        if ((p['type'] ?? '').isNotEmpty)
                          Text(p['type'], style: TextStyle(fontSize: 12, color: subtleColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: (100 + i * 60).ms);
          }),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.05, end: 0);
  }

  // ===== المتجر والعميل =====
  Widget _buildStoreCustomerSection(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          // المتجر - يمين
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: (widget.order['merchantProfileImage'] ?? '').isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: widget.order['merchantProfileImage'],
                            fit: BoxFit.cover, width: 64, height: 64,
                            placeholder: (_, __) => const Icon(Icons.store, color: AppColors.primary, size: 32),
                            errorWidget: (_, __, ___) => const Icon(Icons.store, color: AppColors.primary, size: 32),
                          )
                        : const Icon(Icons.store, color: AppColors.primary, size: 32),
                  ),
                ),
                const SizedBox(height: 10),
                Text(widget.order['storeName'] ?? 'المتجر', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: subtleColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(widget.order['area'] ?? '', style: TextStyle(fontSize: 11, color: subtleColor), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // الخط الفاصل
          Container(
            width: 1,
            height: 120,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: isDark ? Colors.grey[700] : Colors.grey[200],
          ),

          // العميل - يسار
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: (widget.order['userProfileImage'] ?? '').isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: widget.order['userProfileImage'],
                            fit: BoxFit.cover, width: 64, height: 64,
                            placeholder: (_, __) => const Icon(Icons.person, color: AppColors.info, size: 32),
                            errorWidget: (_, __, ___) => const Icon(Icons.person, color: AppColors.info, size: 32),
                          )
                        : const Icon(Icons.person, color: AppColors.info, size: 32),
                  ),
                ),
                const SizedBox(height: 10),
                Text(widget.order['customerName'] ?? 'العميل', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: subtleColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(widget.order['customerArea'] ?? '', style: TextStyle(fontSize: 11, color: subtleColor), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05, end: 0);
  }

  // ===== رسوم التوصيل + زر الخريطة =====
  Widget _buildSummaryCard(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text('رسوم التوصيل', style: TextStyle(fontSize: 14, color: subtleColor)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${widget.order['deliveryFee'] ?? 0}', style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(width: 8),
              Text('ج.س', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.primary.withOpacity(0.7))),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.route, size: 16, color: subtleColor),
              const SizedBox(width: 4),
              Text('المسافة: ${widget.order['distance'] ?? 'غير محدد'}', style: TextStyle(fontSize: 13, color: subtleColor)),
            ],
          ),
          const SizedBox(height: 20),
          // أزرار المسار والتفاوض
          Row(
            children: [
              // زر عرض المسار
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _openGoogleMaps,
                    icon: const Icon(Icons.map_outlined, size: 20, color: Colors.white),
                    label: const Text('عرض المسار', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4285F4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // زر التفاوض
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => CourierNegotiationChatScreen(order: widget.order)),
                    ),
                    icon: const Icon(Icons.chat_outlined, size: 20, color: Colors.white),
                    label: const Text('تفاوض', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7A00),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05, end: 0);
  }

  void _openGoogleMaps() async {
    final storeLat = widget.order['storeLat'] ?? 15.5007;
    final storeLng = widget.order['storeLng'] ?? 32.5599;
    final customerLat = widget.order['customerLat'] ?? 15.6150;
    final customerLng = widget.order['customerLng'] ?? 32.5340;
    final url = Uri.parse('https://www.google.com/maps/dir/$storeLat,$storeLng/$customerLat,$customerLng');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  // ===== زر السحب للتأكيد =====
  Widget _buildSlideToConfirm(bool isDark, Color textColor, Color cardBg) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double buttonPadding = 5.0;
        final maxSlide = constraints.maxWidth - 70 + buttonPadding;
        return Container(
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)]),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // النص مع تأثير الإيحاء
              Center(
                child: AnimatedOpacity(
                  opacity: _slideProgress > 0.3 ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.5), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, curve: Curves.easeInOut),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.7), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 100.ms, curve: Curves.easeInOut),
                      const SizedBox(width: 8),
                      const Text('اسحب لتأكيد الطلب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.7), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 200.ms, curve: Curves.easeInOut),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.5), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 300.ms, curve: Curves.easeInOut),
                    ],
                  ),
                ),
              ),

              // الزر المتحرك - من اليسار لليمين
              AnimatedPositioned(
                duration: _confirmed ? const Duration(milliseconds: 300) : Duration.zero,
                left: _confirmed ? maxSlide : buttonPadding + (_slideProgress * (maxSlide - buttonPadding)),
                top: 5,
                child: GestureDetector(
                  onHorizontalDragUpdate: _confirmed ? null : (details) {
                    setState(() {
                      _slideProgress += details.delta.dx / maxSlide;
                      _slideProgress = _slideProgress.clamp(0.0, 1.0);
                    });
                  },
                  onHorizontalDragEnd: _confirmed ? null : (details) {
                    if (_slideProgress > 0.75) {
                      setState(() {
                        _confirmed = true;
                        _slideProgress = 1.0;
                      });
                      // قبول الطلب عبر API
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) _acceptOrder();
                      });
                    } else {
                      setState(() => _slideProgress = 0.0);
                    }
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6),
                      ],
                    ),
                    child: Icon(
                      _confirmed ? Icons.check : Icons.arrow_back,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3, end: 0);
      },
    );
  }
}
