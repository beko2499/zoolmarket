/// أنواع الرسائل
enum MessageType {
  text,
  priceProposal,
  system,
}

/// حالة اقتراح السعر
enum ProposalStatus {
  pending,
  accepted,
  rejected,
  expired,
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

DateTime? _parseDateNullable(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is Map && value['_seconds'] != null) {
    return DateTime.fromMillisecondsSinceEpoch(value['_seconds'] * 1000);
  }
  return null;
}

/// موديل المحادثة
class ChatModel {
  final String id;
  final String orderId;
  final String merchantId;
  final List<String> participants;
  final String type;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final DateTime createdAt;
  final int unreadCount;

  ChatModel({
    required this.id,
    required this.orderId,
    this.merchantId = '',
    required this.participants,
    required this.type,
    this.lastMessage,
    this.lastMessageTime,
    required this.createdAt,
    this.unreadCount = 0,
  });

  factory ChatModel.fromJson(Map<String, dynamic> data) {
    return ChatModel(
      id: data['_id'] ?? data['id'] ?? '',
      orderId: data['orderId'] ?? '',
      merchantId: data['merchantId'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      type: data['type'] ?? 'negotiation',
      lastMessage: data['lastMessage'],
      lastMessageTime: _parseDateNullable(data['lastMessageTime']),
      createdAt: _parseDate(data['createdAt']),
      unreadCount: data['unreadCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'participants': participants,
      'type': type,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

/// موديل الرسالة
class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final MessageType type;
  final PriceProposal? priceProposal;
  final DateTime timestamp;
  final bool isRead;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.type,
    this.priceProposal,
    required this.timestamp,
    this.isRead = false,
  });

  factory MessageModel.fromJson(Map<String, dynamic> data) {
    return MessageModel(
      id: data['_id'] ?? data['id'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      text: data['text'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MessageType.text,
      ),
      priceProposal: data['priceProposal'] != null
          ? PriceProposal.fromMap(data['priceProposal'])
          : null,
      timestamp: _parseDate(data['timestamp'] ?? data['createdAt']),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'type': type.name,
      'priceProposal': priceProposal?.toMap(),
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
    };
  }
}

/// اقتراح السعر
class PriceProposal {
  final double amount;
  final ProposalStatus status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  PriceProposal({
    required this.amount,
    required this.status,
    required this.createdAt,
    this.expiresAt,
  });

  factory PriceProposal.fromMap(Map<String, dynamic> map) {
    return PriceProposal(
      amount: (map['amount'] ?? 0).toDouble(),
      status: ProposalStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ProposalStatus.pending,
      ),
      createdAt: _parseDate(map['createdAt']),
      expiresAt: _parseDateNullable(map['expiresAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }
}
