import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../wallet/merchant_wallet_screen.dart';
import '../chats/merchant_chats_screen.dart';
import '../products/merchant_products_screen.dart';
import '../orders/merchant_orders_screen.dart';
import 'merchant_dashboard_content.dart';

/// لوحة تحكم التاجر مع تنقل بالتمرير
class MerchantDashboardScreen extends StatefulWidget {
  const MerchantDashboardScreen({super.key});

  @override
  State<MerchantDashboardScreen> createState() => _MerchantDashboardScreenState();
}

class _MerchantDashboardScreenState extends State<MerchantDashboardScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    
    // تحميل البيانات
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      await context.read<OrdersProvider>().loadMerchantOrders(user.uid);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onNavItemTapped(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF9FAFB),
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          onPageChanged: _onPageChanged,
          physics: const BouncingScrollPhysics(),
          children: const [
            MerchantDashboardContent(),
            MerchantProductsScreen(embedded: true),
            MerchantOrdersScreen(embedded: true),
            MerchantWalletScreen(embedded: true),
            MerchantChatsScreen(embedded: true),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20), // Floating effect
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(30), // Rounded corners
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? AppColors.primary.withOpacity(0.2) 
                : Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'الرئيسية',
            index: 0,
          ),
          _buildNavItem(
            icon: Icons.inventory_2_outlined,
            activeIcon: Icons.inventory_2_rounded,
            label: 'المنتجات',
            index: 1,
          ),
          _buildNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'الطلبات',
            index: 2,
          ),
          _buildNavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            label: 'المحفظة',
            index: 3,
          ),
          _buildNavItem(
            icon: Icons.chat_bubble_outline,
            activeIcon: Icons.chat_bubble_rounded,
            label: 'المحادثات',
            index: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    Color? color,
  }) {
    final isSelected = _currentIndex == index;
    final activeColor = color ?? AppColors.primary;
    
    return GestureDetector(
      onTap: () => _onNavItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // Reduced padding
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? activeColor : Colors.grey[400],
              size: 24, // Slightly smaller icon
            ).animate(target: isSelected ? 1 : 0).scale(
              begin: const Offset(0.8, 0.8), 
              end: const Offset(1.0, 1.0),
              curve: Curves.elasticOut,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6), // Reduced spacing
              Flexible( // Prepare for small overflow
                child: Text(
                  label,
                  style: TextStyle(
                    color: activeColor,
                    fontSize: 12, // Slightly smaller font
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Cairo', 
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ).animate().fadeIn().slideX(begin: -0.2, end: 0),
            ] else 
              const SizedBox(width: 0), 
          ],
        ),
      ),
    );
  }
}
