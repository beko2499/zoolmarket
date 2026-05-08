import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة الدردشة المباشرة مع التاجر (بدون تفاوض)
class DirectChatScreen extends StatefulWidget {
  final String merchantId;

  const DirectChatScreen({super.key, required this.merchantId});

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _pollTimer;
  List<Map<String, dynamic>> _messages = [];

  String? _chatId;
  bool _isLoading = true;

  // بيانات التاجر
  String? _merchantName;
  String? _merchantProfileImage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId == null) {
        setState(() => _isLoading = false);
        return;
      }

      // جلب بيانات التاجر
      final merchantResult = await ApiService.get('/auth/user/${widget.merchantId}');
      if (merchantResult['success'] == true && merchantResult['user'] != null) {
        final merchantData = merchantResult['user'];
        _merchantProfileImage = merchantData['profileImage'];
        _merchantName = merchantData['merchantInfo']?['storeName'] ?? merchantData['name'] ?? 'التاجر';
      }

      // إنشاء أو جلب المحادثة العادية
      final chatResult = await ApiService.post('/chats/general', body: {
        'merchantId': widget.merchantId,
      });

      if (chatResult['success'] == true && chatResult['chat'] != null) {
        _chatId = chatResult['chat']['_id'] ?? chatResult['chat']['id'];
      }

      // بدء جلب الرسائل
      if (_chatId != null) {
        await _loadMessages();
        _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _loadMessages());
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('DirectChat loadData error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMessages() async {
    if (_chatId == null) return;
    try {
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
    } catch (_) {}
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _chatId == null) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    await ApiService.post('/chats/$_chatId/messages', body: {
      'senderId': user.uid,
      'senderName': user.name ?? 'مستخدم',
      'text': _messageController.text.trim(),
      'type': 'text',
    });

    _messageController.clear();
    await _loadMessages();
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

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      final bytes = await File(picked.path).readAsBytes();
      final base64Image = base64Encode(bytes);
      final uploadResult = await ApiService.post('/upload/single', body: {
        'image': base64Image,
        'contentType': 'image/jpeg',
      });

      if (uploadResult['success'] == true && uploadResult['url'] != null) {
        await ApiService.post('/chats/$_chatId/messages', body: {
          'senderId': user.uid,
          'senderName': user.name ?? 'مستخدم',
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(body: LoadingIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            // صورة البروفايل
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: _merchantProfileImage != null && _merchantProfileImage!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: CloudinaryService.getOptimizedUrl(
                          _merchantProfileImage!,
                          width: 100,
                          height: 100,
                        ),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Icon(
                          Icons.store,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          Icons.store,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      )
                    : Icon(
                        Icons.store,
                        color: AppColors.primary,
                        size: 20,
                      ),
              ),
            ),
            const SizedBox(width: 12),

            // الاسم والحالة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _merchantName ?? 'التاجر',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'محادثة',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // الرسائل
          Expanded(
            child: _chatId == null
                ? const EmptyState(
                    icon: Icons.chat_outlined,
                    title: 'لا توجد محادثة',
                  )
                : _messages.isEmpty
                    ? const EmptyState(
                        icon: Icons.chat_bubble_outline,
                        title: 'ابدأ المحادثة',
                        subtitle: 'أرسل رسالة للتاجر',
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['senderId'] ==
                              context.read<AuthProvider>().user?.uid;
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

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe, bool isDark) {
    final text = msg['text'] ?? '';
    final msgType = msg['type'] ?? 'text';
    final imageUrl = msg['imageUrl'] ?? '';
    final senderName = msg['senderName'] ?? '';
    final timestamp = msg['createdAt'] ?? msg['timestamp'] ?? '';
    String timeStr = '';
    try {
      final dt = DateTime.parse(timestamp);
      timeStr = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {}

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe
              ? AppColors.primary
              : (isDark ? const Color(0xFF1E2D4A) : Colors.grey[100]),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe && senderName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  senderName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.grey[400] : AppColors.primary,
                  ),
                ),
              ),
            if (msgType == 'image' && imageUrl.isNotEmpty) ...[
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(imageUrl),
                      ),
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imageUrl,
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
            ] else ...[
              Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87),
                ),
              ),
            ],
            if (timeStr.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 10,
                        color: isMe
                            ? Colors.white.withOpacity(0.7)
                            : (isDark ? Colors.grey[500] : Colors.grey[500]),
                      ),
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
                            : Colors.white70,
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
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            // زر الإرسال
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.send,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 6),

            // زر الصورة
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

            // حقل الكتابة
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2D4A) : Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TextField(
                  controller: _messageController,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    hintText: 'اكتب رسالة...',
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[500] : Colors.grey[400],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
