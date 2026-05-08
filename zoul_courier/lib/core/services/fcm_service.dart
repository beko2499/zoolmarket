import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'api_service.dart';
import '../../features/home/screens/order_details_screen.dart';
import '../../features/home/screens/shipment_details_screen.dart';
import '../../features/home/screens/courier_negotiation_chat_screen.dart';

/// Background message handler (must be top-level)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// خدمة إشعارات Firebase للمندوب
class FcmService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static GlobalKey<NavigatorState>? navigatorKey;

  /// Callback triggered when a data-changing notification arrives (foreground)
  static VoidCallback? onDataChanged;

  /// تهيئة FCM
  static Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request permission
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Create notification channels
    const AndroidNotificationChannel defaultChannel = AndroidNotificationChannel(
      'courier_notifications',
      'إشعارات المندوب',
      description: 'إشعارات عامة لتطبيق المندوب',
      importance: Importance.high,
    );

    final AndroidNotificationChannel urgentChannel = AndroidNotificationChannel(
      'courier_urgent_v3',
      'طلبات جديدة عاجلة',
      description: 'إشعارات الطلبات الجديدة بصوت تنبيه مميز',
      importance: Importance.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('urgent_alarm'),
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500, 200, 500]),
      enableLights: true,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(defaultChannel);
      await androidPlugin.createNotificationChannel(urgentChannel);
    }

    // Initialize local notifications
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (details) {
        // Handle tap on local notification
        if (details.payload != null) {
          final data = jsonDecode(details.payload!);
          final type = data['type'] ?? '';
          final orderId = data['orderId'] ?? '';
          final shipmentId = data['shipmentId'] ?? '';
          final chatId = data['chatId'] ?? '';
          _navigateToTarget(type, orderId, shipmentId, chatId);
        }
      },
    );

    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification == null) return;

      final data = message.data;
      final type = data['type'] ?? '';

      // Use urgent channel for new orders/shipments
      final isUrgent = type == 'new_order_available' || type == 'new_shipment_available';

      _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        notification.title ?? '',
        notification.body ?? '',
        NotificationDetails(
          android: AndroidNotificationDetails(
            isUrgent ? 'courier_urgent_v3' : 'courier_notifications',
            isUrgent ? 'طلبات جديدة عاجلة' : 'إشعارات المندوب',
            importance: isUrgent ? Importance.max : Importance.high,
            priority: isUrgent ? Priority.max : Priority.high,
            playSound: true,
            sound: isUrgent ? const RawResourceAndroidNotificationSound('urgent_alarm') : null,
            enableVibration: true,
            vibrationPattern: isUrgent ? Int64List.fromList([0, 500, 200, 500, 200, 500, 200, 500]) : null,
            icon: '@mipmap/ic_launcher',
            fullScreenIntent: isUrgent,
            additionalFlags: isUrgent ? Int32List.fromList([4]) : null, // FLAG_INSISTENT = 4
          ),
        ),
        payload: jsonEncode(data),
      );

      // Notify listeners to refresh data
      onDataChanged?.call();
    });

    // Background tap
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final data = message.data;
      _navigateToTarget(
        data['type'] ?? '',
        data['orderId'] ?? '',
        data['shipmentId'] ?? '',
        data['chatId'] ?? '',
      );
    });

    // Check if app opened from terminated state via notification
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      Future.delayed(const Duration(seconds: 2), () {
        final data = initialMessage.data;
        _navigateToTarget(
          data['type'] ?? '',
          data['orderId'] ?? '',
          data['shipmentId'] ?? '',
          data['chatId'] ?? '',
        );
      });
    }
  }

  /// Save FCM token to server
  static Future<void> saveTokenToServer() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      debugPrint('🔑 FCM Token: ${token?.substring(0, 20)}...');
      if (token != null) {
        final result = await ApiService.post('/notifications/fcm-token', body: {'fcmToken': token});
        debugPrint('📱 FCM token save result: $result');
      } else {
        debugPrint('⚠️ FCM token is null');
      }

      // Listen for token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        debugPrint('🔄 FCM token refreshed');
        ApiService.post('/notifications/fcm-token', body: {'fcmToken': newToken});
      });
    } catch (e) {
      debugPrint('❌ FCM token save failed: $e');
    }
  }

  /// Navigate from notification tap (in-app)
  static void navigateFromNotification({
    required BuildContext context,
    required String type,
    String? orderId,
    String? shipmentId,
    String? chatId,
  }) {
    _openTarget(context, type, orderId ?? '', shipmentId ?? '', chatId ?? '');
  }

  /// Internal navigation (background/terminated taps)
  static void _navigateToTarget(String type, String orderId, String shipmentId, String chatId) {
    final context = navigatorKey?.currentContext;
    if (context == null) return;
    _openTarget(context, type, orderId, shipmentId, chatId);
  }

  /// Fetch data and open the target screen
  static Future<void> _openTarget(BuildContext context, String type, String orderId, String shipmentId, String chatId) async {
    try {
      // Order-related notifications
      if (orderId.isNotEmpty && [
        'order_created', 'order_status', 'product_purchased', 'courier_assigned',
        'amount_released', 'order_cancelled', 'delivery_discount', 'new_order_available',
      ].contains(type)) {
        final res = await ApiService.get('/orders/$orderId');
        if (res['success'] == true && res['order'] != null) {
          final o = Map<String, dynamic>.from(res['order']);
          final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
          final items = o['items'] as List? ?? [];
          final mapped = {
            'id': o['orderId'] ?? o['_id'] ?? '',
            '_id': o['_id'] ?? '',
            'storeName': o['merchantName'] ?? 'متجر',
            'items': items.length,
            'itemsList': items,
            'distance': deliveryInfo['distance'] != null ? '${deliveryInfo['distance']} كم' : 'غير محدد',
            'area': deliveryInfo['city'] ?? '',
            'merchantAddress': o['merchantAddress'] ?? deliveryInfo['city'] ?? '',
            'deliveryFee': deliveryInfo['agreedPrice'] ?? o['deliveryPrice'] ?? deliveryInfo['proposedPrice'] ?? 0,
            'status': o['status'] ?? '',
            'storeLat': deliveryInfo['merchantLatitude'] ?? 0.0,
            'storeLng': deliveryInfo['merchantLongitude'] ?? 0.0,
            'customerLat': deliveryInfo['latitude'] ?? 0.0,
            'customerLng': deliveryInfo['longitude'] ?? 0.0,
            'customerName': o['userName'] ?? 'العميل',
            'customerArea': deliveryInfo['address'] ?? '',
            'customerPhone': deliveryInfo['phone'] ?? o['userPhone'] ?? '',
            'totalPrice': o['totalPrice'] ?? 0,
            'merchantId': o['merchantId'] ?? '',
            'merchantPhone': o['merchantPhone'] ?? '',
            'merchantProfileImage': o['merchantProfileImage'] ?? '',
            'userId': o['userId'] ?? '',
            'userProfileImage': o['userProfileImage'] ?? '',
          };
          if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => OrderDetailsScreen(order: mapped)),
            );
          }
          return;
        }
      }

      // Shipment-related notifications
      if (shipmentId.isNotEmpty && [
        'shipment_created', 'shipment_status', 'new_shipment_available',
      ].contains(type)) {
        final res = await ApiService.get('/shipments/$shipmentId');
        if (res['success'] == true && res['shipment'] != null) {
          if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CourierShipmentDetailsScreen(shipment: Map<String, dynamic>.from(res['shipment']))),
            );
          }
          return;
        }
      }

      // Chat-related notifications
      if ((type == 'chat_message' || type == 'price_proposal') && orderId.isNotEmpty) {
        final res = await ApiService.get('/orders/$orderId');
        if (res['success'] == true && res['order'] != null) {
          final o = Map<String, dynamic>.from(res['order']);
          final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
          final items = o['items'] as List? ?? [];
          final mapped = {
            'id': o['orderId'] ?? o['_id'] ?? '',
            '_id': o['_id'] ?? '',
            'storeName': o['merchantName'] ?? 'متجر',
            'items': items.length,
            'itemsList': items,
            'deliveryFee': deliveryInfo['agreedPrice'] ?? o['deliveryPrice'] ?? deliveryInfo['proposedPrice'] ?? 0,
            'status': o['status'] ?? '',
            'customerName': o['userName'] ?? 'العميل',
            'customerPhone': deliveryInfo['phone'] ?? o['userPhone'] ?? '',
            'merchantId': o['merchantId'] ?? '',
            'merchantPhone': o['merchantPhone'] ?? '',
            'merchantProfileImage': o['merchantProfileImage'] ?? '',
            'userId': o['userId'] ?? '',
            'userProfileImage': o['userProfileImage'] ?? '',
          };
          if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CourierNegotiationChatScreen(order: mapped)),
            );
          }
          return;
        }
      }

      // Fallback: go home
      if (context.mounted) context.go('/home');
    } catch (e) {
      debugPrint('Navigation error: $e');
      if (context.mounted) context.go('/home');
    }
  }
}
