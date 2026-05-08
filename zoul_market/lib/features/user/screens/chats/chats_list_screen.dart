import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/providers/auth_provider.dart';

/// شاشة المحادثات - تصميم متوافق مع الهوية البصرية
class ChatsListScreen extends StatefulWidget {
  final bool embedded;
  
  const ChatsListScreen({super.key, this.embedded = false});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> with AutomaticKeepAliveClientMixin {
  int _selectedTab = 0;
  final _tabs = ['التجار', 'المناديب'];
  List<Map<String, dynamic>> _merchantChats = [];
  List<Map<String, dynamic>> _courierChats = [];
  bool _isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChats();
    });
  }

  Future<void> _loadChats() async {
    setState(() => _isLoading = true);

    try {
      final result = await ApiService.get('/chats');
      if (result['success'] == true) {
        final allChats = (result['chats'] as List?) ?? [];
        final userId = context.read<AuthProvider>().user?.uid ?? '';

        _merchantChats = [];
        _courierChats = [];

        for (var chat in allChats) {
          final isCourierChat = (chat['type'] ?? '') == 'delivery';
          
          // استخراج معلومات الطرف الآخر
          String otherName = isCourierChat ? 'مندوب' : 'تاجر';
          String? profileImage;
          
          // محاولة قراءة participantsInfo (إذا كان متاحاً)
          final participantsInfo = chat['participantsInfo'] as List?;
          if (participantsInfo != null) {
            for (var p in participantsInfo) {
              if (p is Map && p['_id'] != userId) {
                otherName = p['name'] ?? otherName;
                profileImage = p['profileImage'] as String?;
                break;
              }
            }
          }

          final chatData = {
            'chat': chat,
            'otherName': otherName,
            'profileImage': profileImage,
            'orderId': chat['orderId'] ?? '',
            'merchantId': chat['merchantId'] ?? '',
            'chatType': chat['type'] ?? 'negotiation',
            'lastMessage': chat['lastMessage'] ?? '',
            'lastTime': chat['lastMessageTime'] ?? chat['updatedAt'] ?? '',
            'unreadCount': chat['unreadCount'] ?? 0,
          };

          if (isCourierChat) {
            _courierChats.add(chatData);
          } else {
            _merchantChats.add(chatData);
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading chats: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final userId = context.watch<AuthProvider>().user?.uid;

    if (userId == null) {
      return _buildGuestView(isDark);
    }

    final chats = _selectedTab == 0 ? _merchantChats : _courierChats;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // العنوان
          Text(
            'المحادثات',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 16),

          // التبويبات (كبسول)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final isActive = _selectedTab == i;
                final count = i == 0 ? _merchantChats.length : _courierChats.length;
                final tabIcon = i == 0 ? Icons.store_outlined : Icons.delivery_dining;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            tabIcon,
                            size: 16,
                            color: isActive
                                ? Colors.white
                                : (isDark ? Colors.grey[400] : Colors.grey[600]),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_tabs[i]} ($count)',
                            style: TextStyle(
                              color: isActive
                                  ? Colors.white
                                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
                              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ).animate().fadeIn(delay: 100.ms),

          const SizedBox(height: 16),

          // قائمة المحادثات
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadChats,
                    child: chats.isEmpty
                        ? _buildEmptyState(isDark)
                        : ListView.builder(
                            itemCount: chats.length,
                            itemBuilder: (context, index) {
                              return _buildChatCard(
                                chats[index],
                                index,
                                isCourier: _selectedTab == 1,
                                isDark: isDark,
                                textColor: textColor,
                              ).animate()
                                  .fadeIn(delay: (100 + index * 60).ms)
                                  .slideX(begin: 0.05, end: 0);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestView(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/empty_chat.png',
              height: 240,
              errorBuilder: (_, __, ___) => Icon(
                Icons.chat_outlined,
                size: 120,
                color: AppColors.primary.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'سجّل دخولك',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'لعرض محادثاتك مع التجار والمناديب',
              style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    final isCourier = _selectedTab == 1;
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.08),
        Center(
          child: Column(
            children: [
              Image.asset(
                'assets/images/empty_chat.png',
                height: 180,
                errorBuilder: (_, __, ___) => Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: (isCourier ? AppColors.success : AppColors.primary).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCourier ? Icons.delivery_dining : Icons.store_outlined,
                    size: 40,
                    color: isCourier ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isCourier ? 'لا توجد محادثات مع مناديب' : 'لا توجد محادثات مع تجار',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isCourier ? 'ستظهر هنا محادثاتك مع المناديب' : 'ستظهر هنا محادثاتك مع التجار',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChatCard(
    Map<String, dynamic> chatData,
    int index, {
    required bool isCourier,
    required bool isDark,
    required Color textColor,
  }) {
    final otherName = chatData['otherName'] as String;
    final profileImage = chatData['profileImage'] as String?;
    final orderId = chatData['orderId'] as String;
    final lastMessage = chatData['lastMessage'] as String;
    final lastTime = chatData['lastTime'] as String;
    final accentColor = isCourier ? AppColors.success : AppColors.primary;

    return GestureDetector(
      onTap: () {
        final chatType = chatData['chatType'] as String? ?? 'negotiation';
        if (isCourier) {
          context.push('${AppRoutes.negotiationChatPath(orderId)}?type=courier');
        } else if (chatType == 'general') {
          final merchantId = chatData['merchantId'] as String? ?? '';
          if (merchantId.isNotEmpty) {
            context.push(AppRoutes.directChatPath(merchantId));
          }
        } else {
          context.push('${AppRoutes.negotiationChatPath(orderId)}?type=merchant');
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accentColor.withOpacity(0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // صورة البروفايل
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: profileImage != null && profileImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: CloudinaryService.getOptimizedUrl(
                          profileImage,
                          width: 120,
                          height: 120,
                        ),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Icon(
                          isCourier ? Icons.delivery_dining : Icons.store,
                          color: accentColor,
                          size: 24,
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          isCourier ? Icons.delivery_dining : Icons.store,
                          color: accentColor,
                          size: 24,
                        ),
                      )
                    : Icon(
                        isCourier ? Icons.delivery_dining : Icons.store,
                        color: accentColor,
                        size: 24,
                      ),
              ),
            ),
            const SizedBox(width: 12),

            // معلومات المحادثة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // الاسم + الوقت
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          otherName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: textColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (lastTime.isNotEmpty)
                        Text(
                          _formatTime(lastTime),
                          style: TextStyle(
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // النوع + آخر رسالة
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isCourier
                                  ? Icons.local_shipping_outlined
                                  : ((chatData['chatType'] ?? '') == 'general'
                                      ? Icons.chat_bubble_outline
                                      : Icons.handshake_outlined),
                              size: 12,
                              color: accentColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isCourier
                                  ? 'توصيل'
                                  : ((chatData['chatType'] ?? '') == 'general'
                                      ? 'محادثة'
                                      : 'تفاوض'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lastMessage.isNotEmpty ? lastMessage : 'ابدأ المحادثة...',
                          style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),
            // عدد الرسائل غير المقروءة أو سهم
            if ((chatData['unreadCount'] ?? 0) > 0)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${chatData['unreadCount']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(dateTime);

      if (diff.inDays > 0) {
        return '${dateTime.day}/${dateTime.month}';
      } else if (diff.inHours > 0) {
        return 'منذ ${diff.inHours} س';
      } else if (diff.inMinutes > 0) {
        return 'منذ ${diff.inMinutes} د';
      } else {
        return 'الآن';
      }
    } catch (_) {
      return '';
    }
  }
}
