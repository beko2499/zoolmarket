import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/providers/auth_provider.dart';
import 'order_pickup_screen.dart';
import 'shipment_pickup_screen.dart';
import '../../../core/utils/top_snackbar.dart';

/// شاشة تفاوض المندوب مع المستخدم
class CourierNegotiationChatScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const CourierNegotiationChatScreen({super.key, required this.order});

  @override
  State<CourierNegotiationChatScreen> createState() =>
      _CourierNegotiationChatScreenState();
}

class _CourierNegotiationChatScreenState
    extends State<CourierNegotiationChatScreen> {
  final _messageController = TextEditingController();
  final _priceController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _pollTimer;
  List<Map<String, dynamic>> _messages = [];
  String? _chatId;
  bool _isLoading = true;
  bool _isSending = false;

  // بيانات المستخدم (الطرف الآخر)
  String _customerName = 'العميل';
  String _customerImage = '';

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _priceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    final auth = context.read<AuthProvider>();
    final courierId = auth.userId;
    final orderId = widget.order['_id'] ?? widget.order['id'] ?? '';
    final userId = widget.order['userId'] ?? '';

    if (orderId.isEmpty) return;

    // جلب بيانات المستخدم
    if (userId.isNotEmpty) {
      final userResult = await ApiService.get('/auth/user/$userId');
      if (userResult['success'] == true && userResult['user'] != null) {
        _customerName = userResult['user']['name'] ?? 'العميل';
        _customerImage = userResult['user']['profileImage'] ?? '';
      }
    }

    // البحث عن محادثة موجودة أو إنشاء جديدة
    final chatsResult = await ApiService.get('/chats/order/$orderId');
    if (chatsResult['success'] == true) {
      final chatsList = chatsResult['chats'] as List? ?? [];
      // البحث عن محادثة التوصيل التي يشارك فيها هذا المندوب
      for (var c in chatsList) {
        final chatType = c['type'] ?? '';
        final participants = List<String>.from(c['participants'] ?? []);
        if (chatType == 'delivery' && participants.contains(courierId)) {
          _chatId = c['_id'];
          break;
        }
      }
    }

    // إنشاء محادثة جديدة إذا لم توجد
    if (_chatId == null) {
      final newChat = await ApiService.post('/chats', body: {
        'orderId': orderId,
        'participants': [courierId, userId],
        'type': 'delivery',
      });
      if (newChat['success'] == true && newChat['chat'] != null) {
        _chatId = newChat['chat']['_id'];
      }
    }

    // تحميل الرسائل وبدء الـ polling
    if (_chatId != null) {
      await _loadMessages();
      _pollTimer =
          Timer.periodic(const Duration(seconds: 3), (_) => _pollForUpdates());
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadMessages() async {
    if (_chatId == null) return;
    final result = await ApiService.get('/chats/$_chatId/messages');
    if (result['success'] == true && result['messages'] != null) {
      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(result['messages']);
        });
        _scrollToBottom();
      }
      // تعليم الرسائل كمقروءة
      await ApiService.put('/chats/$_chatId/read', body: {});
    }
  }

  /// Polling: تحقق من الردود
  Future<void> _pollForUpdates() async {
    await _loadMessages();
  }

  void _navigateToPickup({Map<String, dynamic>? orderData}) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => OrderPickupScreen(
          order: {
            ...widget.order,
            if (orderData != null) ...orderData,
          },
        ),
      ),
      (route) => route.isFirst, // يبقي فقط الشاشة الرئيسية
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController
              .animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _chatId == null) return;

    final auth = context.read<AuthProvider>();
    setState(() => _isSending = true);

    await ApiService.post('/chats/$_chatId/messages', body: {
      'senderId': auth.userId,
      'senderName': auth.userName.isNotEmpty ? auth.userName : 'المندوب',
      'text': _messageController.text.trim(),
      'type': 'text',
    });

    _messageController.clear();
    await _loadMessages();
    setState(() => _isSending = false);
  }

  Future<void> _pickAndSendImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('المعرض'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('الكاميرا'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || _chatId == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 70, maxWidth: 1024);
    if (picked == null) return;

    final auth = context.read<AuthProvider>();

    try {
      final bytes = await File(picked.path).readAsBytes();
      final base64Image = base64Encode(bytes);
      final uploadResult = await ApiService.post('/upload/single', body: {
        'image': base64Image,
        'contentType': 'image/jpeg',
      });

      if (uploadResult['success'] == true && uploadResult['url'] != null) {
        await ApiService.post('/chats/$_chatId/messages', body: {
          'senderId': auth.userId,
          'senderName': auth.userName.isNotEmpty ? auth.userName : 'المندوب',
          'text': '',
          'type': 'image',
          'imageUrl': uploadResult['url'],
        });
        await _loadMessages();
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'فشل إرسال الصورة: $e');
      }
    }
  }

  void _showPriceProposalDialog() {
    _priceController.clear();
    final deliveryFee = widget.order['deliveryFee'] ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // المقبض
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                // العنوان
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_offer,
                          color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Text('اقتراح سعر التوصيل',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87)),
                  ],
                ),

                const SizedBox(height: 16),

                // السعر الحالي
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.grey[800]
                        : AppColors.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline,
                          size: 16,
                          color:
                              isDark ? Colors.grey[400] : Colors.grey[600]),
                      const SizedBox(width: 6),
                      Text(
                          'سعر التوصيل الحالي: $deliveryFee ج.س',
                          style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? Colors.grey[300]
                                  : Colors.grey[700])),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // حقل السعر
                TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.primary),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(
                        fontSize: 28, color: Colors.grey[400]),
                    suffixText: 'ج.س',
                    suffixStyle: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                            color: AppColors.primary.withOpacity(0.3))),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 2)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                ),

                const SizedBox(height: 20),

                // زر إرسال
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _sendPriceProposal();
                    },
                    icon: const Icon(Icons.send, color: Colors.white),
                    label: const Text('إرسال العرض',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _sendPriceProposal() async {
    if (_priceController.text.isEmpty || _chatId == null) return;

    final price = double.tryParse(_priceController.text);
    if (price == null || price <= 0) return;

    final auth = context.read<AuthProvider>();

    await ApiService.post('/chats/$_chatId/messages', body: {
      'senderId': auth.userId,
      'senderName': auth.userName.isNotEmpty ? auth.userName : 'المندوب',
      'text': 'اقتراح سعر التوصيل: ${price.toStringAsFixed(0)} ج.س',
      'type': 'priceProposal',
      'priceProposal': {
        'amount': price,
        'status': 'pending',
        'expiresAt': DateTime.now()
            .add(const Duration(minutes: 10))
            .toIso8601String(),
      },
    });

    _priceController.clear();
    await _loadMessages();
  }

  /// قبول التأكيد - بدء الطلب/الإرسالية
  Future<void> _acceptConfirmation(Map<String, dynamic> msg) async {
    final auth = context.read<AuthProvider>();
    final proposal = msg['priceProposal'] as Map<String, dynamic>?;
    final price = (proposal?['amount'] ?? 0).toDouble();
    final orderId = widget.order['_id'] ?? '';
    final msgId = msg['_id'] ?? '';
    
    try {
      // تحديث حالة رسالة التأكيد إلى مقبول
      if (msgId.isNotEmpty && _chatId != null) {
        await ApiService.put('/chats/$_chatId/messages/$msgId', body: {
          'priceProposal.status': 'accepted',
        });
      }
      
      // جرب الطلب العادي أولاً
      final orderResult = await ApiService.get('/orders/$orderId');
      if (orderResult['success'] == true && orderResult['order'] != null) {
        // طلب عادي - تعيين المندوب وبدء الاستلام
        await ApiService.put('/orders/$orderId', body: {
          'courierId': auth.userId,
          'deliveryPrice': price,
          'status': 'pickup',
        });
        
        if (mounted) {
          _navigateToPickup(orderData: orderResult['order']);
        }
      } else {
        // إرسالية - تحديث السعر وقبول الإرسالية
        await ApiService.put('/shipments/$orderId/status', body: {
          'agreedPrice': price,
        });
        await ApiService.put('/shipments/$orderId/accept', body: {
          'courierId': auth.userId,
        });
        
        // جلب بيانات الإرسالية للانتقال
        final shipResult = await ApiService.get('/shipments/$orderId');
        if (mounted && shipResult['success'] == true) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => ShipmentPickupScreen(shipment: shipResult['shipment']),
            ),
            (route) => route.isFirst,
          );
        }
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  /// رفض التأكيد
  Future<void> _rejectConfirmation(Map<String, dynamic> msg) async {
    final msgId = msg['_id'] ?? '';
    final auth = context.read<AuthProvider>();
    
    try {
      if (msgId.isNotEmpty && _chatId != null) {
        await ApiService.put('/chats/$_chatId/messages/$msgId', body: {
          'priceProposal.status': 'rejected',
        });
      }
      
      // إرسال رسالة رفض
      await ApiService.post('/chats/$_chatId/messages', body: {
        'senderId': auth.userId,
        'senderName': auth.userName ?? 'المندوب',
        'text': 'تم رفض التأكيد',
        'type': 'text',
      });
      
      await _loadMessages();
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textColor, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            // صورة العميل
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.info.withOpacity(0.3), width: 2),
              ),
              child: ClipOval(
                child: _customerImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: _customerImage,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Icon(Icons.person,
                            color: AppColors.info, size: 20),
                        errorWidget: (_, __, ___) => const Icon(Icons.person,
                            color: AppColors.info, size: 20),
                      )
                    : const Icon(Icons.person,
                        color: AppColors.info, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_customerName,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: textColor),
                      overflow: TextOverflow.ellipsis),
                  const Text('تفاوض على التوصيل',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.primary)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // بطاقة الطلب المصغرة
          _buildOrderCard(isDark, textColor),

          // الرسائل
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 48,
                            color: isDark
                                ? Colors.grey[600]
                                : Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text('ابدأ التفاوض',
                            style: TextStyle(
                                fontSize: 16, color: Colors.grey[500])),
                        const SizedBox(height: 4),
                        Text(
                            'أرسل رسالة أو اقترح سعراً للتوصيل',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[400])),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final auth = context.read<AuthProvider>();
                      final msg = _messages[index];
                      final isMe = msg['senderId'] == auth.userId;
                      return _buildMessageBubble(msg, isMe, isDark);
                    },
                  ),
          ),

          // حقل الإدخال
          _buildInputArea(isDark),
        ],
      ),
    );
  }

  Widget _buildOrderCard(bool isDark, Color textColor) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          // صورة المتجر
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: (widget.order['merchantProfileImage'] ?? '').isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: widget.order['merchantProfileImage'],
                      fit: BoxFit.cover,
                      width: 48,
                      height: 48,
                      placeholder: (_, __) => const Icon(Icons.store,
                          color: AppColors.primary, size: 24),
                      errorWidget: (_, __, ___) => const Icon(Icons.store,
                          color: AppColors.primary, size: 24),
                    )
                  : const Icon(Icons.store,
                      color: AppColors.primary, size: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.order['storeName'] ?? 'متجر',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor)),
                const SizedBox(height: 2),
                Text('${widget.order['items'] ?? 0} منتج',
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.grey[400]
                            : Colors.grey[600])),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${widget.order['deliveryFee'] ?? 0} ج.س',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary),
            ),
          ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildMessageBubble(
      Map<String, dynamic> msg, bool isMe, bool isDark) {
    final isProposal = msg['type'] == 'priceProposal';
    final proposal = msg['priceProposal'] as Map<String, dynamic>?;
    final status = proposal?['status'] as String?;
    final amount = proposal?['amount'];

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isProposal
              ? (isMe
                  ? AppColors.primary.withOpacity(0.15)
                  : AppColors.info.withOpacity(0.1))
              : isMe
                  ? AppColors.primary
                  : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          border: !isMe && !isProposal
              ? Border.all(
                  color: isDark ? Colors.grey[700]! : Colors.grey[200]!)
              : null,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // اسم المرسل (للطرف الآخر فقط)
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(msg['senderName'] ?? 'العميل',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.info)),
              ),

            // نص الرسالة أو صورة
            if (msg['type'] == 'image') ...[
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(msg['imageUrl'] ?? ''),
                      ),
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    msg['imageUrl'] ?? '',
                    width: 200,
                    height: 200,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        width: 200, height: 150,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      width: 200, height: 150,
                      color: Colors.grey[300],
                      child: const Icon(Icons.broken_image, size: 40),
                    ),
                  ),
                ),
              ),
            ] else if (!isProposal) ...[
              Text(msg['text'] ?? '',
                  style: TextStyle(
                      fontSize: 14,
                      color: isMe
                          ? Colors.white
                          : (isDark ? Colors.white : Colors.black87))),
            ],

            // عرض سعر
            if (isProposal) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_offer,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('عرض سعر التوصيل',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey[300]
                              : Colors.grey[600])),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.payments,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$amount ج.س',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // حالة العرض
              if (status == 'pending')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.orange[400])),
                    const SizedBox(width: 6),
                    Text('بانتظار رد العميل...',
                        style: TextStyle(
                            fontSize: 11, color: Colors.orange[400])),
                  ],
                )
              else if (status == 'accepted')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 14, color: AppColors.success),
                    const SizedBox(width: 4),
                    const Text('تم القبول ✅',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success)),
                  ],
                )
              else if (status == 'rejected')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cancel, size: 14, color: Colors.red[400]),
                    const SizedBox(width: 4),
                    Text('تم الرفض',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.red[400])),
                  ],
                ),
            ],

            // رسالة تأكيد من المستخدم - أزرار قبول/رفض
            if (msg['type'] == 'confirmationRequest') ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified, size: 18, color: AppColors.success),
                        const SizedBox(width: 6),
                        Text('العميل وافق على سعرك!',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.success)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(proposal?['amount'] ?? 0)} ج.س',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    if (status == 'pending') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                onPressed: () => _acceptConfirmation(msg),
                                icon: const Icon(Icons.check, size: 18, color: Colors.white),
                                label: const Text('قبول', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: OutlinedButton.icon(
                                onPressed: () => _rejectConfirmation(msg),
                                icon: Icon(Icons.close, size: 18, color: Colors.red[400]),
                                label: Text('رفض', style: TextStyle(color: Colors.red[400], fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.red[300]!),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (status == 'accepted')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle, size: 14, color: AppColors.success),
                            const SizedBox(width: 4),
                            const Text('تم التأكيد ✅', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.success)),
                          ],
                        ),
                      )
                    else if (status == 'rejected')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cancel, size: 14, color: Colors.red[400]),
                            const SizedBox(width: 4),
                            Text('تم الرفض', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red[400])),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],

            // الوقت + علامات التسليم
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatMsgTime(msg['createdAt'] ?? ''),
                    style: TextStyle(
                        fontSize: 10,
                        color: isMe && !isProposal
                            ? Colors.white70
                            : Colors.grey[400]),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg['isRead'] == true
                          ? Icons.done_all
                          : msg['isDelivered'] == true
                              ? Icons.done_all
                              : Icons.done,
                      size: 14,
                      color: msg['isRead'] == true
                          ? Colors.blue[300]
                          : (isProposal ? Colors.grey : Colors.white70),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _buildInputArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -4))
        ],
      ),
      child: Row(
        children: [
          // زر اقتراح سعر
          GestureDetector(
            onTap: _showPriceProposalDialog,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.attach_money,
                  color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 8),

          // زر إرسال صورة
          GestureDetector(
            onTap: _pickAndSendImage,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.image_outlined,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // حقل النص
          Expanded(
            child: TextField(
              controller: _messageController,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'اكتب رسالة...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 10),

          // زر إرسال
          GestureDetector(
            onTap: _isSending ? null : _sendMessage,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _isSending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  String _formatMsgTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}
