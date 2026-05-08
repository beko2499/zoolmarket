/// أنواع المعاملات
enum TransactionType {
  recharge,        // شحن
  purchase,        // شراء
  sale,            // بيع (للتاجر)
  saleIncoming,    // بيع وارد محجوز (للتاجر - قبل الاستلام)
  delivery,        // توصيل (للمندوب)
  deliveryLock,    // حجز مبلغ التوصيل
  deliveryEarning, // أرباح توصيل
  withdraw,        // سحب
  refund,          // استرداد
  deduction,       // خصم (إلغاء بيع)
}

/// Helper to parse dates from JSON
DateTime _parseDate(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  if (value is Map && value['_seconds'] != null) {
    return DateTime.fromMillisecondsSinceEpoch(value['_seconds'] * 1000);
  }
  return DateTime.now();
}

/// موديل المعاملة
class WalletTransaction {
  final String id;
  final String userId;
  final TransactionType type;
  final double amount;
  final String description;
  final String? orderId;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.description,
    this.orderId,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> data) {
    return WalletTransaction(
      id: data['_id'] ?? data['id'] ?? '',
      userId: data['userId'] ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => TransactionType.purchase,
      ),
      amount: (data['amount'] ?? 0).toDouble(),
      description: data['description'] ?? '',
      orderId: data['orderId'],
      createdAt: _parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.name,
      'amount': amount,
      'description': description,
      'orderId': orderId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// هل المعاملة إيجابية (دخل)
  bool get isPositive {
    return type == TransactionType.recharge ||
        type == TransactionType.sale ||
        type == TransactionType.delivery ||
        type == TransactionType.refund;
  }
}
