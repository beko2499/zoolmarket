import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_routes.dart';
import 'shared/models/user_model.dart';
import 'features/auth/providers/auth_provider.dart';

// Auth Screens
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/auth/screens/role_selection_screen.dart';
import 'features/auth/screens/user_onboarding_screen.dart';
import 'features/auth/screens/pending_approval_screen.dart';

// User Screens
import 'features/user/screens/main/user_main_screen.dart';
import 'features/user/screens/home/user_home_screen.dart';
import 'features/user/screens/wallet/wallet_screen.dart';
import 'features/user/screens/cart/cart_screen.dart';
import 'features/user/screens/product/product_details_screen.dart';
import 'features/user/screens/checkout/checkout_screen.dart';
import 'features/user/screens/invoice/invoice_screen.dart';
import 'features/user/screens/delivery/delivery_location_screen.dart';
// import 'features/user/screens/order/order_tracking_screen.dart'; // مدمج في الفاتورة
import 'features/user/screens/search/search_screen.dart';
import 'features/user/screens/chat/negotiation_chat_screen.dart';
import 'features/user/screens/chat/direct_chat_screen.dart';
import 'features/user/screens/chats/chats_list_screen.dart';
import 'features/user/screens/profile/profile_screen.dart';
import 'features/user/screens/orders/user_orders_screen.dart';
import 'features/user/screens/invoices/invoices_list_screen.dart';
import 'features/user/screens/scanner/user_scanner_screen.dart';
import 'features/user/screens/favorites/favorites_screen.dart';
import 'features/user/screens/store/user_merchant_store_screen.dart';
import 'features/user/screens/notifications/notifications_screen.dart';

// Merchant Screens
import 'features/merchant/screens/dashboard/merchant_dashboard_screen.dart';
import 'features/merchant/screens/registration/merchant_registration_screen.dart';
import 'features/merchant/screens/product/add_product_screen.dart';
import 'features/merchant/screens/product/edit_product_screen.dart';
import 'features/merchant/screens/scanner/merchant_scanner_screen.dart';
import 'features/merchant/screens/orders/merchant_orders_screen.dart';
import 'features/merchant/screens/products/merchant_products_screen.dart';
import 'features/merchant/screens/profile/merchant_profile_screen.dart';
import 'features/merchant/screens/profile/edit_merchant_screen.dart';

/// Router التطبيق - مع دعم Guest Mode
class AppRouter {
  static GoRouter router(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: authProvider,
      redirect: (context, state) {
        final status = authProvider.status;
        final isLoading = status == AuthStatus.initial || status == AuthStatus.loading;
        final currentPath = state.matchedLocation;
        
        // صفحات المصادقة والتسجيل
        final isAuthRelatedPage = currentPath == AppRoutes.splash ||
            currentPath == AppRoutes.auth ||
            currentPath == AppRoutes.roleSelection ||
            currentPath == AppRoutes.userOnboarding ||
            currentPath == AppRoutes.pendingApproval ||
            currentPath == AppRoutes.merchantRegistration;

        // لا نحول من splash - دع splash تتحكم بالتنقل بنفسها
        if (currentPath == AppRoutes.splash) return null;

        // إذا في انتظار الموافقة (مندوب فقط)
        if (status == AuthStatus.pendingApproval) {
          if (currentPath != AppRoutes.pendingApproval) {
            return AppRoutes.pendingApproval;
          }
          return null;
        }

        // السماح للـ Guest والمستخدمين بالوصول لصفحات المصادقة والتسجيل
        // لا نعيد توجيه من صفحة auth إلا إذا طُلب ذلك صراحة
        if (currentPath == AppRoutes.auth || currentPath == AppRoutes.roleSelection) {
          // إذا مسجل دخول ويحاول الوصول لصفحة auth، نتركه يمر
          // التنقل يتم من داخل الشاشة نفسها بعد نجاح تسجيل الدخول
          return null;
        }

        // التاجر بدون إكمال التسجيل يذهب لصفحة التسجيل
        if (status == AuthStatus.authenticated && authProvider.user?.role == UserRole.merchant) {
          final storeName = authProvider.user?.merchantInfo?.storeName;
          final hasCompletedRegistration = storeName != null && storeName.isNotEmpty;
          
          if (!hasCompletedRegistration && currentPath != AppRoutes.merchantRegistration) {
            return AppRoutes.merchantRegistration;
          }
        }



        // ============================================================
        // حماية المسارات بناءً على الدور (Role-Based Access Control)
        // ============================================================
        if (status == AuthStatus.authenticated && authProvider.user != null) {
          final role = authProvider.user!.role;

          // 1. التاجر (Merchant)
          // يُمنع من دخول صفحات المستخدم (User)
          if (role == UserRole.merchant) {
            final isRejected = authProvider.user!.accountStatus == AccountStatus.rejected;
            final hasStore = authProvider.user!.merchantInfo?.storeName != null &&
                authProvider.user!.merchantInfo!.storeName.isNotEmpty;
            
            if (currentPath.startsWith('/user')) {
              // Rejected or incomplete merchants go to registration
              if (isRejected || !hasStore) {
                return AppRoutes.merchantRegistration;
              }
              return AppRoutes.merchantDashboard;
            }
          }

          // 2. المستخدم العادي (User)
          // يُمنع من دخول صفحات التاجر
          else if (role == UserRole.user) {
            if (currentPath.startsWith('/merchant')) {
              return AppRoutes.userHome;
            }
          }
        }

        return null;
      },
      routes: [
        // Splash
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),

        // Auth
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: AppRoutes.roleSelection,
          builder: (context, state) => const RoleSelectionScreen(),
        ),
        GoRoute(
          path: AppRoutes.userOnboarding,
          builder: (context, state) => const UserOnboardingScreen(),
        ),
        GoRoute(
          path: AppRoutes.pendingApproval,
          builder: (context, state) => const PendingApprovalScreen(),
        ),

        // ===== User Routes =====
        GoRoute(
          path: AppRoutes.userHome,
          builder: (context, state) => const UserMainScreen(),
        ),
        GoRoute(
          path: AppRoutes.userWallet,
          builder: (context, state) => const WalletScreen(),
        ),
        GoRoute(
          path: AppRoutes.userCart,
          builder: (context, state) => const CartScreen(),
        ),
        GoRoute(
          path: AppRoutes.userSearch,
          builder: (context, state) => const SearchScreen(),
        ),
        GoRoute(
          path: AppRoutes.userProfile,
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.userFavorites,
          builder: (context, state) => const FavoritesScreen(),
        ),
        GoRoute(
          path: AppRoutes.userNotifications,
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: AppRoutes.productDetails,
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return ProductDetailsScreen(productId: id);
          },
        ),
        GoRoute(
          path: AppRoutes.checkout,
          builder: (context, state) => const CheckoutScreen(),
        ),
        GoRoute(
          path: AppRoutes.userInvoices,
          builder: (context, state) => const InvoicesListScreen(),
        ),
        GoRoute(
          path: AppRoutes.invoice,
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return InvoiceScreen(orderId: id);
          },
        ),
        GoRoute(
          path: AppRoutes.deliveryLocation,
          builder: (context, state) {
            final orderId = state.pathParameters['orderId']!;
            return DeliveryLocationScreen(orderId: orderId);
          },
        ),
        GoRoute(
          path: AppRoutes.orderTracking,
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            // التتبع الآن مدمج في صفحة الفاتورة
            return InvoiceScreen(orderId: id);
          },
        ),
        GoRoute(
          path: AppRoutes.userChats,
          builder: (context, state) => const ChatsListScreen(),
        ),
        GoRoute(
          path: AppRoutes.negotiationChat,
          builder: (context, state) {
            final orderId = state.pathParameters['orderId']!;
            final chatType = state.uri.queryParameters['type'] ?? 'merchant';
            return NegotiationChatScreen(orderId: orderId, chatType: chatType);
          },
        ),
        GoRoute(
          path: AppRoutes.userOrders,
          builder: (context, state) => const UserOrdersScreen(),
        ),
        GoRoute(
          path: AppRoutes.userScanner,
          builder: (context, state) => const UserScannerScreen(),
        ),
        GoRoute(
          path: AppRoutes.store,
          builder: (context, state) {
            final merchantId = state.pathParameters['merchantId']!;
            return UserMerchantStoreScreen(merchantId: merchantId);
          },
        ),
        GoRoute(
          path: AppRoutes.directChat,
          builder: (context, state) {
            final merchantId = state.pathParameters['merchantId']!;
            return DirectChatScreen(merchantId: merchantId);
          },
        ),

        // ===== Merchant Routes =====
        GoRoute(
          path: AppRoutes.merchantDashboard,
          builder: (context, state) => const MerchantDashboardScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantChats,
          builder: (context, state) => const ChatsListScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantRegistration,
          builder: (context, state) => const MerchantRegistrationScreen(),
        ),
        GoRoute(
          path: AppRoutes.addProduct,
          builder: (context, state) => const AddProductScreen(),
        ),
        GoRoute(
          path: AppRoutes.editProduct,
          builder: (context, state) {
            final productId = state.pathParameters['id']!;
            return EditProductScreen(productId: productId);
          },
        ),
        GoRoute(
          path: AppRoutes.merchantScanner,
          builder: (context, state) => const MerchantScannerScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantWallet,
          builder: (context, state) => const WalletScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantOrders,
          builder: (context, state) => const MerchantOrdersScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantProducts,
          builder: (context, state) => const MerchantProductsScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantProfile,
          builder: (context, state) => const MerchantProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.editMerchant,
          builder: (context, state) => const EditMerchantScreen(),
        ),
        GoRoute(
          path: AppRoutes.merchantChat,
          builder: (context, state) {
            final orderId = state.pathParameters['orderId']!;
            return NegotiationChatScreen(orderId: orderId, chatType: 'merchant');
          },
        ),
        GoRoute(
          path: AppRoutes.merchantNotifications,
          builder: (context, state) => const NotificationsScreen(),
        ),


      ],
    );
  }
}
