import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';
import 'courier_negotiation_chat_screen.dart';

/// شاشة الدردشات - متصلة بالسيرفر
class CourierChatsScreen extends StatefulWidget {
  const CourierChatsScreen({super.key});

  @override
  State<CourierChatsScreen> createState() => _CourierChatsScreenState();
}

class _CourierChatsScreenState extends State<CourierChatsScreen> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _chats = [];
  bool _isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    setState(() => _isLoading = true);

    final result = await ApiService.get('/chats');
    if (result['success'] == true) {
      final allChats = result['chats'] as List? ?? [];
      _chats = [];

      final myId = context.read<AuthProvider>().userId;

      for (var chat in allChats) {
        final chatId = chat['_id'] ?? '';
        final orderId = chat['orderId'] ?? '';
        final participants = List<String>.from(chat['participants'] ?? []);
        final lastMessage = chat['lastMessage'] ?? '';
        final lastMessageTime = chat['lastMessageTime'];
        final participantsInfo = List<Map<String, dynamic>>.from(chat['participantsInfo'] ?? []);

        // جلب بيانات الطرف الآخر
        String otherName = 'العميل';
        String otherImage = '';
        for (var p in participantsInfo) {
          if (p['_id'] != myId) {
            otherName = p['name'] ?? 'العميل';
            final img = p['profileImage'] ?? '';
            if (img.isNotEmpty) {
              otherImage = img.startsWith('http') ? img : 'http://89.167.122.108:3000$img';
            }
            break;
          }
        }

        _chats.add({
          'chatId': chatId,
          'orderId': orderId,
          'participants': participants,
          'lastMessage': lastMessage,
          'lastMessageTime': lastMessageTime,
          'otherName': otherName,
          'otherImage': otherImage,
          'unreadCount': chat['unreadCount'] ?? 0,
        });
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      return '${date.day}/${date.month}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('الدردشات',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: textColor)),
              const Spacer(),
              if (_chats.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('${_chats.length}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                ),
            ],
          ).animate().fadeIn(),
          const SizedBox(height: 16),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadChats,
                    child: _chats.isEmpty
                        ? _buildEmptyState(isDark, textColor)
                        : ListView.builder(
                            itemCount: _chats.length,
                            itemBuilder: (context, i) {
                              return _buildChatCard(_chats[i], isDark,
                                      textColor, i)
                                  .animate()
                                  .fadeIn(delay: (100 + i * 80).ms)
                                  .slideX(begin: 0.05, end: 0);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatCard(
      Map<String, dynamic> chat, bool isDark, Color textColor, int index) {
    return GestureDetector(
      onTap: () async {
        // جلب بيانات الطلب للانتقال لشاشة التفاوض
        final orderId = chat['orderId'];
        final orderResult = await ApiService.get('/orders/$orderId');
        if (!mounted) return;

        Map<String, dynamic> orderData = {};
        if (orderResult['success'] == true && orderResult['order'] != null) {
          final o = orderResult['order'];
          final deliveryInfo =
              o['deliveryInfo'] as Map<String, dynamic>? ?? {};
          orderData = {
            'id': o['orderId'] ?? o['_id'] ?? '',
            '_id': o['_id'] ?? '',
            'storeName': o['merchantName'] ?? 'متجر',
            'items': (o['items'] as List?)?.length ?? 0,
            'itemsList': o['items'] ?? [],
            'deliveryFee': deliveryInfo['agreedPrice'] ??
                o['deliveryPrice'] ??
                deliveryInfo['proposedPrice'] ??
                0,
            'area': deliveryInfo['city'] ?? '',
            'merchantAddress':
                o['merchantAddress'] ?? deliveryInfo['city'] ?? '',
            'merchantProfileImage': o['merchantProfileImage'] ?? '',
            'merchantPhone': o['merchantPhone'] ?? '',
            'merchantId': o['merchantId'] ?? '',
            'customerName': o['userName'] ?? 'العميل',
            'customerArea': deliveryInfo['address'] ?? '',
            'customerPhone':
                deliveryInfo['phone'] ?? o['userPhone'] ?? '',
            'userId': o['userId'] ?? '',
            'userProfileImage': o['userProfileImage'] ?? '',
            'storeLat': deliveryInfo['merchantLatitude'] ?? 0.0,
            'storeLng': deliveryInfo['merchantLongitude'] ?? 0.0,
            'customerLat': deliveryInfo['latitude'] ?? 0.0,
            'customerLng': deliveryInfo['longitude'] ?? 0.0,
            'distance': deliveryInfo['distance'] != null
                ? '${deliveryInfo['distance']} كم'
                : 'غير محدد',
            'totalPrice': o['totalPrice'] ?? 0,
            'status': o['status'] ?? '',
          };
        } else {
          // جرب جلب كإرسالية
          final shipResult = await ApiService.get('/shipments/$orderId');
          if (!mounted) return;
          if (shipResult['success'] == true && shipResult['shipment'] != null) {
            final s = shipResult['shipment'];
            orderData = {
              '_id': s['_id'] ?? '',
              'id': s['shipmentId'] ?? '',
              'orderId': s['shipmentId'] ?? '',
              'userId': s['senderId'] ?? '',
              'storeName': s['senderName'] ?? 'المرسل',
              'customerName': s['senderName'] ?? '',
              'deliveryFee': s['agreedPrice'] ?? s['proposedPrice'] ?? 0,
              'items': 0,
              'merchantProfileImage': '',
              'status': s['status'] ?? '',
            };
          }
        }

        if (mounted && orderData.isNotEmpty) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  CourierNegotiationChatScreen(order: orderData),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color:
                    Colors.black.withOpacity(isDark ? 0.15 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ],
        ),
        child: Row(
          children: [
            // صورة المستخدم
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.2), width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: (chat['otherImage'] ?? '').isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: chat['otherImage'],
                        fit: BoxFit.cover,
                        width: 50, height: 50,
                        placeholder: (_, __) => Container(
                          color: AppColors.primary.withOpacity(0.1),
                          child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.primary.withOpacity(0.1),
                          child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                        ),
                      )
                    : Container(
                        color: AppColors.primary.withOpacity(0.1),
                        child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          chat['otherName'] ?? 'العميل',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: textColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        _formatTime(chat['lastMessageTime']),
                        style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.grey[500]
                                : Colors.grey[400]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_offer,
                                size: 10, color: AppColors.primary),
                            SizedBox(width: 3),
                            Text('تفاوض',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          chat['lastMessage']?.isNotEmpty == true
                              ? chat['lastMessage']
                              : 'ابدأ المحادثة...',
                          style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if ((chat['unreadCount'] ?? 0) > 0)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${chat['unreadCount']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.arrow_forward_ios,
                    size: 12, color: AppColors.primary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, Color textColor) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.chat_bubble_outline,
                    size: 56,
                    color: AppColors.primary.withOpacity(0.5)),
              ).animate()
                  .scale(duration: 400.ms, curve: Curves.elasticOut),
              const SizedBox(height: 20),
              Text('لا توجد محادثات',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textColor))
                  .animate()
                  .fadeIn(delay: 200.ms),
              const SizedBox(height: 8),
              Text(
                'عند فتح تفاوض مع عميل ستظهر المحادثة هنا',
                style: TextStyle(
                    fontSize: 14,
                    color:
                        isDark ? Colors.grey[400] : Colors.grey[500]),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 300.ms),
            ],
          ),
        ),
      ],
    );
  }
}
