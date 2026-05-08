import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../shared/models/user_model.dart';
import '../providers/auth_provider.dart';

/// شاشة البداية - Zoul Market (فيديو)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.asset('assets/vid/lv_0_20260106160539.mp4');
    
    try {
      await _controller.initialize();
      _controller.setLooping(false);
      _controller.setVolume(0); // بدون صوت
      
      setState(() {
        _isInitialized = true;
      });
      
      _controller.play();
      
      // الانتقال عند انتهاء الفيديو
      _controller.addListener(() {
        if (_controller.value.position >= _controller.value.duration) {
          _navigateAfterVideo();
        }
      });
      
    } catch (e) {
      // في حالة فشل تحميل الفيديو، انتقل بعد 3 ثوانٍ
      await Future.delayed(const Duration(seconds: 3));
      _navigateAfterVideo();
    }
  }

  void _navigateAfterVideo() {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    // الانتظار إذا كانت حالة المصادقة لا تزال "تحميل" أو "أولية"
    if (authProvider.isLoading || authProvider.status == AuthStatus.initial) {
      // نستمع للتغييرات
      authProvider.addListener(_onAuthStatusChanged);
      return;
    }
    
    _decideNavigation();
  }

  void _onAuthStatusChanged() {
    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();
    
    // بمجرد انتهاء التحميل
    if (!authProvider.isLoading && authProvider.status != AuthStatus.initial) {
      authProvider.removeListener(_onAuthStatusChanged);
      _decideNavigation();
    }
  }

  void _decideNavigation() {
    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();

    // إذا مسجل دخول - نذهب للصفحة حسب الدور
    if (authProvider.isAuthenticated && authProvider.user != null) {
      _navigateByRole(authProvider.user!.role);
    } else {
      // إذا ضيف أو غير مسجل - نذهب للصفحة الرئيسية (وضع التصفح)
      context.go(AppRoutes.userHome);
    }
  }

  void _navigateByRole(UserRole role) {
    final user = context.read<AuthProvider>().user;

    switch (role) {
      case UserRole.user:
        context.go(AppRoutes.userHome);
        break;
      case UserRole.merchant:
        final hasCompletedRegistration = user?.merchantInfo?.storeName != null &&
            user!.merchantInfo!.storeName.isNotEmpty;
        final isRejected = user?.accountStatus == AccountStatus.rejected;
        
        if (!hasCompletedRegistration || isRejected) {
          context.go(AppRoutes.merchantRegistration);
        } else {
          context.go(AppRoutes.merchantDashboard);
        }
        break;
      case UserRole.courier:
        context.go(AppRoutes.userHome);
        break;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isInitialized
          ? SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            )
          : const SizedBox.expand(), // شاشة سوداء أثناء التحميل
    );
  }
}
