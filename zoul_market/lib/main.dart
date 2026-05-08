import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'core/services/api_service.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'app_router.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/user/providers/cart_provider.dart';
import 'features/user/providers/products_provider.dart';
import 'shared/providers/wallet_provider.dart';
import 'shared/providers/orders_provider.dart';
import 'features/user/providers/favorites_provider.dart';
import 'features/user/providers/notification_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/fcm_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // تحميل التوكن المحفوظ
  await ApiService.loadToken();

  // تهيئة Firebase
  await Firebase.initializeApp();
  await FcmService.init();

  // إذا كان المستخدم مسجل دخوله بالفعل، أرسل FCM token
  if (ApiService.isLoggedIn) {
    FcmService.saveTokenToServer();
  }

  runApp(const ZoulMarketApp());
}

class ZoulMarketApp extends StatefulWidget {
  const ZoulMarketApp({super.key});

  @override
  State<ZoulMarketApp> createState() => _ZoulMarketAppState();
}

class _ZoulMarketAppState extends State<ZoulMarketApp> {
  late final AuthProvider _authProvider;
  late final ThemeProvider _themeProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _themeProvider = ThemeProvider();
    // إنشاء router مرة واحدة فقط
    _router = AppRouter.router(_authProvider);
    // ربط مفتاح التنقل لإشعارات الخلفية
    FcmService.navigatorKey = _router.routerDelegate.navigatorKey;
  }

  @override
  void dispose() {
    _authProvider.dispose();
    _themeProvider.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _themeProvider),
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => OrdersProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp.router(
            title: 'زول ماركت',
            debugShowCheckedModeBanner: false,
            
            // الثيم
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            
            // اللغة
            locale: const Locale('ar'),
            
            // Router (مخزن ولا يُعاد إنشاؤه)
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
