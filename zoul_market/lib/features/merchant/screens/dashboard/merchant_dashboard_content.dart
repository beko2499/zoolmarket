import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../user/providers/notification_provider.dart';

class MerchantDashboardContent extends StatefulWidget {
  const MerchantDashboardContent({super.key});

  @override
  State<MerchantDashboardContent> createState() => _MerchantDashboardContentState();
}

class _MerchantDashboardContentState extends State<MerchantDashboardContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      await context.read<OrdersProvider>().loadMerchantOrders(user.uid);
      context.read<NotificationProvider>().loadNotifications(refresh: true);
      context.read<NotificationProvider>().loadUnreadCount();
      FcmService.saveTokenToServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF8F9FA),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.addProduct),
        backgroundColor: AppColors.primary,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 32, color: Colors.white),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await _loadData();
          },
          color: AppColors.primary,
          backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header & Awning Section
                _buildModernHeader(),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),

                      // Verification banner
                      Consumer<AuthProvider>(
                        builder: (context, authProvider, _) {
                          final status = authProvider.user?.accountStatus;
                          if (status == AccountStatus.approved) return const SizedBox.shrink();

                          final isBanned = status == AccountStatus.banned;
                          final isPending = status == AccountStatus.pending;
                          final color = isBanned ? Colors.red[800]! : (isPending ? Colors.orange : Colors.red);
                          final icon = isBanned ? Icons.gpp_bad : (isPending ? Icons.hourglass_top : Icons.block);
                          final title = isBanned ? 'حسابك محظور' : (isPending ? 'حسابك قيد المراجعة' : 'تم رفض حسابك');
                          final subtitle = isBanned
                              ? 'تم حظر حسابك وإخفاء منتجاتك. تواصل مع الإدارة'
                              : (isPending
                                  ? 'يمكنك إضافة منتجات ولكنها لن تظهر للمستخدمين حتى يتم التوثيق'
                                  : 'يرجى التواصل مع الدعم لمعرفة السبب');

                          return Container(
                            padding: const EdgeInsets.all(14),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: color.withAlpha(25),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: color.withAlpha(80)),
                            ),
                            child: Row(
                              children: [
                                Icon(icon, color: color, size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
                                      const SizedBox(height: 4),
                                      Text(subtitle, style: TextStyle(color: color.withAlpha(180), fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn().slideY(begin: -0.1, end: 0);
                        },
                      ),

                      // 2. Stats Cards
                      _buildModernStats(),

                      const SizedBox(height: 32),

                      // 3. Recent Orders
                      _buildModernRecentOrders(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final merchant = authProvider.user?.merchantInfo;
        final isVerified = authProvider.user?.accountStatus == AccountStatus.approved;

        return Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.push(AppRoutes.merchantProfile),
                        child: Row(
                          children: [
                            // Profile Image (Logo)
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.surfaceDark : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.5),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark 
                                        ? AppColors.primary.withOpacity(0.3) 
                                        : Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 26,
                                backgroundColor: isDark ? AppColors.surfaceDark : Colors.grey[100],
                                backgroundImage: (authProvider.user?.profileImage != null && authProvider.user!.profileImage!.isNotEmpty)
                                    ? CachedNetworkImageProvider(
                                        CloudinaryService.getOptimizedUrl(authProvider.user!.profileImage!, width: 200, height: 200),
                                      )
                                    : null,
                                child: (authProvider.user?.profileImage == null || authProvider.user!.profileImage!.isEmpty)
                                    ? Icon(Icons.store, color: AppColors.primary, size: 30)
                                    : null,
                              ),
                            ),
                            
                            const SizedBox(width: 12),
                            
                            // Name and Verification
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'مرحباً،',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          merchant?.storeName ?? 'متجري',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? Colors.white : AppColors.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      if (authProvider.user?.accountStatus == AccountStatus.banned)
                                        Icon(Icons.gpp_bad, color: Colors.red[700], size: 18)
                                      else if (isVerified)
                                        const Icon(Icons.verified, color: AppColors.primary, size: 18)
                                      else
                                        const Icon(Icons.pending_outlined, color: Colors.orange, size: 18),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Notification Bell
                    Consumer<NotificationProvider>(
                      builder: (context, provider, _) {
                        return Stack(
                          children: [
                            IconButton(
                              onPressed: () => context.push(AppRoutes.merchantNotifications),
                              icon: Icon(
                                Icons.notifications_outlined,
                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                                size: 26,
                              ),
                            ),
                            if (provider.unreadCount > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                  child: Text(
                                    '${provider.unreadCount > 9 ? "9+" : provider.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Awning Image with Electric Glow Effect
            Container(
              width: double.infinity,
              height: 60,
              decoration: BoxDecoration(
                boxShadow: isDark 
                    ? [
                        // Dark mode: Warm electric glow effect
                        BoxShadow(
                          color: const Color(0xFFFFB347).withOpacity(0.6), // Warm orange
                          blurRadius: 35,
                          offset: const Offset(0, 20),
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: const Color(0xFFFFD700).withOpacity(0.4), // Golden yellow
                          blurRadius: 50,
                          offset: const Offset(0, 25),
                          spreadRadius: 5,
                        ),
                        BoxShadow(
                          color: Colors.white.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 15),
                          spreadRadius: -5,
                        ),
                      ]
                    : [
                        // Light mode: Original black shadow
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 25,
                          offset: const Offset(0, 15),
                          spreadRadius: -5,
                        ),
                      ],
              ),
              child: Image.asset(
                'assets/images/store_awning.png',
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2, end: 0),
          ],
        );
      },
    );
  }

  Widget _buildModernStats() {
    return Consumer<OrdersProvider>(
      builder: (context, ordersProvider, _) {
        final orders = ordersProvider.orders;
        final newOrders = orders.where((o) => 
          o.status == OrderStatus.paid || 
          o.status == OrderStatus.pending ||
          o.status == OrderStatus.pickup ||
          o.status == OrderStatus.delivering
        ).length;
        final totalSales = orders
            .where((o) => o.status == OrderStatus.delivered || o.status == OrderStatus.delivering)
            .fold(0.0, (sum, o) => sum + o.finalPrice);

        return Row(
          children: [
            Expanded(
              child: _ModernStatCard(
                title: 'طلبات جديدة',
                value: '$newOrders',
                icon: Icons.shopping_bag_outlined,
                baseColor: AppColors.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _ModernStatCard(
                title: 'إجمالي المبيعات',
                value: '${totalSales.toStringAsFixed(0)} ج.س',
                icon: Icons.attach_money,
                baseColor: AppColors.success,
              ),
            ),
          ],
        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildModernRecentOrders() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Consumer<OrdersProvider>(
      builder: (context, ordersProvider, _) {
        if (ordersProvider.isLoading) {
          return const Center(child: LoadingIndicator());
        }

        final orders = ordersProvider.orders.take(5).toList();

        if (orders.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: isDark 
                      ? AppColors.primary.withOpacity(0.1) 
                      : Colors.black.withOpacity(0.03),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: EmptyState(
              icon: Icons.inbox_outlined,
              title: 'لا توجد طلبات حتى الآن',
              subtitle: 'انتظر وصول طلبات جديدة من العملاء',
            ),
          );
        }

        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الطلبات الأخيرة',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(AppRoutes.merchantOrders),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  child: const Text('عرض الكـل'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...orders.asMap().entries.map((entry) {
              final order = entry.value;
              final index = entry.key;
              return _ModernOrderCard(order: order, index: index);
            }),
          ],
        ).animate().fadeIn(delay: 300.ms);
      },
    );
  }
}

class _ModernStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color baseColor;

  const _ModernStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.baseColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? baseColor.withOpacity(0.2) 
                : Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: baseColor.withOpacity(isDark ? 0.2 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: baseColor, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.grey[400] : Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernOrderCard extends StatelessWidget {
  final OrderModel order;
  final int index;

  const _ModernOrderCard({required this.order, required this.index});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _getStatusColor(order.status);
    final statusText = _getStatusText(order.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? AppColors.primary.withOpacity(0.1) 
                : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Order/Product Image
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F3460) : const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: (order.items.isNotEmpty && order.items.first.productImage.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: CloudinaryService.getOptimizedUrl(
                        order.items.first.productImage,
                        width: 150,
                        height: 150,
                      ),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      errorWidget: (context, url, error) => Icon(
                        Icons.receipt_long_rounded,
                        color: isDark ? Colors.grey[500] : Colors.grey[400],
                        size: 24,
                      ),
                    )
                  : Icon(
                      Icons.receipt_long_rounded,
                      color: isDark ? Colors.grey[500] : Colors.grey[600],
                      size: 28,
                    ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.items.isNotEmpty 
                      ? order.items.first.productName 
                      : 'طلب #${order.oderId}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.items.length} منتج • #${order.oderId}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),

          // Price & Status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${order.finalPrice.toStringAsFixed(0)} ج.س',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: (100 * index).ms).slideX(begin: 0.1, end: 0);
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return const Color(0xFFFFB74D); // Soft Orange
      case OrderStatus.paid: return const Color(0xFF4DB6AC); // Teal
      case OrderStatus.pickup: return const Color(0xFF64B5F6); // Soft Blue
      case OrderStatus.delivering: return const Color(0xFF9575CD); // Soft Purple
      case OrderStatus.delivered: return const Color(0xFF81C784); // Soft Green
      case OrderStatus.cancelled: return const Color(0xFFE57373); // Soft Red
    }
  }

  String _getStatusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return AppStrings.pending;
      case OrderStatus.paid: return AppStrings.paid;
      case OrderStatus.pickup: return AppStrings.pickup;
      case OrderStatus.delivering: return AppStrings.delivering;
      case OrderStatus.delivered: return AppStrings.delivered;
      case OrderStatus.cancelled: return AppStrings.cancelled;
    }
  }
}
