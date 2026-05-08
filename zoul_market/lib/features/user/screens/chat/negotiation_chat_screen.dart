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
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة التفاوض مع التاجر أو المندوب
class NegotiationChatScreen extends StatefulWidget {
  final String orderId;
  final String chatType; // 'merchant' أو 'courier'

  const NegotiationChatScreen({
    super.key, 
    required this.orderId,
    this.chatType = 'merchant',
  });

  @override
  State<NegotiationChatScreen> createState() => _NegotiationChatScreenState();
}

class _NegotiationChatScreenState extends State<NegotiationChatScreen> {
  final _messageController = TextEditingController();
  final _priceController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _pollTimer;
  List<Map<String, dynamic>> _messages = [];
  
  ChatModel? _chat;
  OrderModel? _order;
  bool _isLoading = true;
  bool _isShipment = false; // true إذا كانت إرسالية وليست طلب
  
  // بيانات الطرف الآخر (التاجر أو المندوب)
  String? _otherName;
  String? _otherProfileImage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _priceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      // جلب الطلب أو الإرسالية
      final orderResult = await ApiService.get('/orders/${widget.orderId}');
      if (orderResult['success'] == true && orderResult['order'] != null) {
        _order = OrderModel.fromJson(orderResult['order']);
      } else {
        // جرب جلب كإرسالية
        final shipResult = await ApiService.get('/shipments/${widget.orderId}');
        if (shipResult['success'] == true && shipResult['shipment'] != null) {
          _isShipment = true;
        }
      }

      // جلب المحادثة بناءً على النوع
      final userId = context.read<AuthProvider>().user?.uid;
      
      final chatsResult = await ApiService.get('/chats/order/${widget.orderId}');
      if (chatsResult['success'] == true && chatsResult['chats'] != null) {
        final chatsList = chatsResult['chats'] as List;
        
        if (widget.chatType == 'courier') {
          final courierChat = chatsList.where((c) => (c['type'] ?? '') == 'delivery').toList();
          if (courierChat.isNotEmpty) {
            _chat = ChatModel.fromJson(courierChat.first);
          }
        } else {
          final merchantChats = chatsList.where((c) => (c['type'] ?? '') != 'delivery').toList();
          if (merchantChats.isNotEmpty) {
            _chat = ChatModel.fromJson(merchantChats.first);
          } else if (_order != null && userId != null) {
            // إنشاء محادثة جديدة مع التاجر
            final newChatResult = await ApiService.post('/chats', body: {
              'orderId': widget.orderId,
              'participants': [userId, _order!.merchantId],
              'type': 'negotiation',
            });
            if (newChatResult['success'] == true && newChatResult['chat'] != null) {
              _chat = ChatModel.fromJson(newChatResult['chat']);
            }
          }
        }
      }

      // جلب بيانات الطرف الآخر
      if (_chat != null && userId != null) {
        final otherParticipantId = _chat!.participants.firstWhere(
          (id) => id != userId,
          orElse: () => _order?.merchantId ?? '',
        );
        
        if (otherParticipantId.isNotEmpty) {
          final otherResult = await ApiService.get('/auth/user/$otherParticipantId');
          if (otherResult['success'] == true && otherResult['user'] != null) {
            final userData = otherResult['user'];
            _otherProfileImage = userData['profileImage'];
            if (widget.chatType == 'courier') {
              _otherName = userData['name'] ?? 'المندوب';
            } else {
              _otherName = userData['merchantInfo']?['storeName'] ?? userData['name'] ?? 'التاجر';
            }
          }
        }
      } else if (_order != null) {
        final merchantResult = await ApiService.get('/auth/user/${_order!.merchantId}');
        if (merchantResult['success'] == true && merchantResult['user'] != null) {
          final merchantData = merchantResult['user'];
          _otherProfileImage = merchantData['profileImage'];
          _otherName = merchantData['merchantInfo']?['storeName'] ?? merchantData['name'] ?? 'التاجر';
        }
      }

      // بدء جلب الرسائل دورياً
      if (_chat != null) {
        await _loadMessages();
        _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _loadMessages());
      }

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMessages() async {
    if (_chat == null) return;
    try {
      final result = await ApiService.get('/chats/${_chat!.id}/messages');
      if (result['success'] == true && result['messages'] != null) {
        if (mounted) {
          setState(() {
            _messages = List<Map<String, dynamic>>.from(result['messages']);
          });
        }
        // تعليم الرسائل كمقروءة وموصلة
        await ApiService.put('/chats/${_chat!.id}/read', body: {});
      }
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _chat == null) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    await ApiService.post('/chats/${_chat!.id}/messages', body: {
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
    if (source == null || _chat == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 70, maxWidth: 1024);
    if (picked == null) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      // رفع الصورة بصيغة Base64
      final bytes = await File(picked.path).readAsBytes();
      final base64Image = base64Encode(bytes);
      final uploadResult = await ApiService.post('/upload/single', body: {
        'image': base64Image,
        'contentType': 'image/jpeg',
      });

      if (uploadResult['success'] == true && uploadResult['url'] != null) {
        await ApiService.post('/chats/${_chat!.id}/messages', body: {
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

  void _showPriceProposalDialog() {
    final user = context.read<AuthProvider>().user;
    final isMerchant = user?.role == UserRole.merchant;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isMerchant ? 'اقتراح سعر جديد' : 'اقتراح سعر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_order != null)
              Text('السعر الحالي: ${_order!.totalPrice.toStringAsFixed(0)} ج.س'),
            const SizedBox(height: 16),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'السعر المقترح',
                suffixText: 'ج.س',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              _sendPriceProposal();
              Navigator.pop(context);
            },
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendPriceProposal() async {
    if (_priceController.text.isEmpty || _chat == null) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final price = double.tryParse(_priceController.text);
    if (price == null) return;

    await ApiService.post('/chats/${_chat!.id}/messages', body: {
      'senderId': user.uid,
      'senderName': user.name ?? 'مستخدم',
      'text': 'اقتراح سعر: ${price.toStringAsFixed(0)} ج.س',
      'type': 'priceProposal',
      'priceProposal': {
        'amount': price,
        'status': 'pending',
        'expiresAt': DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
      },
    });

    _priceController.clear();
    await _loadMessages();
  }

  Future<void> _respondToProposal(String messageId, bool accept) async {
    if (_chat == null || (!_isShipment && _order == null)) return;

    await ApiService.put('/chats/${_chat!.id}/messages/$messageId', body: {
      'priceProposal.status': accept ? 'accepted' : 'rejected',
    });

    if (accept) {
      final msg = _messages.firstWhere((m) => m['_id'] == messageId, orElse: () => {});
      final proposal = msg['priceProposal'];
      if (proposal != null) {
        final negotiatedPrice = (proposal['amount'] as num).toDouble();

        // التحقق من رصيد المحفظة قبل القبول
        final walletProvider = context.read<WalletProvider>();
        if (walletProvider.availableBalance < negotiatedPrice) {
          // رفض العرض تلقائياً لعدم كفاية الرصيد
          await ApiService.put('/chats/${_chat!.id}/messages/$messageId', body: {
            'priceProposal.status': 'rejected',
          });
          if (mounted) {
            TopSnackBar.error(context, 'رصيدك غير كافي. المطلوب: ${negotiatedPrice.toStringAsFixed(0)} ج.س، المتاح: ${walletProvider.availableBalance.toStringAsFixed(0)} ج.س');
          }
          await _loadMessages();
          return;
        }

        if (_isShipment) {
          // تحديث سعر الإرسالية
          await ApiService.put('/shipments/${widget.orderId}/status', body: {
            'status': 'pending',
            'agreedPrice': negotiatedPrice,
          });
        } else if (_order != null) {
          await ApiService.put('/orders/${_order!.id}', body: {
            'negotiatedPrice': negotiatedPrice,
          });
          _order = _order!.copyWith(negotiatedPrice: negotiatedPrice);
          if (mounted) {
            _showPaymentConfirmation(negotiatedPrice);
          }
        }
      }
    }
    await _loadMessages();
  }

  void _showPaymentConfirmation(double negotiatedPrice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // أيقونة النجاح
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 40,
                color: AppColors.success,
              ),
            ),
            
            const SizedBox(height: 16),
            
            const Text(
              'تم قبول السعر!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // تفاصيل الطلب
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildConfirmationRow('رقم الطلب', _order!.oderId),
                  const Divider(),
                  _buildConfirmationRow('عدد المنتجات', '${_order!.items.length} منتج'),
                  const Divider(),
                  _buildConfirmationRow(
                    'السعر الأصلي',
                    '${_order!.totalPrice.toStringAsFixed(0)} ج.س',
                    isStrikethrough: true,
                  ),
                  const Divider(),
                  _buildConfirmationRow(
                    'السعر بعد التفاوض',
                    '${negotiatedPrice.toStringAsFixed(0)} ج.س',
                    isHighlighted: true,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // زر تأكيد الشراء
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _proceedToPayment();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'تأكيد الشراء بـ ${negotiatedPrice.toStringAsFixed(0)} ج.س',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            // زر إلغاء
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('العودة للمحادثة'),
            ),
            
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmationRow(String label, String value, {bool isStrikethrough = false, bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              fontSize: isHighlighted ? 18 : 14,
              color: isHighlighted ? AppColors.success : (isStrikethrough ? Colors.grey : Colors.black),
              decoration: isStrikethrough ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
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
                child: _otherProfileImage != null && _otherProfileImage!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: CloudinaryService.getOptimizedUrl(
                          _otherProfileImage!,
                          width: 100,
                          height: 100,
                        ),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Icon(
                          widget.chatType == 'courier' ? Icons.delivery_dining : Icons.store,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          widget.chatType == 'courier' ? Icons.delivery_dining : Icons.store,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      )
                    : Icon(
                        widget.chatType == 'courier' ? Icons.delivery_dining : Icons.store,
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
                    _otherName ?? (widget.chatType == 'courier' ? 'المندوب' : 'التاجر'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.chatType == 'courier' ? 'تفاوض على التوصيل' : 'تفاوض على السعر',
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
          // بطاقة الطلب المصغرة
          if (_order != null) _buildOrderCard(),

          // الرسائل
          Expanded(
            child: _chat == null
                ? const EmptyState(
                    icon: Icons.chat_outlined,
                    title: 'لا توجد محادثة',
                  )
                : Builder(
                    builder: (context) {
                      if (_messages.isEmpty) {
                        return const EmptyState(
                          icon: Icons.chat_bubble_outline,
                          title: 'ابدأ المحادثة',
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['senderId'] == 
                              context.read<AuthProvider>().user?.uid;
                          
                          if (widget.chatType == 'courier') {
                            return _buildCourierMessageBubble(msg, isMe);
                          }
                          
                          return _buildMessageBubble(
                            msg['_id'] ?? '',
                            msg,
                            isMe,
                          );
                        },
                      );
                    },
                  ),
          ),

          // حقل الإدخال
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildOrderCard() {
    final firstItem = _order!.items.isNotEmpty ? _order!.items.first : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2D4A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // صورة المنتج
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: firstItem != null && firstItem.productImage.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: CloudinaryService.getOptimizedUrl(
                            firstItem.productImage,
                            width: 200,
                            height: 200,
                          ),
                          width: 65,
                          height: 65,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 65, height: 65,
                            color: AppColors.primary.withOpacity(0.1),
                            child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: 65, height: 65,
                            color: AppColors.primary.withOpacity(0.1),
                            child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary),
                          ),
                        )
                      : Container(
                          width: 65, height: 65,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 30),
                        ),
                ),
                const SizedBox(width: 12),
                
                // تفاصيل المنتج
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // اسم المنتج
                      Text(
                        firstItem?.productName ?? 'منتج',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // عدد المنتجات
                      if (_order!.items.length > 1)
                        Text(
                          '+${_order!.items.length - 1} منتجات أخرى',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      const SizedBox(height: 6),
                      // السعر
                      Row(
                        children: [
                          if (_order!.negotiatedPrice != null) ...[
                            Text(
                              '${_order!.negotiatedPrice!.toStringAsFixed(0)} ج.س',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${_order!.totalPrice.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[500],
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ] else
                            Text(
                              '${_order!.totalPrice.toStringAsFixed(0)} ج.س',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // حالة الطلب
                _buildStatusBadge(),
              ],
            ),
          ),
          
          // زر الشراء بعد التفاوض
          if (_order!.negotiatedPrice != null && _order!.status == OrderStatus.pending)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _proceedToPayment(),
                  icon: const Icon(Icons.shopping_cart_checkout, size: 20),
                  label: Text('شراء بـ ${_order!.negotiatedPrice!.toStringAsFixed(0)} ج.س'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          
          // رسالة تأكيد الدفع
          if (_order!.status == OrderStatus.paid)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: AppColors.success, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'تم الدفع بنجاح',
                      style: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildStatusBadge() {
    Color bgColor;
    Color textColor;
    String label;
    
    switch (_order!.status) {
      case OrderStatus.pending:
        bgColor = Colors.orange.withOpacity(0.1);
        textColor = Colors.orange;
        label = 'بانتظار الدفع';
        break;
      case OrderStatus.paid:
        bgColor = AppColors.success.withOpacity(0.1);
        textColor = AppColors.success;
        label = 'مدفوع';
        break;
      case OrderStatus.delivered:
        bgColor = Colors.blue.withOpacity(0.1);
        textColor = Colors.blue;
        label = 'تم التسليم';
        break;
      default:
        bgColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
        label = 'جاري المعالجة';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> _proceedToPayment() async {
    if (_order == null) return;
    
    final walletProvider = context.read<WalletProvider>();
    final ordersProvider = context.read<OrdersProvider>();
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.user;
    
    if (user == null) return;
    
    final paymentAmount = _order!.negotiatedPrice ?? _order!.finalPrice;
    
    // التحقق من الرصيد
    if (walletProvider.availableBalance < paymentAmount) {
      TopSnackBar.error(context, 'رصيدك غير كاف. المطلوب: ${paymentAmount.toStringAsFixed(0)} ج.س');
      return;
    }
    
    // تأكيد الدفع
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الدفع'),
        content: Text('سيتم خصم ${paymentAmount.toStringAsFixed(0)} ج.س من محفظتك'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد الدفع'),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
    
    try {
      // خصم المبلغ
      final deducted = await walletProvider.deductBalance(
        userId: user.uid,
        amount: paymentAmount,
        description: 'شراء (تفاوض) - طلب ${_order!.oderId}',
        orderId: _order!.id,
      );
      
      if (!deducted) {
        throw Exception('فشل خصم المبلغ');
      }
      
      // إضافة المبلغ للتاجر كرصيد محجوز
      await walletProvider.addLockedBalance(
        userId: _order!.merchantId,
        amount: paymentAmount,
        description: 'بيع (تفاوض) - طلب ${_order!.oderId}',
        orderId: _order!.id,
      );
      
      // تحديث حالة الطلب إلى مدفوع
      await ordersProvider.updateOrderStatus(_order!.id, OrderStatus.paid);
      
      // الانتقال للفاتورة
      if (mounted) {
        context.go(AppRoutes.invoicePath(_order!.id));
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'حدث خطأ: $e');
      }
    }
  }

  Widget _buildMessageBubble(String messageId, Map<String, dynamic> msg, bool isMe) {
    final isProposal = msg['type'] == 'priceProposal';
    final proposal = msg['priceProposal'] as Map<String, dynamic>?;
    final status = proposal?['status'] as String?;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isProposal
              ? AppColors.primary.withOpacity(0.1)
              : isMe
                  ? AppColors.primary
                  : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  msg['senderName'] ?? '',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            if (msg['type'] == 'image') ...[
              // عرض الصورة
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
            ] else ...[
              Text(
                msg['text'] ?? '',
                style: TextStyle(
                  color: isMe && !isProposal ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
            if (isProposal && status == 'pending' && !isMe) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _respondToProposal(messageId, true),
                    child: const Text(AppStrings.accept),
                  ),
                  TextButton(
                    onPressed: () => _respondToProposal(messageId, false),
                    child: Text(
                      AppStrings.reject,
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
            if (isProposal && status != null && status != 'pending')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  status == 'accepted' ? '✓ تم القبول' : '✗ تم الرفض',
                  style: TextStyle(
                    fontSize: 10,
                    color: status == 'accepted' 
                        ? AppColors.success 
                        : AppColors.error,
                  ),
                ),
              ),
            // علامات التسليم للمرسل
            if (isMe) ...[
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.bottomRight,
                child: Icon(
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
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// بناء فقاعة رسالة المندوب
  Widget _buildCourierMessageBubble(Map<String, dynamic> msg, bool isMe) {
    final isProposal = msg['type'] == 'priceProposal';
    final isConfirmation = msg['type'] == 'confirmationRequest';
    final proposal = msg['priceProposal'] as Map<String, dynamic>?;
    final status = proposal?['status'] as String?;
    final messageId = msg['_id'] ?? '';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: (isProposal || isConfirmation)
              ? AppColors.primary.withOpacity(0.1)
              : isMe
                  ? AppColors.primary
                  : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.delivery_dining, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      msg['senderName'] ?? 'المندوب',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              msg['text'] ?? msg['message'] ?? '',
              style: TextStyle(
                color: isMe && !isProposal && !isConfirmation ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (isProposal && status == 'pending' && !isMe) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _acceptCourierProposal(proposal?['amount']),
                    child: const Text('قبول'),
                  ),
                  TextButton(
                    onPressed: () => _rejectCourierProposal(),
                    child: Text(
                      'رفض',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
            if (isProposal && status != null && status != 'pending')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  status == 'accepted' ? '✓ تم القبول' : '✗ تم الرفض',
                  style: TextStyle(
                    fontSize: 10,
                    color: status == 'accepted' 
                        ? AppColors.success 
                        : AppColors.error,
                  ),
                ),
              ),
            // رسالة التأكيد المرسلة للمندوب - عرض الحالة
            if (isConfirmation) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: status == 'accepted' 
                      ? AppColors.success.withOpacity(0.1) 
                      : status == 'rejected' 
                          ? AppColors.error.withOpacity(0.1) 
                          : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      status == 'accepted' ? Icons.check_circle 
                          : status == 'rejected' ? Icons.cancel 
                          : Icons.access_time,
                      size: 14,
                      color: status == 'accepted' ? AppColors.success 
                          : status == 'rejected' ? AppColors.error 
                          : Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      status == 'accepted' ? 'المندوب أكد الطلب ✅' 
                          : status == 'rejected' ? 'المندوب رفض ❌' 
                          : 'بانتظار تأكيد المندوب...',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: status == 'accepted' ? AppColors.success 
                            : status == 'rejected' ? AppColors.error 
                            : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _acceptCourierProposal(dynamic proposedPrice) async {
    if (_chat == null) return;
    
    final price = (proposedPrice is num) ? proposedPrice.toDouble() : 0.0;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    
    // التحقق من رصيد المحفظة قبل القبول
    final walletProvider = context.read<WalletProvider>();
    if (walletProvider.availableBalance < price) {
      if (mounted) {
                TopSnackBar.error(context, 'رصيدك غير كافي لقبول عرض التوصيل. المطلوب: ${price.toStringAsFixed(0)} ج.س، المتاح: ${walletProvider.availableBalance.toStringAsFixed(0)} ج.س');
      }
      return;
    }
    
    // تأكيد القبول
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد قبول العرض'),
        content: Text('هل توافق على سعر التوصيل ${price.toStringAsFixed(0)} ج.س؟\nسيتم إرسال تأكيد للمندوب للموافقة النهائية.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('قبول'),
          ),
        ],
      ),
    );
    
    if (confirm != true || !mounted) return;
    
    try {
      // تحديث حالة رسالة العرض إلى مقبول
      final proposalMsg = _messages.lastWhere(
        (m) => m['type'] == 'priceProposal',
        orElse: () => <String, dynamic>{},
      );
      if (proposalMsg.isNotEmpty && proposalMsg['_id'] != null) {
        await ApiService.put('/chats/${_chat!.id}/messages/${proposalMsg['_id']}', body: {
          'priceProposal.status': 'accepted',
        });
      }
      
      // إرسال رسالة تأكيد للمندوب بدلاً من بدء الطلب مباشرة
      await ApiService.post('/chats/${_chat!.id}/messages', body: {
        'senderId': user.uid,
        'senderName': user.name ?? 'مستخدم',
        'text': 'تم الموافقة على سعرك ${price.toStringAsFixed(0)} ج.س - بانتظار تأكيدك',
        'type': 'confirmationRequest',
        'priceProposal': {
          'amount': price,
          'status': 'pending',
        },
      });
      
      if (mounted) {
                TopSnackBar.success(context, 'تم قبول العرض! بانتظار تأكيد المندوب...');
        await _loadMessages();
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  Future<void> _rejectCourierProposal() async {
    if (_chat == null) return;
    
    try {
      // البحث عن آخر رسالة عرض سعر وتحديث حالتها
      final proposalMsg = _messages.lastWhere(
        (m) => m['type'] == 'priceProposal',
        orElse: () => <String, dynamic>{},
      );
      if (proposalMsg.isNotEmpty && proposalMsg['_id'] != null) {
        await ApiService.put('/chats/${_chat!.id}/messages/${proposalMsg['_id']}', body: {
          'priceProposal.status': 'rejected',
        });
      }
      
      if (mounted) {
        TopSnackBar.error(context, 'تم رفض العرض. يمكنك انتظار عروض أخرى');
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  Widget _buildInputArea() {
    final user = context.read<AuthProvider>().user;
    final isMerchant = user?.role == UserRole.merchant;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // زر اقتراح السعر (للتاجر فقط)
          if (isMerchant)
            IconButton(
              onPressed: _showPriceProposalDialog,
              icon: const Icon(Icons.attach_money),
              color: AppColors.primary,
            ),

          // زر إرسال صورة
          IconButton(
            onPressed: _pickAndSendImage,
            icon: const Icon(Icons.image_outlined),
            color: AppColors.primary,
          ),

          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: AppStrings.typeMessage,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),

          const SizedBox(width: 8),

          IconButton(
            onPressed: _sendMessage,
            icon: const Icon(Icons.send),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
