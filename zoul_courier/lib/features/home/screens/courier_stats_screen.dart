import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';

/// شاشة الإحصائيات - بيانات حقيقية من الطلبات والمعاملات
class CourierStatsScreen extends StatefulWidget {
  const CourierStatsScreen({super.key});

  @override
  State<CourierStatsScreen> createState() => _CourierStatsScreenState();
}

class _CourierStatsScreenState extends State<CourierStatsScreen> {
  int _totalDeliveries = 0;
  int _monthDeliveries = 0;
  int _activeOrders = 0;
  int _cancelledOrders = 0;
  double _totalEarnings = 0;
  double _monthEarnings = 0;
  double _balance = 0;
  double _lockedAmount = 0;
  double _avgRating = 0;
  int _ratingCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);

    // جلب بيانات المستخدم
    final userResult = await ApiService.get('/auth/me');
    if (userResult['success'] == true) {
      final user = userResult['user'] ?? {};
      _balance = (user['walletBalance'] ?? 0).toDouble();
      _lockedAmount = (user['lockedAmount'] ?? 0).toDouble();
    }

    // جلب طلبات المندوب (المصدر الأساسي للإحصائيات)
    final ordersResult = await ApiService.get('/orders/courier');
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);

    int delivered = 0;
    int active = 0;
    int cancelled = 0;
    int monthDel = 0;
    double totalEarn = 0;
    double monthEarn = 0;
    double ratingSum = 0;
    int ratingCount = 0;

    if (ordersResult['success'] == true) {
      final List orders = ordersResult['orders'] ?? [];

      for (var o in orders) {
        final status = o['status'] ?? '';
        final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
        final fee = (deliveryInfo['agreedPrice'] ?? deliveryInfo['proposedPrice'] ?? o['deliveryPrice'] ?? 0).toDouble();

        if (status == 'delivered') {
          delivered++;
          totalEarn += fee;

          // تقييم
          if (o['courierRating'] != null) {
            ratingSum += (o['courierRating'] as num).toDouble();
            ratingCount++;
          }

          // هذا الشهر
          try {
            final date = DateTime.parse(o['deliveredAt'] ?? o['createdAt'] ?? '');
            if (date.isAfter(monthStart)) {
              monthDel++;
              monthEarn += fee;
            }
          } catch (_) {}
        } else if (status == 'pickup' || status == 'delivering') {
          active++;
        } else if (status == 'cancelled') {
          cancelled++;
        }
      }
    }

    // جلب إرساليات المندوب وإضافتها للإحصائيات
    final shipmentsResult = await ApiService.get('/shipments/courier');
    if (shipmentsResult['success'] == true) {
      final List shipments = shipmentsResult['shipments'] ?? [];

      for (var s in shipments) {
        final status = s['status'] ?? '';
        final fee = (s['agreedPrice'] ?? s['proposedPrice'] ?? 0).toDouble();

        if (status == 'delivered') {
          delivered++;
          totalEarn += fee;

          try {
            final date = DateTime.parse(s['deliveredAt'] ?? s['createdAt'] ?? '');
            if (date.isAfter(monthStart)) {
              monthDel++;
              monthEarn += fee;
            }
          } catch (_) {}
        } else if (status == 'accepted' || status == 'picked_up') {
          active++;
        } else if (status == 'cancelled') {
          cancelled++;
        }
      }
    }

    _totalDeliveries = delivered;
    _monthDeliveries = monthDel;
    _activeOrders = active;
    _cancelledOrders = cancelled;
    _totalEarnings = totalEarn;
    _monthEarnings = monthEarn;
    _ratingCount = ratingCount;
    _avgRating = ratingCount > 0 ? ratingSum / ratingCount : 0;

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الإحصائيات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor))
                .animate().fadeIn(),
            const SizedBox(height: 20),

            // Stats Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _buildStatCard('إجمالي التوصيلات', '$_totalDeliveries', Icons.local_shipping, AppColors.success, isDark, textColor),
                _buildStatCard('إجمالي الأرباح', '${_totalEarnings.toStringAsFixed(0)} ج.س', Icons.payments, AppColors.primary, isDark, textColor),
                _buildStatCard('هذا الشهر', '$_monthDeliveries توصيلة', Icons.calendar_month, AppColors.info, isDark, textColor),
                _buildStatCard('أرباح الشهر', '${_monthEarnings.toStringAsFixed(0)} ج.س', Icons.trending_up, const Color(0xFF9C27B0), isDark, textColor),
              ],
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 12),

            // صف ثاني
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.0,
              children: [
                _buildMiniCard('نشطة', '$_activeOrders', Icons.delivery_dining, Colors.blue, isDark, textColor),
                _buildMiniCard('ملغية', '$_cancelledOrders', Icons.cancel_outlined, Colors.red, isDark, textColor),
                _buildMiniCard(
                  'التقييم',
                  _ratingCount > 0 ? _avgRating.toStringAsFixed(1) : '-',
                  Icons.star_rounded,
                  Colors.amber[700]!,
                  isDark,
                  textColor,
                ),
              ],
            ).animate().fadeIn(delay: 300.ms),

            const SizedBox(height: 20),

            // الرصيد
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.africanGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الرصيد المتاح', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                        const SizedBox(height: 4),
                        Text('${_balance.toStringAsFixed(0)} ج.س', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 40, color: Colors.white24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('محجوز', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                        const SizedBox(height: 4),
                        Text('${_lockedAmount.toStringAsFixed(0)} ج.س', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms),

            const SizedBox(height: 20),

            // ملخص
            if (_totalDeliveries == 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.delivery_dining, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text('لا توجد توصيلات بعد', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('ابدأ بقبول الطلبات لتظهر إحصائياتك', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Flexible(child: Text(title, style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[500]), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
        ],
      ),
    );
  }

  Widget _buildMiniCard(String title, String value, IconData icon, Color color, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 8)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 2),
          Text(title, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
        ],
      ),
    );
  }
}
