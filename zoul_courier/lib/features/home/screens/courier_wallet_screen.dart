import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';

/// شاشة المحفظة - بيانات حقيقية من السيرفر
class CourierWalletScreen extends StatefulWidget {
  const CourierWalletScreen({super.key});

  @override
  State<CourierWalletScreen> createState() => _CourierWalletScreenState();
}

class _CourierWalletScreenState extends State<CourierWalletScreen> {
  double _balance = 0;
  double _lockedAmount = 0;
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWalletData();
  }

  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);

    // جلب بيانات المستخدم للرصيد
    final userResult = await ApiService.get('/auth/me');
    if (userResult['success'] == true) {
      final user = userResult['user'] ?? {};
      _balance = (user['walletBalance'] ?? 0).toDouble();
      _lockedAmount = (user['lockedAmount'] ?? 0).toDouble();
    }

    // جلب المعاملات
    final txResult = await ApiService.get('/wallet/transactions');
    if (txResult['success'] == true) {
      final txList = txResult['transactions'] as List? ?? [];
      _transactions = txList.map<Map<String, dynamic>>((t) {
        return {
          'id': t['_id'] ?? '',
          'type': t['type'] ?? '',
          'amount': (t['amount'] ?? 0).toDouble(),
          'description': t['description'] ?? '',
          'createdAt': t['createdAt'] ?? '',
        };
      }).toList();
    }

    if (mounted) setState(() => _isLoading = false);
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  // أيقونة ولون المعاملة حسب النوع
  _TxStyle _getTxStyle(String type, double amount) {
    switch (type) {
      case 'delivery_fee':
        return _TxStyle(Icons.local_shipping, Colors.blue, 'رسوم توصيل');
      case 'delivery_earning':
      case 'deliveryEarning':
        return _TxStyle(Icons.account_balance_wallet, AppColors.success, 'أرباح توصيل');
      case 'deliveryLock':
        return _TxStyle(Icons.lock_outline, Colors.orange, 'مبلغ محجوز');
      case 'recharge':
        return _TxStyle(Icons.add_circle_outline, AppColors.success, 'شحن رصيد');
      case 'purchase':
        return _TxStyle(Icons.shopping_cart, AppColors.error, 'شراء');
      case 'sale':
      case 'saleIncoming':
        return _TxStyle(Icons.store, AppColors.success, 'مبيعات');
      case 'withdraw':
        return _TxStyle(Icons.money_off, AppColors.error, 'سحب');
      case 'refund':
        return _TxStyle(Icons.replay, Colors.orange, 'استرداد');
      default:
        return amount >= 0
            ? _TxStyle(Icons.arrow_downward, AppColors.success, 'إيداع')
            : _TxStyle(Icons.arrow_upward, AppColors.error, 'خصم');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadWalletData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المحفظة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor))
                .animate().fadeIn(),
            const SizedBox(height: 20),

            // Balance Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.africanGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الرصيد المتاح', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('ج.س', style: TextStyle(fontSize: 16, color: Colors.white70)),
                      const SizedBox(width: 8),
                      Text(_balance.toStringAsFixed(0), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  if (_lockedAmount > 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline, color: Colors.white70, size: 18),
                          const SizedBox(width: 8),
                          Text('رصيد محجوز', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                          const Spacer(),
                          Text('${_lockedAmount.toStringAsFixed(0)} ج.س', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ).animate().fadeIn().slideY(begin: -0.1, end: 0),

            const SizedBox(height: 16),

            // الإجمالي
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10)],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppColors.info.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.account_balance, color: AppColors.info, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الإجمالي (متاح + محجوز)', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                      const SizedBox(height: 2),
                      Text('${(_balance + _lockedAmount).toStringAsFixed(0)} ج.س', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 150.ms),

            const SizedBox(height: 24),

            // Recent Transactions
            Row(
              children: [
                Text('آخر المعاملات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('${_transactions.length} معاملة', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_transactions.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text('لا توجد معاملات بعد', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('ستظهر هنا أرباحك من التوصيل', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms)
            else
              ..._transactions.asMap().entries.map((e) {
                final tx = e.value;
                final amount = (tx['amount'] as double);
                final style = _getTxStyle(tx['type'] ?? '', amount);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.15 : 0.03), blurRadius: 6)],
                  ),
                  child: Row(
                    children: [
                      // الأيقونة
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: style.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(style.icon, color: style.color, size: 18),
                      ),
                      const SizedBox(width: 12),
                      // الوصف
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx['description']?.isNotEmpty == true ? tx['description'] : style.label,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatTime(tx['createdAt'] ?? ''),
                              style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                            ),
                          ],
                        ),
                      ),
                      // المبلغ
                      Text(
                        '${amount >= 0 ? '+' : ''}${amount.toStringAsFixed(0)} ج.س',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: amount >= 0 ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: (200 + e.key * 80).ms);
              }),
          ],
        ),
      ),
    );
  }
}

class _TxStyle {
  final IconData icon;
  final Color color;
  final String label;
  const _TxStyle(this.icon, this.color, this.label);
}
