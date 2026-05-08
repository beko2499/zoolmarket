import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';
import 'transaction_history_screen.dart';

/// شاشة المحفظة - تصميم احترافي عالمي
class WalletScreen extends StatefulWidget {
  final bool embedded;
  
  const WalletScreen({super.key, this.embedded = false});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWallet();
    });
  }

  Future<void> _loadWallet() async {
    final userId = context.read<AuthProvider>().user?.uid;
    if (userId != null) {
      await context.read<WalletProvider>().loadWallet(userId);
    }
  }

  void _showRechargeOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_circle_outline, color: AppColors.success, size: 35),
            ),
            const SizedBox(height: 16),
            
            const Text(
              'شحن الرصيد',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'تواصل معنا لشحن رصيدك',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            _buildContactTile(
              icon: Icons.chat,
              color: const Color(0xFF25D366),
              title: 'واتساب',
              subtitle: '+249123703802',
              onTap: () => _openContact('whatsapp'),
            ),
            const SizedBox(height: 12),
            _buildContactTile(
              icon: Icons.send,
              color: const Color(0xFF0088CC),
              title: 'تيليجرام',
              subtitle: '+249123703802',
              onTap: () => _openContact('telegram'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withOpacity(0.2)),
      ),
      tileColor: color.withOpacity(0.05),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
    );
  }

  Future<void> _openContact(String type) async {
    Navigator.pop(context);
    Uri uri;
    if (type == 'whatsapp') {
      uri = Uri.parse('https://wa.me/249123703802');
    } else {
      uri = Uri.parse('https://t.me/+249123703802');
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    final authProvider = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (authProvider.isGuest) {
      return _buildGuestView(isDark);
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: Consumer<WalletProvider>(
        builder: (context, walletProvider, _) {
          if (walletProvider.isLoading) {
            return const LoadingIndicator();
          }

          return RefreshIndicator(
            onRefresh: _loadWallet,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // الشخصية والبطاقة
                SliverToBoxAdapter(
                  child: _buildHeroSection(walletProvider, isDark),
                ),
                
                // أزرار الإجراءات السريعة
                SliverToBoxAdapter(
                  child: _buildQuickActions(isDark),
                ),
                
                // عنوان المعاملات
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'آخر المعاملات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (walletProvider.transactions.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => const TransactionHistoryScreen(),
                              ));
                            },
                            child: Text(
                              'عرض الكل',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                
                // قائمة المعاملات
                if (walletProvider.transactions.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyTransactions(isDark),
                  )
                else
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[900] : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: walletProvider.transactions.length > 4 ? 4 : walletProvider.transactions.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 70,
                          color: isDark ? Colors.grey[800] : Colors.grey[200],
                        ),
                        itemBuilder: (context, index) {
                          final tx = walletProvider.transactions[index];
                          return _buildTransactionTile(tx, index, isDark);
                        },
                      ),
                    ),
                  ),
                
                const SliverToBoxAdapter(child: SizedBox(height: 30)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGuestView(bool isDark) {
    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/wallet_character.png',
                  height: 240,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 120,
                    color: AppColors.primary.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'سجّل دخولك',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'للوصول إلى محفظتك وإدارة رصيدك',
                  style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSection(WalletProvider walletProvider, bool isDark) {
    final user = context.read<AuthProvider>().user;
    final walletId = user?.walletId ?? 'XXXXXX';
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // الشخصية خلف البطاقة (أولاً = في الخلف)
          Positioned(
            top: -30,
            child: Image.asset(
              'assets/images/wallet_character.png',
              height: 180,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(height: 180),
            ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.2, end: 0),
          ),
          
          // البطاقة الذهبية (ثانياً = في الأمام)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 100),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.africanGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'رصيدك الحالي',
                      style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          const Text('نشط', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      walletProvider.balance.toStringAsFixed(0),
                      style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold, height: 1),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 8, right: 6),
                      child: Text('ج.س', style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline, color: Colors.white70, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'محجوز ${walletProvider.lockedAmount.toStringAsFixed(0)} ج.س',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 20, color: Colors.white30),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: walletId));
                                                        TopSnackBar.show(context, 'تم نسخ رقم المحفظة');
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(walletId, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1)),
                              const SizedBox(width: 6),
                              const Icon(Icons.copy, color: Colors.white70, size: 14),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildQuickActions(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildQuickActionButton(
            icon: Icons.add,
            label: 'شحن الرصيد',
            color: AppColors.success,
            onTap: _showRechargeOptions,
            isDark: isDark,
          ),
          _buildQuickActionButton(
            icon: Icons.history,
            label: 'سجل المعاملات',
            color: AppColors.info,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => const TransactionHistoryScreen(),
              ));
            },
            isDark: isDark,
          ),
          _buildQuickActionButton(
            icon: Icons.swap_horiz,
            label: 'تحويل',
            color: AppColors.warning,
            onTap: () {},
            isDark: isDark,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا توجد معاملات',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'ستظهر هنا معاملاتك المالية',
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(transaction, int index, bool isDark) {
    final isPositive = transaction.isPositive;
    final color = isPositive ? AppColors.success : AppColors.error;
    final prefix = isPositive ? '+' : '-';
    
    // تحديد الأيقونة حسب نوع المعاملة
    IconData icon;
    Color iconBgColor;
    if (transaction.description.contains('توصيل') || transaction.description.contains('delivery')) {
      icon = Icons.delivery_dining;
      iconBgColor = AppColors.warning;
    } else if (transaction.description.contains('شراء') || transaction.description.contains('purchase')) {
      icon = Icons.shopping_cart_outlined;
      iconBgColor = AppColors.primary;
    } else if (transaction.description.contains('شحن') || transaction.description.contains('recharge')) {
      icon = Icons.add_circle_outline;
      iconBgColor = AppColors.success;
    } else {
      icon = isPositive ? Icons.arrow_downward : Icons.arrow_upward;
      iconBgColor = color;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // أيقونة المعاملة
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
          
          // تفاصيل المعاملة
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(transaction.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[600] : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          
          // المبلغ والتاريخ
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix${transaction.amount.toStringAsFixed(0)} ج.س',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideX(begin: 0.05, end: 0);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
