import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/providers/auth_provider.dart';
import 'order_pickup_screen.dart';
import 'order_delivery_screen.dart';
import 'shipment_pickup_screen.dart';
import 'shipment_delivery_screen.dart';
import 'shipment_details_screen.dart';
import 'order_complete_screen.dart';
import 'order_cancelled_screen.dart';
import '../../../core/utils/top_snackbar.dart';

/// شاشة طلبات المندوب - بيانات حقيقية من السيرفر
class CourierOrdersScreen extends StatefulWidget {
  const CourierOrdersScreen({super.key});

  @override
  State<CourierOrdersScreen> createState() => _CourierOrdersScreenState();
}

class _CourierOrdersScreenState extends State<CourierOrdersScreen> {
  int _selectedTab = 0;
  final _tabs = ['نشطة', 'مكتملة', 'ملغية'];
  List<Map<String, dynamic>> _activeOrders = [];
  List<Map<String, dynamic>> _completedOrders = [];
  List<Map<String, dynamic>> _cancelledOrders = [];
  List<Map<String, dynamic>> _activeShipments = [];
  List<Map<String, dynamic>> _completedShipments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);

    final result = await ApiService.get('/orders/courier');

    if (result['success'] == true) {
      final List allOrders = result['orders'] ?? [];
      _activeOrders = [];
      _completedOrders = [];
      _cancelledOrders = [];

      for (var o in allOrders) {
        final status = o['status'] ?? '';
        final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
        final items = o['items'] as List? ?? [];

        final mapped = {
          'id': o['orderId'] ?? o['_id'] ?? '',
          '_id': o['_id'] ?? '',
          'rawStatus': status,
          'statusText': _statusText(status),
          'statusColor': _statusColor(status),
          'time': _formatTime(o['createdAt'] ?? ''),
          'storeName': o['merchantName'] ?? 'متجر',
          'merchantProfileImage': o['merchantProfileImage'] ?? '',
          'merchantAddress': o['merchantAddress'] ?? deliveryInfo['city'] ?? '',
          'merchantPhone': o['merchantPhone'] ?? '',
          'merchantId': o['merchantId'] ?? '',
          'customerName': o['userName'] ?? 'العميل',
          'customerArea': deliveryInfo['address'] ?? deliveryInfo['city'] ?? '',
          'customerPhone': deliveryInfo['phone'] ?? o['userPhone'] ?? '',
          'userProfileImage': o['userProfileImage'] ?? '',
          'userId': o['userId'] ?? '',
          'storeLat': deliveryInfo['merchantLatitude'] ?? 0.0,
          'storeLng': deliveryInfo['merchantLongitude'] ?? 0.0,
          'customerLat': deliveryInfo['latitude'] ?? 0.0,
          'customerLng': deliveryInfo['longitude'] ?? 0.0,
          'area': deliveryInfo['city'] ?? '',
          'distance': deliveryInfo['distance'] != null
              ? '${deliveryInfo['distance']} كم'
              : 'غير محدد',
          'deliveryFee': deliveryInfo['agreedPrice'] ??
              o['deliveryPrice'] ??
              deliveryInfo['proposedPrice'] ??
              0,
          'totalPrice': o['totalPrice'] ?? 0,
          'items': items.length,
          'itemsList': items,
          'storeImage': null,
          'courierRating': o['courierRating'],
          'pickupBarcode': o['pickupBarcode'] ?? '',
          'deliveryBarcode': o['deliveryBarcode'] ?? '',
        };

        if (status == 'cancelled') {
          _cancelledOrders.add(mapped);
        } else if (status == 'delivered') {
          _completedOrders.add(mapped);
        } else if (status == 'pickup' || status == 'delivering') {
          _activeOrders.add(mapped);
        }
      }
    }

    // جلب إرساليات المندوب
    final shipResult = await ApiService.get('/shipments/courier');
    _activeShipments = [];
    _completedShipments = [];
    if (shipResult['success'] == true) {
      final List allShipments = shipResult['shipments'] ?? [];
      for (var s in allShipments) {
        final status = s['status'] ?? '';
        final shipment = Map<String, dynamic>.from(s);
        if (status == 'accepted' || status == 'picked_up') {
          _activeShipments.add(shipment);
        } else if (status == 'delivered') {
          _completedShipments.add(shipment);
        }
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  String _statusText(String status) {
    switch (status) {
      case 'pickup':
        return 'قيد الاستلام 📦';
      case 'delivering':
        return 'جاري التوصيل 🚚';
      case 'delivered':
        return 'تم التسليم ✅';
      case 'cancelled':
        return 'ملغي ❌';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pickup':
        return Colors.blue;
      case 'delivering':
        return Colors.orange;
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return '';
    }
  }

  void _navigateToOrder(Map<String, dynamic> order) {
    final status = order['rawStatus'] ?? '';
    Widget screen;

    switch (status) {
      case 'pickup':
        screen = OrderPickupScreen(order: order);
        break;
      case 'delivering':
        screen = OrderDeliveryScreen(order: order);
        break;
      case 'delivered':
        screen = OrderCompleteScreen(order: order);
        break;
      case 'cancelled':
        screen = OrderCancelledScreen(order: order);
        break;
      default:
        return;
    }

    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) => _loadOrders()); // تحديث عند العودة
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final orders = _selectedTab == 0
        ? _activeOrders
        : (_selectedTab == 1 ? _completedOrders : _cancelledOrders);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('طلباتي',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: textColor))
              .animate()
              .fadeIn(),
          const SizedBox(height: 16),

          // Capsule Tabs
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05), blurRadius: 10)
              ],
            ),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final isActive = _selectedTab == i;
                final count = i == 0
                    ? _activeOrders.length + _activeShipments.length
                    : (i == 1 ? _completedOrders.length + _completedShipments.length : _cancelledOrders.length);
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          '${_tabs[i]} ($count)',
                          style: TextStyle(
                            color: isActive
                                ? Colors.white
                                : (isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600]),
                            fontWeight:
                                isActive ? FontWeight.bold : FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ).animate().fadeIn(delay: 100.ms),

          const SizedBox(height: 16),

          // Orders List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadOrders,
                    child: orders.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.2),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.inbox_outlined,
                                        size: 60,
                                        color: isDark
                                            ? Colors.grey[600]
                                            : Colors.grey[400]),
                                    const SizedBox(height: 12),
                                    Text('لا توجد طلبات',
                                        style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.grey[500])),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            itemCount: _selectedTab == 0
                                ? _activeOrders.length + _activeShipments.length
                                : (_selectedTab == 1
                                    ? _completedOrders.length + _completedShipments.length
                                    : orders.length),
                            itemBuilder: (context, i) {
                              if (_selectedTab == 0) {
                                // الطلبات النشطة أولاً ثم الإرساليات
                                if (i < _activeOrders.length) {
                                  return _buildOrderCard(_activeOrders[i], isDark, textColor)
                                      .animate().fadeIn(delay: (200 + i * 80).ms).slideX(begin: 0.05, end: 0);
                                } else {
                                  final si = i - _activeOrders.length;
                                  return _buildShipmentOrderCard(_activeShipments[si], isDark, textColor)
                                      .animate().fadeIn(delay: (200 + i * 80).ms).slideX(begin: 0.05, end: 0);
                                }
                              } else if (_selectedTab == 1) {
                                if (i < _completedOrders.length) {
                                  return _buildOrderCard(_completedOrders[i], isDark, textColor)
                                      .animate().fadeIn(delay: (200 + i * 80).ms).slideX(begin: 0.05, end: 0);
                                } else {
                                  final si = i - _completedOrders.length;
                                  return _buildShipmentOrderCard(_completedShipments[si], isDark, textColor)
                                      .animate().fadeIn(delay: (200 + i * 80).ms).slideX(begin: 0.05, end: 0);
                                }
                              }
                              return _buildOrderCard(orders[i], isDark, textColor)
                                  .animate().fadeIn(delay: (200 + i * 80).ms).slideX(begin: 0.05, end: 0);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(
      Map<String, dynamic> order, bool isDark, Color textColor) {
    final statusColor = order['statusColor'] as Color;
    final merchantImage = order['merchantProfileImage'] ?? '';
    final rating = order['courierRating'];

    return GestureDetector(
      onTap: () => _navigateToOrder(order),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: statusColor.withOpacity(0.2), width: 1),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(
          children: [
            // الصف الأول: الصورة + اسم المتجر + الحالة
            Row(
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
                    child: merchantImage.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: merchantImage,
                            fit: BoxFit.cover,
                            width: 48,
                            height: 48,
                            placeholder: (_, __) => const Icon(Icons.store,
                                color: AppColors.primary, size: 24),
                            errorWidget: (_, __, ___) => const Icon(
                                Icons.store,
                                color: AppColors.primary,
                                size: 24),
                          )
                        : const Icon(Icons.store,
                            color: AppColors.primary, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                // اسم المتجر + رقم الطلب
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order['storeName'] ?? '',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text('#${order['id']}',
                          style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey[500]
                                  : Colors.grey[400],
                              fontFamily: 'monospace')),
                    ],
                  ),
                ),
                // شارة الحالة
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    order['statusText'] ?? '',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statusColor),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            // خط فاصل
            Divider(
                color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
            const SizedBox(height: 12),

            // المسار: من المتجر → إلى العميل
            Row(
              children: [
                // من
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.store_outlined,
                            size: 14, color: AppColors.primary),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order['merchantAddress'] ?? '',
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
                ),
                // سهم
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward,
                      size: 16,
                      color: isDark ? Colors.grey[500] : Colors.grey[400]),
                ),
                // إلى
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.info.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.person_pin_circle_outlined,
                            size: 14, color: AppColors.info),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order['customerArea'] ?? '',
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
                ),
              ],
            ),

            const SizedBox(height: 12),

            // الصف السفلي: المنتجات + الرسوم + الوقت
            Row(
              children: [
                _chip(Icons.inventory_2_outlined, '${order['items']} منتج',
                    isDark),
                const SizedBox(width: 8),
                _chip(Icons.payments_outlined, '${order['deliveryFee']} ج.س',
                    isDark,
                    isPrimary: true),
                const Spacer(),
                // التقييم أو الوقت
                if (rating != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded,
                          size: 14, color: Colors.amber[600]),
                      const SizedBox(width: 2),
                      Text('$rating/5',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber[700])),
                    ],
                  )
                else
                  Text(order['time'] ?? '',
                      style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? Colors.grey[500]
                              : Colors.grey[400])),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> shipment, bool isDark, Color textColor) {
    final sizeLabels = {'small': 'صغير', 'medium': 'متوسط', 'large': 'كبير'};
    final sizeVehicleLabels = {'small': '🏍️ دراجة نارية', 'medium': '🛣️ ركشة', 'large': '🚗 سيارة'};
    final shipmentColor = const Color(0xFFE65100);
    final shipmentImage = shipment['image'] ?? '';
    final senderPhone = shipment['phone'] ?? shipment['senderPhone'] ?? '';

    return GestureDetector(
      onTap: () => _acceptShipment(shipment),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: shipmentColor.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: shipmentColor.withOpacity(isDark ? 0.08 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // الصف الأول: أيقونة/صورة + اسم المرسل + بادج
            Row(
              children: [
                // صورة الإرسالية أو أيقونة
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: shipmentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: shipmentImage.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: shipmentImage,
                            fit: BoxFit.cover,
                            width: 48, height: 48,
                            placeholder: (_, __) => Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 24),
                            errorWidget: (_, __, ___) => Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 24),
                          )
                        : Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shipment['senderName'] ?? 'مرسل',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        shipment['description'] ?? '',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: shipmentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '📦 إرسالية',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: shipmentColor),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
            const SizedBox(height: 12),

            // المسار: من → إلى
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.circle, size: 10, color: Colors.green),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${shipment['pickupCity'] ?? ''} - ${shipment['pickupAddress'] ?? ''}',
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 16, color: shipmentColor),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(Icons.circle, size: 10, color: Colors.red[400]),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${shipment['deliveryCity'] ?? ''} - ${shipment['deliveryAddress'] ?? ''}',
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // رقم هاتف المرسل
            if (senderPhone.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[500]),
                    const SizedBox(width: 6),
                    Text(
                      'هاتف المرسل: $senderPhone',
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    ),
                  ],
                ),
              ),

            // الحجم + نوع المركبة + السعر + زر القبول
            Row(
              children: [
                _chip(Icons.straighten, sizeLabels[shipment['size']] ?? 'صغير', isDark),
                const SizedBox(width: 6),
                _chip(Icons.directions, sizeVehicleLabels[shipment['size']] ?? '', isDark),
                const SizedBox(width: 6),
                _chip(Icons.payments_outlined, '${shipment['proposedPrice'] ?? 0} ج.س', isDark, isPrimary: true),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: shipmentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'قبول',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptShipment(Map<String, dynamic> shipment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('قبول الإرسالية'),
        content: Text('هل تريد قبول إرسالية "${shipment['description']}" بمبلغ ${shipment['proposedPrice']} ج.س؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('قبول', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await ApiService.put('/shipments/${shipment['_id']}/accept', body: {});
    if (result['success'] == true) {
      if (mounted) {
                TopSnackBar.success(context, '✅ تم قبول الإرسالية');
        _loadOrders();
      }
    } else {
      if (mounted) {
                TopSnackBar.error(context, '❌ ${result['error'] ?? 'فشل القبول'}');
      }
    }
  }

  Widget _chip(IconData icon, String text, bool isDark,
      {bool isPrimary = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPrimary
            ? AppColors.primary.withOpacity(0.1)
            : (isDark ? Colors.grey[800] : Colors.grey[100]),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isPrimary
                      ? AppColors.primary
                      : (isDark ? Colors.grey[400] : Colors.grey[600]))),
          const SizedBox(width: 4),
          Icon(icon,
              size: 13,
              color: isPrimary
                  ? AppColors.primary
                  : (isDark ? Colors.grey[400] : Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildShipmentOrderCard(Map<String, dynamic> shipment, bool isDark, Color textColor) {
    final status = shipment['status'] ?? '';
    final statusLabel = status == 'accepted' ? 'جاري الاستلام' : (status == 'picked_up' ? 'جاري التوصيل' : (status == 'delivered' ? 'تم التوصيل' : status));
    final statusColor = status == 'delivered' ? Colors.green : AppColors.primary;

    return GestureDetector(
      onTap: () async {
        if (status == 'accepted') {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShipmentPickupScreen(shipment: shipment)));
        } else if (status == 'picked_up') {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShipmentDeliveryScreen(shipment: shipment)));
        } else if (status == 'delivered') {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderCompleteScreen(order: {
            ...shipment,
            'orderId': shipment['shipmentId'] ?? '',
            'storeName': shipment['senderName'] ?? 'المرسل',
            'deliveryFee': shipment['agreedPrice'] ?? shipment['proposedPrice'] ?? 0,
            'totalPrice': shipment['agreedPrice'] ?? shipment['proposedPrice'] ?? 0,
            'items': 0,
            'rawStatus': 'delivered',
          })));
        }
        _loadOrders();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE65100).withOpacity(0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFE65100).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.inventory_2, color: Color(0xFFE65100), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('📦 إرسالية', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor)),
                      const SizedBox(height: 2),
                      Text(shipment['description'] ?? '', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Route
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: Colors.green),
                const SizedBox(width: 6),
                Expanded(child: Text(shipment['pickupAddress'] ?? '', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]), overflow: TextOverflow.ellipsis)),
              ],
            ),
            Padding(padding: const EdgeInsets.only(right: 3), child: Icon(Icons.more_vert, size: 14, color: Colors.grey[400])),
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: Colors.red[400]),
                const SizedBox(width: 6),
                Expanded(child: Text(shipment['deliveryAddress'] ?? '', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]), overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 10),
            // Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(shipment['senderName'] ?? '', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                Text('${shipment['agreedPrice'] ?? shipment['proposedPrice'] ?? 0} ج.س', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
