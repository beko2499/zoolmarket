import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../../shared/providers/wallet_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة الفاتورة - تصميم حديث مع شخصيات Flat Vector
class InvoiceScreen extends StatefulWidget {
  final String orderId;

  const InvoiceScreen({super.key, required this.orderId});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Timer? _cancelTimer;
  Timer? _pollTimer;
  int _cancelSecondsLeft = 0;
  Map<String, dynamic>? _rawOrderData;
  Key _futureKey = UniqueKey();
  String? _lastStatus;
  late Future<Map<String, dynamic>> _orderFuture;

  @override
  void initState() {
    super.initState();
    _orderFuture = ApiService.get('/orders/${widget.orderId}');
    context.read<OrdersProvider>().getOrder(widget.orderId);
    // بدء التحديث التلقائي كل 3 ثواني
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _pollOrderStatus());
  }

  void _refreshOrder() {
    setState(() {
      _futureKey = UniqueKey();
      _orderFuture = ApiService.get('/orders/${widget.orderId}');
    });
  }

  Future<void> _pollOrderStatus() async {
    if (!mounted) return;
    try {
      final result = await ApiService.get('/orders/${widget.orderId}');
      if (!mounted) return;
      if (result['success'] == true && result['order'] != null) {
        final newStatus = result['order']['status'] as String?;
        if (newStatus != _lastStatus) {
          // الحالة تغيرت أو أول تحديث - تحديث الشاشة فوراً
          _lastStatus = newStatus;
          setState(() {
            _orderFuture = Future.value(result);
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _cancelTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startCancelTimer(OrderModel order) {
    _cancelTimer?.cancel();
    final paidTime = order.paidAt ?? order.createdAt;
    final deadline = paidTime.add(const Duration(minutes: 5));
    final remaining = deadline.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      _cancelSecondsLeft = 0;
      return;
    }
    _cancelSecondsLeft = remaining;
    _cancelTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() {
        _cancelSecondsLeft--;
        if (_cancelSecondsLeft <= 0) {
          timer.cancel();
          _cancelSecondsLeft = 0;
        }
      });
    });
  }

  void _showPickupQRCode(OrderModel order) {
    final merchantName = _rawOrderData?['merchantName'] ?? 'المتجر';
    final merchantPhone = _rawOrderData?['merchantPhone'] ?? '';
    final merchantAddress = _rawOrderData?['merchantAddress'] ?? '';
    final merchantImage = _rawOrderData?['merchantProfileImage'] ?? '';
    final merchantLat = order.deliveryInfo?.merchantLatitude;
    final merchantLng = order.deliveryInfo?.merchantLongitude;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // بدء التحديث التلقائي عند فتح النافذة
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _pollOrderStatus());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // بروفايل المتجر
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  backgroundImage: merchantImage.isNotEmpty
                      ? NetworkImage(merchantImage)
                      : null,
                  child: merchantImage.isEmpty
                      ? const Icon(Icons.store, color: AppColors.primary, size: 20)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        merchantName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (merchantAddress.isNotEmpty)
                        Text(
                          merchantAddress,
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: isDark ? Colors.grey[800] : Colors.grey[200]),
            const SizedBox(height: 12),

            Text(
              'كود الاستلام',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'اعرض هذا الكود للتاجر عند الاستلام',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: QrImageView(
                data: 'PICKUP:${order.id}:${order.oderId}',
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                order.oderId,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // أزرار: عرض المسار + الهاتف + الواتساب
            Row(
              children: [
                // عرض المسار
                if (merchantLat != null && merchantLng != null)
                  Expanded(
                    child: _buildBottomSheetButton(
                      icon: Icons.directions,
                      label: 'المسار',
                      color: AppColors.primary,
                      onTap: () {
                        final url = 'https://www.google.com/maps/dir/?api=1&destination=$merchantLat,$merchantLng&travelmode=driving';
                        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      },
                    ),
                  ),
                if (merchantLat != null && merchantLng != null)
                  const SizedBox(width: 8),
                // الهاتف
                if (merchantPhone.isNotEmpty)
                  Expanded(
                    child: _buildBottomSheetButton(
                      icon: Icons.phone,
                      label: 'اتصال',
                      color: AppColors.success,
                      onTap: () {
                        launchUrl(Uri.parse('tel:$merchantPhone'));
                      },
                    ),
                  ),
                if (merchantPhone.isNotEmpty)
                  const SizedBox(width: 8),
                // الواتساب
                if (merchantPhone.isNotEmpty)
                  Expanded(
                    child: _buildBottomSheetButton(
                      icon: Icons.chat,
                      label: 'واتساب',
                      color: const Color(0xFF25D366),
                      onTap: () {
                        final phone = merchantPhone.startsWith('0')
                            ? '249${merchantPhone.substring(1)}'
                            : merchantPhone;
                        launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication);
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('تم'),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ).whenComplete(() {
      _pollTimer?.cancel();
      _pollTimer = null;
    });
  }

  Widget _buildBottomSheetButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        key: _futureKey,
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator();
          }

          if (!snapshot.hasData || snapshot.data!['success'] != true || snapshot.data!['order'] == null) {
            return const Center(child: Text('الطلب غير موجود'));
          }

          final order = OrderModel.fromJson(snapshot.data!['order']);
          _rawOrderData = snapshot.data!['order'] as Map<String, dynamic>;

          // بدء مؤقت الإلغاء
          if (_cancelTimer == null && order.status == OrderStatus.paid) {
            final paidTime = order.paidAt ?? order.createdAt;
            final deadline = paidTime.add(const Duration(minutes: 5));
            final remaining = deadline.difference(DateTime.now()).inSeconds;
            if (remaining > 0 && _cancelSecondsLeft == 0) {
              _cancelSecondsLeft = remaining;
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _startCancelTimer(order);
            });
          }

          return Stack(
            children: [
              // الخلفية الديناميكية
              _buildDynamicBackground(order.status, isDark),

              // المحتوى
              SafeArea(
                child: Column(
                  children: [
                    // شريط العنوان مع زر الاستلام
                    _buildAppBar(context, order, isDark),
                    
                    // المحتوى الرئيسي
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            
                            // الشخصية التفاعلية
                            _buildCharacterSection(order.status),
                            
                            const SizedBox(height: 24),
                            
                            // رسالة الحالة
                            _buildStatusMessage(order.status, isDark),
                            
                            const SizedBox(height: 24),
                            
                            // بطاقة الفاتورة
                            _buildInvoiceCard(order, isDark),
                            
                            const SizedBox(height: 24),
                            
                            // شريط التتبع الأفقي
                            _buildHorizontalTrackingStepper(order, isDark),
                            
                            const SizedBox(height: 24),
                            
                            // أزرار التحكم
                            _buildActionButtons(order, isDark),
                            
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDynamicBackground(OrderStatus status, bool isDark) {
    // ألوان الخلفية حسب الحالة
    List<Color> gradientColors;
    
    switch (status) {
      case OrderStatus.delivered:
        gradientColors = isDark
            ? [const Color(0xFF0D3320), const Color(0xFF121212)]
            : [const Color(0xFFE8F5E9), const Color(0xFFA5D6A7)];
        break;
      case OrderStatus.delivering:
      case OrderStatus.pickup:
        gradientColors = isDark
            ? [const Color(0xFF2D2006), const Color(0xFF121212)]
            : [const Color(0xFFFFF8E1), const Color(0xFFFFE082)];
        break;
      case OrderStatus.cancelled:
        gradientColors = isDark
            ? [const Color(0xFF3D0D0D), const Color(0xFF121212)]
            : [const Color(0xFFFFEBEE), const Color(0xFFEF9A9A)];
        break;
      default: // paid
        gradientColors = isDark
            ? [const Color(0xFF1A237E).withOpacity(0.3), const Color(0xFF121212)]
            : [const Color(0xFFE3F2FD), const Color(0xFF90CAF9)];
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradientColors,
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, OrderModel order, bool isDark) {
    // تحديد ما إذا كان يجب عرض زر الاستلام
    final showPickupButton = order.status == OrderStatus.paid &&
        (order.deliveryInfo?.isPublished != true) &&
        order.status != OrderStatus.delivered &&
        order.status != OrderStatus.cancelled;

    // تحديد ما إذا كان يجب عرض زر التتبع
    final showTrackingButton = order.status == OrderStatus.delivering ||
        order.status == OrderStatus.pickup ||
        order.courierId != null ||
        order.deliveryInfo?.isPublished == true;

    // تحديد نص وأيقونة الزر حسب الحالة
    String buttonText;
    IconData buttonIcon;
    
    if (order.status == OrderStatus.delivering) {
      buttonText = 'تتبع التوصيل';
      buttonIcon = Icons.delivery_dining;
    } else if (order.status == OrderStatus.pickup) {
      buttonText = 'قيد الاستلام';
      buttonIcon = Icons.local_shipping;
    } else if (order.deliveryInfo?.isPublished == true && order.courierId == null) {
      buttonText = 'انتظار مندوب';
      buttonIcon = Icons.hourglass_top;
    } else {
      buttonText = 'استلام';
      buttonIcon = Icons.shopping_bag_outlined;
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.go(AppRoutes.userHome),
            icon: const Icon(Icons.close),
          ),
          const Expanded(
            child: Text(
              'تفاصيل الطلب',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // زر الاستلام الذكي
          if (showPickupButton || showTrackingButton)
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'self_pickup':
                    _showPickupQRCode(order);
                    break;
                  case 'delivery':
                    context.push(AppRoutes.deliveryLocationPath(order.id));
                    break;
                  case 'confirm_delivery':
                    context.push(AppRoutes.userScanner);
                    break;
                  case 'cancel_delivery':
                    _cancelDeliveryRequest(order);
                    break;
                  case 'cancel_order':
                    _cancelOrder(order);
                    break;
                  case 'show_pin':
                    _showDeliveryPin(order);
                    break;
                  case 'courier_info':
                    _showCourierInfoSheet(order);
                    break;
                }
              },
              offset: const Offset(0, 45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              elevation: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(buttonIcon, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      buttonText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
                  ],
                ),
              ),
              itemBuilder: (context) {
                final items = <PopupMenuEntry<String>>[];
                
                if (showPickupButton) {
                  // خيارات الاستلام
                  items.addAll([
                    // عنوان
                    PopupMenuItem<String>(
                      enabled: false,
                      child: Text(
                        'اختر طريقة الاستلام',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                    const PopupMenuDivider(),
                    // استلام لوحدي
                    PopupMenuItem<String>(
                      value: 'self_pickup',
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.info.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.person_pin_circle_outlined, color: AppColors.info, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'استلام لوحدي',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                Text(
                                  'سأستلم من التاجر مباشرة',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // طلب توصيل
                    PopupMenuItem<String>(
                      value: 'delivery',
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.delivery_dining, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'طلب توصيل',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                Text(
                                  'سيقوم مندوب بتوصيل الطلب',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // إلغاء الطلب - متاح خلال 5 دقائق
                    if (_cancelSecondsLeft > 0)
                      PopupMenuItem<String>(
                        value: 'cancel_order',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'إلغاء الطلب',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.error,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.error.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${_cancelSecondsLeft ~/ 60}:${(_cancelSecondsLeft % 60).toString().padLeft(2, '0')}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'استرداد المبلغ كاملاً',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ]);
                }
                
                if (showTrackingButton) {
                  // خيار تأكيد الاستلام
                  if (order.status == OrderStatus.delivering) {
                    items.add(
                      PopupMenuItem<String>(
                        value: 'confirm_delivery',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.qr_code_scanner, color: AppColors.success, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'تأكيد الاستلام',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'امسح كود المندوب',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    // خيار تأكيد PIN
                    items.add(
                      PopupMenuItem<String>(
                        value: 'show_pin',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.pin, color: AppColors.warning, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'تأكيد PIN',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'شارك رمز التسليم مع المستلم',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // خيار معلومات المندوب - عند وجود مندوب مقبول
                  if (order.courierId != null && (order.status == OrderStatus.pickup || order.status == OrderStatus.delivering)) {
                    items.add(const PopupMenuDivider());
                    items.add(
                      PopupMenuItem<String>(
                        value: 'courier_info',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.delivery_dining, color: AppColors.info, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'معلومات المندوب',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'الاسم والرقم والموقع الحالي',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  
                  // خيار إلغاء التوصيل - عند انتظار مندوب
                  if (order.deliveryInfo?.isPublished == true && order.courierId == null) {
                    items.add(
                      PopupMenuItem<String>(
                        value: 'cancel_delivery',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'إلغاء طلب التوصيل',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'إزالة الطلب من قائمة المناديب',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                }
                
                return items;
              },
            )
          else
            const SizedBox(width: 48), // للتوازن
        ],
      ),
    );
  }

  Widget _buildCharacterSection(OrderStatus status) {
    String imagePath;
    
    switch (status) {
      case OrderStatus.delivered:
        imagePath = 'assets/images/invoice_delivered.png';
        break;
      case OrderStatus.delivering:
      case OrderStatus.pickup:
        imagePath = 'assets/images/invoice_delivering.png';
        break;
      case OrderStatus.cancelled:
        imagePath = 'assets/images/cancelled_order.png';
        break;
      default: // paid, pending
        imagePath = 'assets/images/invoice_paid.png';
    }

    return Image.asset(
      imagePath,
      height: 180,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        height: 180,
        width: 180,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_circle_outline,
          size: 80,
          color: AppColors.primary,
        ),
      ),
    ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
  }

  Widget _buildStatusMessage(OrderStatus status, bool isDark) {
    String title;
    String subtitle;
    Color color;

    switch (status) {
      case OrderStatus.delivered:
        title = 'تم التسليم بنجاح!';
        subtitle = 'شكراً لتسوقك معنا';
        color = AppColors.success;
        break;
      case OrderStatus.delivering:
        title = 'الطلب في الطريق إليك';
        subtitle = 'المندوب في طريقه لتوصيل طلبك';
        color = AppColors.warning;
        break;
      case OrderStatus.pickup:
        title = 'جاري الاستلام من التاجر';
        subtitle = 'المندوب في طريقه للتاجر';
        color = AppColors.warning;
        break;
      case OrderStatus.cancelled:
        title = 'تم إلغاء الطلب';
        subtitle = 'نأسف لذلك، يمكنك طلب منتجات أخرى';
        color = AppColors.error;
        break;
      default: // paid
        title = '✓ تم الدفع بنجاح!';
        subtitle = 'اختر طريقة استلام طلبك';
        color = AppColors.success;
    }

    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          textAlign: TextAlign.center,
        ).animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ).animate().fadeIn(delay: 300.ms),
      ],
    );
  }

  Widget _buildInvoiceCard(OrderModel order, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // المنتجات أولاً مع اسم المتجر
          ...order.items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    // صورة المنتج
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: item.productImage.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                item.productImage,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.image,
                                  color: isDark ? Colors.white70 : Colors.grey,
                                ),
                              ),
                            )
                          : Icon(
                              Icons.image,
                              color: isDark ? Colors.white70 : Colors.grey,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'الكمية: ${item.quantity}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${item.total.toStringAsFixed(0)} ج.س',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              )),

          Divider(height: 32, color: isDark ? Colors.grey[800] : Colors.grey[200]),

          // رقم الطلب
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'رقم الطلب',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  order.oderId,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),

          Divider(height: 32, color: isDark ? Colors.grey[800] : Colors.grey[200]),

          // الإجمالي - مع إظهار السعر الأصلي مشطوباً إذا تم التفاوض
          if (order.negotiatedPrice != null && order.negotiatedPrice! < order.totalPrice) ...[
            // شارة التفاوض
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.handshake, color: AppColors.success, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'تم التفاوض على السعر',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // السعر الأصلي مشطوب
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'السعر الأصلي',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                  ),
                ),
                Text(
                  '${order.totalPrice.toStringAsFixed(0)} ج.س',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                    decoration: TextDecoration.lineThrough,
                    decorationColor: Colors.red,
                    decorationThickness: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.negotiatedPrice != null ? 'السعر بعد التفاوض' : 'الإجمالي',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              Text(
                '${order.finalPrice.toStringAsFixed(0)} ج.س',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // شارة الحالة + زر محادثة التاجر
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // زر محادثة التاجر
              GestureDetector(
                onTap: () {
                  context.push(AppRoutes.directChatPath(order.merchantId));
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'محادثة',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _buildStatusBadge(order.status),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color color;
    IconData icon;
    String text;

    switch (status) {
      case OrderStatus.paid:
        color = AppColors.success;
        icon = Icons.check_circle;
        text = 'مدفوع';
        break;
      case OrderStatus.pickup:
        color = AppColors.warning;
        icon = Icons.store;
        text = 'قيد الاستلام';
        break;
      case OrderStatus.delivering:
        color = AppColors.primary;
        icon = Icons.delivery_dining;
        text = 'جاري التوصيل';
        break;
      case OrderStatus.delivered:
        color = AppColors.success;
        icon = Icons.check_circle;
        text = 'تم التسليم';
        break;
      case OrderStatus.cancelled:
        color = AppColors.error;
        icon = Icons.cancel;
        text = 'ملغي';
        break;
      default:
        color = AppColors.textSecondary;
        icon = Icons.hourglass_empty;
        text = 'في الانتظار';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(OrderModel order, bool isDark) {
    return Column(
      children: [
        const SizedBox(height: 12),

        const SizedBox(height: 12),

        // زر العودة للرئيسية
        TextButton.icon(
          onPressed: () => context.go(AppRoutes.userHome),
          icon: const Icon(Icons.home_outlined),
          label: const Text('العودة للصفحة الرئيسية'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }


  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// عرض رمز PIN للتسليم
  void _showDeliveryPin(OrderModel order) {
    final pin = _rawOrderData?['deliveryPin'] ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (pin.isEmpty) {
      TopSnackBar.error(context, 'رمز PIN غير متاح حالياً');
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pin, size: 40, color: AppColors.warning),
            const SizedBox(height: 12),
            Text(
              'رمز تأكيد التسليم',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'شارك هذا الرمز مع الشخص المستلم ليُعطيه للمندوب',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.warning.withOpacity(0.3), width: 2),
              ),
              child: Text(
                pin,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 12,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: pin));
                      TopSnackBar.success(context, 'تم نسخ الرمز');
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('نسخ الرمز'),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: AppColors.primary)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final text = 'رمز تأكيد التسليم لطلبك: $pin\nأعطِ هذا الرمز للمندوب عند الاستلام.';
                      launchUrl(
                        Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('مشاركة'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  /// عرض معلومات المندوب
  Future<void> _showCourierInfoSheet(OrderModel order) async {
    if (order.courierId == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // جلب بيانات المندوب
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: FutureBuilder<Map<String, dynamic>>(
          future: ApiService.get('/auth/user/${order.courierId}'),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 150,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final data = snapshot.data!;
            if (data['success'] != true || data['user'] == null) {
              return SizedBox(
                height: 150,
                child: Center(child: Text('فشل جلب بيانات المندوب', style: TextStyle(color: Colors.grey[600]))),
              );
            }

            final user = data['user'] as Map<String, dynamic>;
            final name = user['name'] ?? 'المندوب';
            final phone = user['phone'] ?? '';
            final profileImage = user['profileImage'] ?? '';
            final courierInfo = user['courierInfo'] as Map<String, dynamic>? ?? {};
            final vehicleType = courierInfo['vehicleType'] ?? '';
            final vehiclePlate = courierInfo['vehiclePlate'] ?? '';
            final lat = courierInfo['currentLatitude'];
            final lng = courierInfo['currentLongitude'];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // صورة واسم المندوب
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.info.withValues(alpha: 0.1),
                  backgroundImage: profileImage.isNotEmpty ? NetworkImage(profileImage) : null,
                  child: profileImage.isEmpty
                      ? const Icon(Icons.delivery_dining, color: AppColors.info, size: 36)
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(height: 4),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                if (vehicleType.isNotEmpty || vehiclePlate.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.directions_bike, size: 16, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        [vehicleType, vehiclePlate].where((s) => s.isNotEmpty).join(' - '),
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Divider(color: isDark ? Colors.grey[800] : Colors.grey[200]),
                const SizedBox(height: 12),

                // أزرار الإجراءات
                Row(
                  children: [
                    // الموقع الحالي
                    if (lat != null && lng != null)
                      Expanded(
                        child: _buildBottomSheetButton(
                          icon: Icons.location_on,
                          label: 'الموقع الحالي',
                          color: AppColors.primary,
                          onTap: () {
                            final url = 'geo:$lat,$lng?q=$lat,$lng(المندوب)';
                            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                          },
                        ),
                      ),
                    if (lat != null && lng != null)
                      const SizedBox(width: 8),
                    // اتصال
                    if (phone.isNotEmpty)
                      Expanded(
                        child: _buildBottomSheetButton(
                          icon: Icons.phone,
                          label: 'اتصال',
                          color: AppColors.success,
                          onTap: () {
                            launchUrl(Uri.parse('tel:$phone'));
                          },
                        ),
                      ),
                    if (phone.isNotEmpty)
                      const SizedBox(width: 8),
                    // واتساب
                    if (phone.isNotEmpty)
                      Expanded(
                        child: _buildBottomSheetButton(
                          icon: Icons.chat,
                          label: 'واتساب',
                          color: const Color(0xFF25D366),
                          onTap: () {
                            final p = phone.startsWith('0')
                                ? '249${phone.substring(1)}'
                                : phone;
                            launchUrl(Uri.parse('https://wa.me/$p'), mode: LaunchMode.externalApplication);
                          },
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('تم'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
      ),
    );
  }

  /// إلغاء الطلب مع استرداد المبلغ
  Future<void> _cancelOrder(OrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: Text('هل تريد إلغاء الطلب واسترداد ${order.finalPrice.toStringAsFixed(0)} ج.س إلى محفظتك؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('نعم، إلغاء واسترداد'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final result = await ApiService.post('/orders/${order.id}/cancel', body: {});
      
      if (result['success'] == true) {
        _cancelTimer?.cancel();
        if (mounted) {
                    TopSnackBar.success(context, 'تم إلغاء الطلب واسترداد ${order.finalPrice.toStringAsFixed(0)} ج.س');
          // إعادة تحميل الصفحة فوراً
          _cancelSecondsLeft = 0;
          _refreshOrder();
          // تحديث رصيد المحفظة
          final userId = context.read<AuthProvider>().user?.uid ?? '';
          if (userId.isNotEmpty) {
            context.read<WalletProvider>().loadWallet(userId);
          }
        }
      } else {
        throw Exception(result['error'] ?? 'فشل إلغاء الطلب');
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  /// إلغاء طلب التوصيل
  Future<void> _cancelDeliveryRequest(OrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء طلب التوصيل'),
        content: const Text('هل تريد إلغاء طلب التوصيل؟ سيتم إزالة الطلب من قائمة المناديب.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('نعم، إلغاء'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final ordersProvider = context.read<OrdersProvider>();
      await ordersProvider.cancelDeliveryRequest(order.id);
      
      if (mounted) {
                TopSnackBar.success(context, 'تم إلغاء طلب التوصيل');
        _refreshOrder();
        // تحديث رصيد المحفظة
        final userId = context.read<AuthProvider>().user?.uid ?? '';
        if (userId.isNotEmpty) {
          context.read<WalletProvider>().loadWallet(userId);
        }
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    }
  }

  /// شريط التتبع الأفقي
  Widget _buildHorizontalTrackingStepper(OrderModel order, bool isDark) {
    final steps = [
      _TrackingStep(
        title: 'مدفوع',
        icon: Icons.payment,
        status: OrderStatus.paid,
      ),
      _TrackingStep(
        title: 'استلام',
        icon: Icons.store,
        status: OrderStatus.pickup,
      ),
      _TrackingStep(
        title: 'توصيل',
        icon: Icons.delivery_dining,
        status: OrderStatus.delivering,
      ),
      _TrackingStep(
        title: 'تم',
        icon: Icons.check_circle,
        status: OrderStatus.delivered,
      ),
    ];

    // حساب الخطوة الحالية
    int currentIndex = 0;
    for (int i = 0; i < steps.length; i++) {
      if (steps[i].status == order.status) {
        currentIndex = i;
        break;
      }
    }
    // إذا كان الطلب مدفوع وتم طلب التوصيل، نبقى عند الخطوة الأولى
    if (order.status == OrderStatus.paid) {
      currentIndex = 0;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // عنوان القسم
          Row(
            children: [
              Icon(
                Icons.timeline,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'حالة الطلب',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // الشريط الأفقي
          Row(
            children: List.generate(steps.length * 2 - 1, (index) {
              if (index.isOdd) {
                // الخط الفاصل
                final stepIndex = index ~/ 2;
                final isCompleted = stepIndex < currentIndex;
                return Expanded(
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: isCompleted
                          ? const LinearGradient(
                              colors: [AppColors.primary, AppColors.secondary],
                            )
                          : null,
                      color: isCompleted ? null : (isDark ? Colors.grey[700] : Colors.grey[300]),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ).animate().fadeIn(delay: (100 * index).ms),
                );
              } else {
                // الدائرة
                final stepIndex = index ~/ 2;
                final step = steps[stepIndex];
                final isCompleted = stepIndex <= currentIndex;
                final isCurrent = stepIndex == currentIndex;

                return Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: isCurrent ? 48 : 40,
                      height: isCurrent ? 48 : 40,
                      decoration: BoxDecoration(
                        gradient: isCompleted
                            ? const LinearGradient(
                                colors: [AppColors.primary, AppColors.secondary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: isCompleted ? null : (isDark ? Colors.grey[800] : Colors.grey[200]),
                        shape: BoxShape.circle,
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.4),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        step.icon,
                        color: isCompleted ? Colors.white : (isDark ? Colors.grey[500] : Colors.grey[400]),
                        size: isCurrent ? 24 : 20,
                      ),
                    ).animate().scale(delay: (100 * stepIndex).ms),
                    const SizedBox(height: 8),
                    Text(
                      step.title,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCompleted
                            ? (isDark ? Colors.white : Colors.black87)
                            : (isDark ? Colors.grey[500] : Colors.grey[400]),
                      ),
                    ),
                  ],
                );
              }
            }),
          ),
          
          // رسالة انتظار مندوب
          if (order.deliveryInfo?.isPublished == true && order.courierId == null) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.hourglass_empty, color: AppColors.warning, size: 18),
                const SizedBox(width: 8),
                Text(
                  'في انتظار قبول مندوب...',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.warning,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1, end: 0);
  }
}

/// بيانات خطوة التتبع
class _TrackingStep {
  final String title;
  final IconData icon;
  final OrderStatus status;

  _TrackingStep({
    required this.title,
    required this.icon,
    required this.status,
  });
}
