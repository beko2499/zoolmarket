import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';

/// شاشة الفواتير مع فلاتر زمنية وحسب الحالة
class InvoicesListScreen extends StatefulWidget {
  final bool embedded;
  
  const InvoicesListScreen({super.key, this.embedded = false});

  @override
  State<InvoicesListScreen> createState() => _InvoicesListScreenState();
}

class _InvoicesListScreenState extends State<InvoicesListScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // فلتر الحالة: null = الكل
  OrderStatus? _selectedStatus;
  // فلتر الوقت: 0=الكل, 1=اليوم, 2=أمس, 3=7 أيام, 4=شهر, 5=أكثر من شهر
  int _selectedTimeFilter = 0;

  final _timeFilters = [
    {'label': 'الكل', 'icon': Icons.all_inclusive},
    {'label': 'اليوم', 'icon': Icons.today},
    {'label': 'أمس', 'icon': Icons.event},
    {'label': '7 أيام', 'icon': Icons.date_range},
    {'label': 'شهر', 'icon': Icons.calendar_month},
    {'label': 'أقدم', 'icon': Icons.history},
  ];

  final _statusFilters = [
    {'label': 'الكل', 'status': null, 'icon': Icons.list_alt},
    {'label': 'مدفوع', 'status': OrderStatus.paid, 'icon': Icons.payment},
    {'label': 'في الطريق', 'status': OrderStatus.delivering, 'icon': Icons.local_shipping},
    {'label': 'استلام', 'status': OrderStatus.pickup, 'icon': Icons.inventory},
    {'label': 'تم التوصيل', 'status': OrderStatus.delivered, 'icon': Icons.check_circle},
    {'label': 'ملغي', 'status': OrderStatus.cancelled, 'icon': Icons.cancel},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInvoices();
    });
  }

  Future<void> _loadInvoices() async {
    final userId = context.read<AuthProvider>().user?.uid;
    if (userId != null) {
      await context.read<OrdersProvider>().loadUserOrders(userId);
    }
  }

  List<OrderModel> _applyFilters(List<OrderModel> orders) {
    // فلترة أساسية: الطلبات المدفوعة وما بعدها
    var filtered = orders.where((order) =>
        order.status == OrderStatus.paid ||
        order.status == OrderStatus.pickup ||
        order.status == OrderStatus.delivered ||
        order.status == OrderStatus.delivering ||
        order.status == OrderStatus.cancelled).toList();

    // فلتر الحالة
    if (_selectedStatus != null) {
      filtered = filtered.where((o) => o.status == _selectedStatus).toList();
    }

    // فلتر الوقت
    if (_selectedTimeFilter > 0) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      filtered = filtered.where((o) {
        switch (_selectedTimeFilter) {
          case 1: // اليوم
            return o.createdAt.isAfter(today);
          case 2: // أمس
            final yesterday = today.subtract(const Duration(days: 1));
            return o.createdAt.isAfter(yesterday) && o.createdAt.isBefore(today);
          case 3: // 7 أيام
            return o.createdAt.isAfter(today.subtract(const Duration(days: 7)));
          case 4: // شهر
            return o.createdAt.isAfter(today.subtract(const Duration(days: 30)));
          case 5: // أكثر من شهر
            return o.createdAt.isBefore(today.subtract(const Duration(days: 30)));
          default:
            return true;
        }
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(
        title: const Text('الفواتير'),
        centerTitle: true,
      ),
      body: Consumer<OrdersProvider>(
        builder: (context, ordersProvider, _) {
          if (ordersProvider.isLoading) {
            return const LoadingIndicator();
          }

          final allPaid = ordersProvider.userOrders
              .where((order) =>
                  order.status == OrderStatus.paid ||
                  order.status == OrderStatus.pickup ||
                  order.status == OrderStatus.delivered ||
                  order.status == OrderStatus.delivering ||
                  order.status == OrderStatus.cancelled)
              .toList();

          if (allPaid.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/empty_invoices.png',
                      height: 180,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.receipt_long_outlined,
                        size: 80,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'لا توجد فواتير',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'ستظهر هنا فواتير مشترياتك المكتملة',
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final filtered = _applyFilters(ordersProvider.userOrders);

          return Column(
            children: [
              // فلاتر الحالة
              _buildStatusFilters(isDark),

              // فلاتر الوقت
              _buildTimeFilters(isDark),

              const SizedBox(height: 4),

              // عدد النتائج
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${filtered.length} فاتورة',
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedStatus != null || _selectedTimeFilter > 0)
                      GestureDetector(
                        onTap: () => setState(() {
                          _selectedStatus = null;
                          _selectedTimeFilter = 0;
                        }),
                        child: Row(
                          children: [
                            Icon(Icons.clear_all, size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'مسح الفلاتر',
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

              // قائمة الفواتير
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.filter_list_off, size: 56, color: Colors.grey[400]),
                            const SizedBox(height: 12),
                            Text(
                              'لا توجد فواتير بهذا الفلتر',
                              style: TextStyle(color: Colors.grey[500], fontSize: 15),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadInvoices,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return _buildInvoiceCard(filtered[index], index);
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

  Widget _buildStatusFilters(bool isDark) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: _statusFilters.length,
        itemBuilder: (context, index) {
          final filter = _statusFilters[index];
          final status = filter['status'] as OrderStatus?;
          final isActive = _selectedStatus == status;

          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedStatus = status),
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
    ).animate().fadeIn();
  }

  Widget _buildTimeFilters(bool isDark) {
    return SizedBox(
      height: 44,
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
                  color: isActive
                      ? AppColors.primary.withOpacity(0.12)
                      : (isDark ? AppColors.surfaceDark : Colors.white),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive ? AppColors.primary.withOpacity(0.5) : (isDark ? Colors.white12 : Colors.grey[300]!),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      filter['icon'] as IconData,
                      size: 14,
                      color: isActive ? AppColors.primary : (isDark ? Colors.grey[500] : Colors.grey[500]),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      filter['label'] as String,
                      style: TextStyle(
                        color: isActive ? AppColors.primary : (isDark ? Colors.grey[500] : Colors.grey[500]),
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
    ).animate().fadeIn(delay: 50.ms);
  }

  Widget _buildInvoiceCard(OrderModel order, int index) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.invoicePath(order.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: order.items.isNotEmpty && order.items.first.productImage.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            order.items.first.productImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.receipt,
                              color: AppColors.textHint,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.receipt,
                          color: AppColors.textHint,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.items.isNotEmpty
                            ? order.items.first.productName
                            : 'منتج',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'المتجر',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.items.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '+${order.items.length - 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                // شارة انتظار مندوب
                if (order.deliveryInfo?.isPublished == true && order.courierId == null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_shipping_outlined, size: 12, color: AppColors.warning),
                        const SizedBox(width: 4),
                        Text(
                          'انتظار مندوب',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            
            const Divider(height: 24),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '#${order.oderId}',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _formatDate(order.createdAt),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getStatusText(order.status),
                    style: TextStyle(
                      color: _getStatusColor(order.status),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${order.finalPrice.toStringAsFixed(0)} ج.س',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(delay: (80 * index).ms).slideX(begin: 0.05, end: 0),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.paid:
        return AppColors.success;
      case OrderStatus.delivered:
        return AppColors.primary;
      case OrderStatus.delivering:
        return AppColors.warning;
      case OrderStatus.pickup:
        return AppColors.info;
      case OrderStatus.cancelled:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.paid:
        return 'مدفوع';
      case OrderStatus.delivered:
        return 'تم التوصيل';
      case OrderStatus.delivering:
        return 'في الطريق';
      case OrderStatus.pickup:
        return 'استلام';
      case OrderStatus.cancelled:
        return 'ملغي';
      default:
        return 'غير معروف';
    }
  }
}
