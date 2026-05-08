import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../../../shared/models/wallet_transaction.dart';
import '../../../auth/providers/auth_provider.dart';

/// شاشة سجل المعاملات الكاملة مع فلاتر زمنية
class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  int _selectedTimeFilter = 0;

  final _timeFilters = [
    {'label': 'الكل', 'icon': Icons.all_inclusive},
    {'label': 'اليوم', 'icon': Icons.today},
    {'label': 'أمس', 'icon': Icons.event},
    {'label': '7 أيام', 'icon': Icons.date_range},
    {'label': 'شهر', 'icon': Icons.calendar_month},
    {'label': 'أقدم', 'icon': Icons.history},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId != null) {
        context.read<WalletProvider>().loadWallet(userId);
      }
    });
  }

  List<WalletTransaction> _applyFilter(List<WalletTransaction> transactions) {
    if (_selectedTimeFilter == 0) return transactions;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return transactions.where((tx) {
      switch (_selectedTimeFilter) {
        case 1: // اليوم
          return tx.createdAt.isAfter(today);
        case 2: // أمس
          final yesterday = today.subtract(const Duration(days: 1));
          return tx.createdAt.isAfter(yesterday) && tx.createdAt.isBefore(today);
        case 3: // 7 أيام
          return tx.createdAt.isAfter(today.subtract(const Duration(days: 7)));
        case 4: // شهر
          return tx.createdAt.isAfter(today.subtract(const Duration(days: 30)));
        case 5: // أكثر من شهر
          return tx.createdAt.isBefore(today.subtract(const Duration(days: 30)));
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('سجل المعاملات'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Consumer<WalletProvider>(
        builder: (context, walletProvider, _) {
          final allTx = walletProvider.transactions;
          final filtered = _applyFilter(allTx);

          return Column(
            children: [
              // فلاتر زمنية
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: _timeFilters.length,
                  itemBuilder: (context, index) {
                    final filter = _timeFilters[index];
                    final isActive = _selectedTimeFilter == index;

                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTimeFilter = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isActive ? AppColors.primary : (isDark ? AppColors.surfaceDark : Colors.white),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isActive ? AppColors.primary : (isDark ? Colors.white12 : Colors.grey[300]!),
                            ),
                            boxShadow: isActive
                                ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                filter['icon'] as IconData,
                                size: 15,
                                color: isActive ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[600]),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                filter['label'] as String,
                                style: TextStyle(
                                  color: isActive ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[600]),
                                  fontSize: 12,
                                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ).animate().fadeIn(),

              // عدد النتائج
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      '${filtered.length} معاملة',
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedTimeFilter > 0)
                      GestureDetector(
                        onTap: () => setState(() => _selectedTimeFilter = 0),
                        child: Row(
                          children: [
                            Icon(Icons.clear_all, size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'مسح الفلتر',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // قائمة المعاملات
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد معاملات بهذا الفلتر',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          final userId = context.read<AuthProvider>().user?.uid;
                          if (userId != null) {
                            await context.read<WalletProvider>().loadWallet(userId);
                          }
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            indent: 70,
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                          ),
                          itemBuilder: (context, index) {
                            final tx = filtered[index];
                            return _buildTransactionTile(tx, index, isDark);
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTransactionTile(WalletTransaction tx, int index, bool isDark) {
    final isPositive = tx.isPositive;
    final color = isPositive ? AppColors.success : AppColors.error;
    final prefix = isPositive ? '+' : '-';

    IconData icon;
    Color iconBgColor;
    if (tx.description.contains('توصيل') || tx.description.contains('delivery')) {
      icon = Icons.delivery_dining;
      iconBgColor = AppColors.warning;
    } else if (tx.description.contains('شراء') || tx.description.contains('purchase')) {
      icon = Icons.shopping_cart_outlined;
      iconBgColor = AppColors.primary;
    } else if (tx.description.contains('شحن') || tx.description.contains('recharge')) {
      icon = Icons.add_circle_outline;
      iconBgColor = AppColors.success;
    } else if (tx.description.contains('استرداد') || tx.description.contains('refund')) {
      icon = Icons.replay;
      iconBgColor = Colors.orange;
    } else if (tx.description.contains('محجوز') || tx.description.contains('lock')) {
      icon = Icons.lock_outline;
      iconBgColor = Colors.orange;
    } else {
      icon = isPositive ? Icons.arrow_downward : Icons.arrow_upward;
      iconBgColor = color;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBgColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconBgColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDateTime(tx.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[600] : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$prefix${tx.amount.toStringAsFixed(0)} ج.س',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * (index % 10))).slideX(begin: 0.05, end: 0);
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return '${date.day}/${date.month}/${date.year} - ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
