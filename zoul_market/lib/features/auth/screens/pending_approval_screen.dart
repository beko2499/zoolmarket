import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../shared/models/user_model.dart';
import '../providers/auth_provider.dart';
import '../../../core/utils/top_snackbar.dart';

/// شاشة انتظار موافقة الأدمن
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // أيقونة الانتظار
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top,
                  size: 60,
                  color: AppColors.warning,
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 1000.ms),

              const SizedBox(height: 32),

              // العنوان
              Text(
                'جاري مراجعة طلبك',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 16),

              // الوصف
              Text(
                'تم إرسال طلبك بنجاح وهو الآن قيد المراجعة من قبل الإدارة. سنقوم بإعلامك فور الموافقة على حسابك.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 300.ms),

              const SizedBox(height: 48),

              // معلومات التواصل
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.info.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.support_agent, color: AppColors.info, size: 32),
                    const SizedBox(height: 12),
                    Text(
                      'للاستفسار تواصل معنا',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'WhatsApp: +249123703802',
                      style: TextStyle(color: AppColors.info),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms),

              const SizedBox(height: 48),

              // أزرار
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _refreshStatus(context),
                      icon: const Icon(Icons.refresh),
                      label: const Text('تحديث الحالة'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _logout(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('تسجيل خروج'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 500.ms),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refreshStatus(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.refreshUser();

    if (!context.mounted) return;

    if (authProvider.status == AuthStatus.authenticated) {
      // تمت الموافقة
      final role = authProvider.user?.role;
      switch (role) {
        case UserRole.merchant:
          context.go(AppRoutes.merchantDashboard);
          break;
        default:
          context.go(AppRoutes.userHome);
      }
    } else {
      // لا يزال قيد الانتظار
            TopSnackBar.warning(context, 'لا يزال طلبك قيد المراجعة');
    }
  }

  Future<void> _logout(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (context.mounted) {
      context.go(AppRoutes.userHome);
    }
  }
}
