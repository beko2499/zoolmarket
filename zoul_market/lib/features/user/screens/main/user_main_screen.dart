import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/products_provider.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../providers/notification_provider.dart';
import '../../../../core/services/fcm_service.dart';
import '../home/user_home_content.dart';
import '../cart/cart_screen.dart';
import '../invoices/invoices_list_screen.dart';
import '../wallet/wallet_screen.dart';
import '../chats/chats_list_screen.dart';
import '../shipment/my_shipments_screen.dart';

/// الشاشة الرئيسية للمستخدم مع تنقل بالتمرير
class UserMainScreen extends StatefulWidget {
  const UserMainScreen({super.key});

  @override
  State<UserMainScreen> createState() => _UserMainScreenState();
}

class _UserMainScreenState extends State<UserMainScreen> with WidgetsBindingObserver {
  int _currentIndex = 2;
  late PageController _pageController;
  String? _selectedCity;

  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _currentIndex);
    
    // إعداد مستمع لتغييرات المصادقة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // الاستماع لتغييرات المستخدم
      context.read<AuthProvider>().addListener(_onAuthChange);
      
      // تعيين المدينة الأولية
      final userCity = context.read<AuthProvider>().user?.city;
      if (userCity != null && userCity.isNotEmpty) {
        setState(() => _selectedCity = userCity);
      }
      
      // تعيين المستخدم الحالي
      _lastUserId = context.read<AuthProvider>().user?.uid;

      // تحميل المحفظة عند فتح التطبيق
      if (_lastUserId != null) {
        context.read<WalletProvider>().loadWallet(_lastUserId!);
      }

      // تحديث البيانات عند وصول إشعار FCM
      FcmService.onDataChanged = _refreshAllData;
    });
  }

  /// تحديث كل البيانات (عند وصول إشعار أو عند الرجوع للتطبيق)
  void _refreshAllData() {
    if (!mounted) return;
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) {
      context.read<WalletProvider>().loadWallet(uid);
      context.read<OrdersProvider>().loadUserOrders(uid);
      context.read<NotificationProvider>().loadUnreadCount();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAllData();
    }
  }

  void _onAuthChange() {
    final currentUser = context.read<AuthProvider>().user;
    final currentUserId = currentUser?.uid;

    // إذا تغير المستخدم
    if (currentUserId != _lastUserId) {
      if (currentUserId == null) {
        // تسجيل خروج
        context.read<CartProvider>().clear();
        context.read<OrdersProvider>().clear();
        context.read<NotificationProvider>().clear();
      } else {
        // تسجيل دخول جديد
        context.read<OrdersProvider>().loadUserOrders(currentUserId);
        context.read<NotificationProvider>().loadNotifications(refresh: true);
        context.read<NotificationProvider>().loadUnreadCount();
        FcmService.saveTokenToServer();
      }
      _lastUserId = currentUserId;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    FcmService.onDataChanged = null;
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

  void _showCitySelector() {
    final cities = [
      'جميع المدن',
      'الخرطوم',
      'أم درمان',
      'بحري',
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'اختر المدينة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: cities.length,
                itemBuilder: (context, index) {
                  final city = cities[index];
                  final isSelected = (city == 'جميع المدن' && _selectedCity == null) ||
                      city == _selectedCity;
                  
                  return ListTile(
                    title: Text(city),
                    trailing: isSelected
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedCity = city == 'جميع المدن' ? null : city;
                      });
                      // تحديث المنتجات
                      context.read<ProductsProvider>().loadProducts(
                        city: _selectedCity,
                      );
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // AppBar ثابت
            _buildAppBar(),
            
            // الصفحات القابلة للتمرير
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                physics: const BouncingScrollPhysics(),
                children: const [
                  CartScreen(embedded: true),
                  InvoicesListScreen(embedded: true),
                  UserHomeContent(),
                  MyShipmentsScreen(embedded: true),
                  ChatsListScreen(embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAppBar() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final isGuest = authProvider.isGuest;
        final user = authProvider.user;
        
        return Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // الموقع
              GestureDetector(
                onTap: _showCitySelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: AppColors.primary, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        _selectedCity ?? 'جميع المدن',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, color: AppColors.primary, size: 18),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // زر المحفظة (في المنتصف مع عرض الرصيد)
              if (!isGuest)
                Consumer<WalletProvider>(
                  builder: (context, walletProvider, _) {
                    return GestureDetector(
                      onTap: () => context.push(AppRoutes.userWallet),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${walletProvider.balance.toStringAsFixed(0)} ج.س',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

              const Spacer(),

              // زر الإشعارات
              if (!isGuest)
                Consumer<NotificationProvider>(
                  builder: (context, notifProvider, _) {
                    return GestureDetector(
                      onTap: () => context.push(AppRoutes.userNotifications),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(left: 4),
                        child: Badge(
                          isLabelVisible: notifProvider.unreadCount > 0,
                          label: Text(
                            '${notifProvider.unreadCount}',
                            style: const TextStyle(fontSize: 10, color: Colors.white),
                          ),
                          backgroundColor: AppColors.error,
                          child: Icon(
                            notifProvider.unreadCount > 0
                                ? Icons.notifications_rounded
                                : Icons.notifications_none_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // زر تسجيل الدخول أو البروفايل
              if (isGuest)
                GestureDetector(
                  onTap: () => context.push(AppRoutes.roleSelection),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person_outline, color: AppColors.primary, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'تسجيل / دخول',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                GestureDetector(
                  onTap: () => context.push(AppRoutes.userProfile),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primary,
                      backgroundImage: (user?.profileImage != null && user!.profileImage!.isNotEmpty)
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child: (user?.profileImage == null || user!.profileImage!.isEmpty)
                          ? Text(
                              (user?.name?.isNotEmpty == true) 
                                  ? user!.name![0].toUpperCase() 
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ).animate().fadeIn().slideY(begin: -0.2, end: 0);
      },
    );
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : Colors.white;
    final isHomeSelected = _currentIndex == 2;

    return Consumer<CartProvider>(
      builder: (context, cartProvider, _) {
        return Container(
          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          height: 72,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // الشريط مع الثقب
              Positioned(
                left: 0, right: 0, bottom: 0,
                height: 64,
                child: CustomPaint(
                  painter: _BottomNavNotchPainter(
                    bgColor: bgColor,
                    shadowColor: isDark
                        ? AppColors.primary.withOpacity(0.15)
                        : Colors.black.withOpacity(0.08),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),

              // العناصر الجانبية
              Positioned(
                left: 12, right: 12, bottom: 6, top: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      icon: Icons.shopping_cart_outlined,
                      activeIcon: Icons.shopping_cart_rounded,
                      label: 'السلة',
                      index: 0,
                      badge: cartProvider.itemCount > 0 ? cartProvider.itemCount : null,
                    ),
                    _buildNavItem(
                      icon: Icons.receipt_long_outlined,
                      activeIcon: Icons.receipt_long_rounded,
                      label: 'الفواتير',
                      index: 1,
                    ),
                    const SizedBox(width: 60),
                    _buildNavItem(
                      icon: Icons.local_shipping_outlined,
                      activeIcon: Icons.local_shipping_rounded,
                      label: 'إرسالية',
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
              ),

              // زر الرئيسية المركزي
              Positioned(
                top: -8,
                child: GestureDetector(
                  onTap: () => _onNavItemTapped(2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: isHomeSelected ? AppColors.primaryGradient : null,
                      color: isHomeSelected ? null : (isDark ? Colors.grey[700] : Colors.grey[200]),
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (isHomeSelected)
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                      ],
                    ),
                    child: Icon(
                      isHomeSelected ? Icons.home_rounded : Icons.home_outlined,
                      color: isHomeSelected ? Colors.white : Colors.grey[500],
                      size: 28,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    int? badge,
  }) {
    final isSelected = _currentIndex == index;
    const activeColor = AppColors.primary;

    return GestureDetector(
      onTap: () => _onNavItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            badge != null
                ? Badge(
                    label: Text('$badge'),
                    child: Icon(
                      isSelected ? activeIcon : icon,
                      color: isSelected ? activeColor : Colors.grey[400],
                      size: 22,
                    ),
                  )
                : Icon(
                    isSelected ? activeIcon : icon,
                    color: isSelected ? activeColor : Colors.grey[400],
                    size: 22,
                  ),
            if (isSelected) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: activeColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// رسام الشريط السفلي مع ثقب دائري في المنتصف
class _BottomNavNotchPainter extends CustomPainter {
  final Color bgColor;
  final Color shadowColor;

  _BottomNavNotchPainter({required this.bgColor, required this.shadowColor});

  @override
  void paint(Canvas canvas, Size size) {
    const notchRadius = 35.0;
    const notchMargin = 6.0;
    const cornerRadius = 30.0;
    final centerX = size.width / 2;
    final totalNotch = notchRadius + notchMargin;

    final path = Path();

    // نبدأ من زاوية علوية يسرى
    path.moveTo(0, cornerRadius);
    path.quadraticBezierTo(0, 0, cornerRadius, 0);

    // خط حتى بداية الثقب
    path.lineTo(centerX - totalNotch - 6, 0);

    // منحنى دخول الثقب
    path.cubicTo(
      centerX - totalNotch, 0,
      centerX - totalNotch, totalNotch,
      centerX, totalNotch,
    );

    // منحنى خروج الثقب
    path.cubicTo(
      centerX + totalNotch, totalNotch,
      centerX + totalNotch, 0,
      centerX + totalNotch + 6, 0,
    );

    // خط حتى زاوية علوية يمنى
    path.lineTo(size.width - cornerRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, cornerRadius);

    // جانب يمين
    path.lineTo(size.width, size.height - cornerRadius);
    path.quadraticBezierTo(size.width, size.height, size.width - cornerRadius, size.height);

    // أسفل
    path.lineTo(cornerRadius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - cornerRadius);

    path.close();

    // رسم الظل
    canvas.drawShadow(path, shadowColor, 10, true);

    // رسم الشكل
    final paint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BottomNavNotchPainter oldDelegate) {
    return oldDelegate.bgColor != bgColor || oldDelegate.shadowColor != shadowColor;
  }
}

