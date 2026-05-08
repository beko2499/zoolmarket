import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/providers/auth_provider.dart';

/// شاشة البداية - Zoul Courier (فيديو) - مع تحقق من التوكن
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
      _controller.setVolume(0);
      _controller.setPlaybackSpeed(1.5);
      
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
      await Future.delayed(const Duration(seconds: 2));
      _navigateAfterVideo();
    }
  }

  void _navigateAfterVideo() async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    await authProvider.init();

    if (!mounted) return;

    if (authProvider.isLoggedIn) {
      // المستخدم مسجل دخول - تحقق من حالته
      if (authProvider.isCourier && authProvider.isApproved) {
        context.go(AppRoutes.home);
      } else if (authProvider.isCourier && authProvider.isPending) {
        context.go(AppRoutes.pendingApproval);
      } else if (authProvider.hasCompletedRegistration) {
        context.go(AppRoutes.pendingApproval);
      } else {
        // مسجل دخول لكن لم يكمل التسجيل كمندوب
        context.go(AppRoutes.registration);
      }
    } else {
      context.go(AppRoutes.auth);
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
          : const SizedBox.expand(),
    );
  }
}
