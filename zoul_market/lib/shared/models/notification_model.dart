/// نموذج الإشعار
class NotificationModel {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String body;
  final NotificationData? data;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.data,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id'] ?? '',
      userId: json['userId'] ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      data: json['data'] != null ? NotificationData.fromJson(json['data']) : null,
      isRead: json['isRead'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  /// أيقونة حسب نوع الإشعار
  String get icon {
    switch (type) {
      case 'welcome':
        return '🎉';
      case 'merchant_welcome':
        return '🏪';
      case 'registration_submitted':
        return '📋';
      case 'order_created':
        return '🛒';
      case 'product_purchased':
        return '🛍️';
      case 'order_status':
        return '📦';
      case 'shipment_created':
        return '📦';
      case 'shipment_status':
        return '🚚';
      case 'delivery_discount':
        return '✅';
      case 'stock_depleted':
        return '⚠️';
      case 'courier_assigned':
        return '🚚';
      case 'amount_released':
        return '💰';
      case 'order_cancelled':
        return '❌';
      case 'wallet_recharge':
        return '💳';
      case 'chat_message':
        return '💬';
      case 'price_proposal':
        return '💰';
      case 'admin':
        return '📢';
      default:
        return '🔔';
    }
  }

  /// وقت نسبي
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

class NotificationData {
  final String? orderId;
  final String? shipmentId;
  final String? chatId;
  final double? amount;

  NotificationData({this.orderId, this.shipmentId, this.chatId, this.amount});

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      orderId: json['orderId'],
      shipmentId: json['shipmentId'],
      chatId: json['chatId'],
      amount: json['amount']?.toDouble(),
    );
  }
}
