import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../user/screens/chat/direct_chat_screen.dart';

/// شاشة محادثات التاجر - محادثات مع المستخدمين فقط
class MerchantChatsScreen extends StatefulWidget {
  final bool embedded;
  
  const MerchantChatsScreen({super.key, this.embedded = false});

  @override
  State<MerchantChatsScreen> createState() => _MerchantChatsScreenState();
}

class _MerchantChatsScreenState extends State<MerchantChatsScreen> 
    with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>>? _chatsList;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final merchantId = context.watch<AuthProvider>().user?.uid;

    if (merchantId == null) {
      return _buildLoginRequired(isDark);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF9FAFB),
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: ApiService.get('/chats'),
          builder: (context, snapshot) {
            final allChats = (snapshot.data?['chats'] as List?) ?? [];
            final chats = allChats.where((chat) =>
                !(chat['_id'] ?? '').toString().startsWith('courier_') && 
                !(chat['_id'] ?? '').toString().contains('delivery_')).toList();
            _chatsList = List<Map<String, dynamic>>.from(chats);
            final hasChats = chats.isNotEmpty;

            return Column(
              children: [
                if (hasChats)
                  _buildHeader(isDark),
                
                Expanded(
                  child: _buildChatsContent(merchantId!, isDark, snapshot),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoginRequired(bool isDark) {
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF9FAFB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 80,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 24),
              Text(
                'يرجى تسجيل الدخول',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'لعرض محادثاتك مع العملاء',
                style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/merchant_chats_hero.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.forum_rounded,
                    size: 40,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ).animate().fadeIn().slideX(begin: -0.2, end: 0),
          
          const SizedBox(width: 16),
          
          Expanded(
            child: Builder(
              builder: (context) {
                final count = _chatsList?.length ?? 0;
                
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'محادثات العملاء',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تفاوض وتواصل مع المشترين',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[500] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (count > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$count محادثة نشطة',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ).animate().fadeIn(delay: 100.ms).slideX(begin: 0.1, end: 0),
          ),
        ],
      ),
    );
  }

  Widget _buildChatsContent(String merchantId, bool isDark, AsyncSnapshot<Map<String, dynamic>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const LoadingIndicator();
    }

    if (snapshot.hasError || snapshot.data?['success'] != true) {
      return EmptyState(
        icon: Icons.error_outline,
        title: 'حدث خطأ',
        subtitle: snapshot.error?.toString() ?? '',
      );
    }

    final chats = _chatsList ?? [];

    if (chats.isEmpty) {
      return _buildEmptyState(isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        final chat = ChatModel.fromJson(chats[index]);
        return _buildChatCard(chat, merchantId, index, isDark);
      },
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // صورة كبيرة في المنتصف
            Image.asset(
              'assets/images/merchant_chats_hero.png',
              height: 180,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 60,
                  color: AppColors.primary,
                ),
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8)),
            const SizedBox(height: 24),
            Text(
              'لا توجد محادثات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 8),
            Text(
              'ستظهر هنا محادثات التفاوض\nمع العملاء على منتجاتك',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[500] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 150.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildChatCard(ChatModel chat, String merchantId, int index, bool isDark) {
    // Get other participant info (the customer)
    final otherParticipantId = chat.participants.firstWhere(
      (id) => id != merchantId,
      orElse: () => '',
    );

    return FutureBuilder<Map<String, dynamic>>(
      future: ApiService.get('/auth/user/$otherParticipantId'),
      builder: (context, userSnapshot) {
        String customerName = 'عميل';
        String? profileImage;
        
        if (userSnapshot.hasData && userSnapshot.data?['success'] == true) {
          final userData = userSnapshot.data!['user'] as Map<String, dynamic>?;
          customerName = userData?['name'] ?? 'عميل';
          profileImage = userData?['profileImage'];
        }

        return GestureDetector(
          onTap: () {
            if (chat.type == 'general' && otherParticipantId.isNotEmpty) {
              // محادثة عادية - فتح شاشة الدردشة المباشرة
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DirectChatScreen(merchantId: otherParticipantId),
                ),
              ).then((_) {
                if (mounted) setState(() {});
              });
            } else {
              context.push(AppRoutes.merchantChatPath(chat.orderId));
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: isDark 
                      ? Colors.black.withOpacity(0.2)
                      : Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Customer Avatar
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.2),
                        AppColors.primary.withOpacity(0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: profileImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            profileImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.person,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.person,
                          color: AppColors.primary,
                          size: 28,
                        ),
                ),
                
                const SizedBox(width: 14),
                
                // Chat Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              customerName,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.lastMessageTime != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isDark 
                                    ? Colors.grey[800] 
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _formatTime(chat.lastMessageTime!),
                                style: TextStyle(
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Negotiation Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary.withOpacity(0.15),
                                  AppColors.primary.withOpacity(0.1),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  chat.type == 'general'
                                      ? Icons.chat_bubble_outline
                                      : Icons.handshake_outlined,
                                  size: 12,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  chat.type == 'general' ? 'محادثة' : 'تفاوض',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              chat.lastMessage ?? 'ابدأ المحادثة...',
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
                
                // Arrow \u0623\u0648 \u0639\u062f\u062f \u0627\u0644\u0631\u0633\u0627\u0626\u0644 \u063a\u064a\u0631 \u0627\u0644\u0645\u0642\u0631\u0648\u0621\u0629
                if (chat.unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${chat.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
          ).animate().fadeIn(delay: (80 * index).ms).slideX(begin: 0.05, end: 0),
        );
      },
    );
  }

  String _formatTime(DateTime dateTime) {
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
  }
}
