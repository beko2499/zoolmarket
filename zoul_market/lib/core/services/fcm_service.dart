import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'api_service.dart';
import '../constants/app_routes.dart';

/// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('📱 Background message: ${message.notification?.title}');
}

/// خدمة إشعارات FCM
class FcmService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Global navigator key for navigating from notification taps
  static GlobalKey<NavigatorState>? navigatorKey;

  /// Callback triggered when a data-changing notification arrives (foreground)
  static VoidCallback? onDataChanged;

  /// Android notification channel
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'zoul_notifications',
    'إشعارات زول ماركت',
    description: 'إشعارات التطبيق',
    importance: Importance.high,
    playSound: true,
  );

  /// Initialize FCM
  static Future<void> init() async {
    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request notification permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('📱 FCM permission: ${settings.authorizationStatus}');

    // Create Android notification channel
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Initialize local notifications with tap handler
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Listen to foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification tap when app was in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpen);

    // Handle notification tap when app was terminated
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      // Delay navigation to ensure app is fully loaded
      Future.delayed(const Duration(seconds: 2), () {
        _handleNotificationOpen(initialMessage);
      });
    }

    debugPrint('📱 FCM service initialized');
  }

  /// Get and save FCM token to server
  static Future<void> saveTokenToServer() async {
    try {
      final token = await _messaging.getToken();
      if (token != null && ApiService.isLoggedIn) {
        await ApiService.post('/notifications/fcm-token', body: {
          'fcmToken': token,
        });
        debugPrint('📱 FCM token saved to server');
      }

      // Listen for token refresh
      _messaging.onTokenRefresh.listen((newToken) async {
        if (ApiService.isLoggedIn) {
          await ApiService.post('/notifications/fcm-token', body: {
            'fcmToken': newToken,
          });
          debugPrint('📱 FCM token refreshed and saved');
        }
      });
    } catch (e) {
      debugPrint('⚠️ FCM token save error: $e');
    }
  }

  /// Handle foreground messages — show local notification
  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    // Pass data as payload for tap handling
    final payload = '${message.data['type'] ?? ''}|${message.data['orderId'] ?? ''}|${message.data['shipmentId'] ?? ''}|${message.data['chatId'] ?? ''}';

    _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: payload,
    );

    // Notify listeners to refresh data
    onDataChanged?.call();
  }

  /// Handle local notification tap
  static void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;

    final parts = payload.split('|');
    if (parts.length < 4) return;

    final type = parts[0];
    final orderId = parts[1];
    final shipmentId = parts[2];
    final chatId = parts[3];

    _navigateToTarget(type, orderId, shipmentId, chatId);
  }

  /// Handle FCM notification tap (background/terminated)
  static void _handleNotificationOpen(RemoteMessage message) {
    final data = message.data;
    _navigateToTarget(
      data['type'] ?? '',
      data['orderId'] ?? '',
      data['shipmentId'] ?? '',
      data['chatId'] ?? '',
    );
  }

  /// Navigate to the appropriate screen based on notification data
  static void navigateFromNotification({
    required BuildContext context,
    required String type,
    String? orderId,
    String? shipmentId,
    String? chatId,
  }) {
    switch (type) {
      case 'order_created':
      case 'order_status':
      case 'delivery_discount':
      case 'product_purchased':
      case 'courier_assigned':
      case 'amount_released':
      case 'order_cancelled':
        if (orderId != null && orderId.isNotEmpty) {
          context.push(AppRoutes.invoicePath(orderId));
        }
        break;
      case 'shipment_created':
      case 'shipment_status':
        context.go(AppRoutes.userHome);
        break;
      case 'chat_message':
      case 'price_proposal':
        if (orderId != null && orderId.isNotEmpty) {
          context.push(AppRoutes.negotiationChatPath(orderId));
        } else if (chatId != null && chatId.isNotEmpty) {
          context.push(AppRoutes.userChats);
        }
        break;
      case 'welcome':
      case 'merchant_welcome':
      case 'registration_submitted':
      case 'stock_depleted':
      case 'admin':
      default:
        // Stay on notifications screen
        break;
    }
  }

  /// Internal navigation using navigator key (for background/terminated taps)
  static void _navigateToTarget(String type, String orderId, String shipmentId, String chatId) {
    final context = navigatorKey?.currentContext;
    if (context == null) return;

    switch (type) {
      case 'order_created':
      case 'order_status':
      case 'delivery_discount':
      case 'product_purchased':
      case 'courier_assigned':
      case 'amount_released':
      case 'order_cancelled':
        if (orderId.isNotEmpty) {
          context.push(AppRoutes.invoicePath(orderId));
        }
        break;
      case 'shipment_created':
      case 'shipment_status':
        context.go(AppRoutes.userHome);
        break;
      case 'chat_message':
      case 'price_proposal':
        if (orderId.isNotEmpty) {
          context.push(AppRoutes.negotiationChatPath(orderId));
        } else {
          context.push(AppRoutes.userChats);
        }
        break;
    }
  }
}
