import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/fcm_service.dart';
import 'order_details_screen.dart';
import 'order_pickup_screen.dart';
import 'order_delivery_screen.dart';
import 'shipment_details_screen.dart';
import 'shipment_pickup_screen.dart';
import 'shipment_delivery_screen.dart';
import '../../../core/utils/top_snackbar.dart';

/// محتوى الصفحة الرئيسية للمندوب - متصلة بالسيرفر
class CourierHomeContent extends StatefulWidget {
  const CourierHomeContent({super.key});

  @override
  State<CourierHomeContent> createState() => _CourierHomeContentState();
}

class _CourierHomeContentState extends State<CourierHomeContent> with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  bool _isOnline = false;
  bool _isLoadingOrders = false;
  bool _isBusy = false;
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _shipments = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotifications(refresh: true);
      context.read<NotificationProvider>().loadUnreadCount();
      FcmService.saveTokenToServer();
    });

    // تحديث الطلبات عند وصول إشعار FCM
    FcmService.onDataChanged = () {
      if (_isOnline && mounted) {
        _fetchOrders();
      }
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isOnline && mounted) {
      _fetchOrders();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FcmService.onDataChanged = null;
    super.dispose();
  }

  /// جلب الطلبات والإرساليات المتاحة من السيرفر
  Future<void> _fetchOrders() async {
    if (!_isOnline) return;

    setState(() => _isLoadingOrders = true);

    final auth = context.read<AuthProvider>();
    final city = auth.userCity;
    final vehicleType = auth.courierInfo?['vehicleType'] ?? '';

    // جلب الطلبات العادية
    final result = await ApiService.get('/orders/delivery',
        queryParams: city.isNotEmpty ? {'city': city} : null);

    // جلب الإرساليات المتاحة (مفلترة حسب نوع المركبة)
    final query = vehicleType.isNotEmpty ? '?vehicleType=$vehicleType' : '';
    final shipResult = await ApiService.get('/shipments/available$query');

    if (!mounted) return;

    if (result['success'] == true) {
      // التحقق: هل المندوب مشغول بطلب نشط؟
      if (result['busy'] == true) {
        setState(() {
          _isBusy = true;
          _orders = [];
          _shipments = [];
          _isLoadingOrders = false;
        });
        return;
      }
      setState(() => _isBusy = false);
      final List orders = result['orders'] ?? [];
      setState(() {
        _orders = orders.map<Map<String, dynamic>>((o) {
          final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
          final items = o['items'] as List? ?? [];
          return {
            'id': o['orderId'] ?? o['_id'] ?? '',
            '_id': o['_id'] ?? '',
            'storeName': o['merchantName'] ?? 'متجر',
            'storeImage': null,
            'items': items.length,
            'itemsList': items,
            'distance': deliveryInfo['distance'] != null
                ? '${deliveryInfo['distance']} كم'
                : 'غير محدد',
            'area': deliveryInfo['city'] ?? '',
            'merchantAddress': o['merchantAddress'] ?? deliveryInfo['city'] ?? '',
            'deliveryFee': deliveryInfo['agreedPrice'] ?? o['deliveryPrice'] ?? deliveryInfo['proposedPrice'] ?? 0,
            'status': o['status'] ?? '',
            'storeLat': deliveryInfo['merchantLatitude'] ?? 0.0,
            'storeLng': deliveryInfo['merchantLongitude'] ?? 0.0,
            'customerLat': deliveryInfo['latitude'] ?? 0.0,
            'customerLng': deliveryInfo['longitude'] ?? 0.0,
            'customerName': o['userName'] ?? 'العميل',
            'customerArea': deliveryInfo['address'] ?? '',
            'customerPhone': deliveryInfo['phone'] ?? o['userPhone'] ?? '',
            'totalPrice': o['totalPrice'] ?? 0,
            'merchantId': o['merchantId'] ?? '',
            'merchantPhone': o['merchantPhone'] ?? '',
            'merchantProfileImage': o['merchantProfileImage'] ?? '',
            'userId': o['userId'] ?? '',
            'userProfileImage': o['userProfileImage'] ?? '',
          };
        }).toList();
      });
    }

    if (shipResult['success'] == true) {
      setState(() {
        _shipments = List<Map<String, dynamic>>.from(shipResult['shipments'] ?? []);
      });
    }

    setState(() => _isLoadingOrders = false);
  }

  /// تبديل حالة الاتصال
  void _toggleOnline() {
    // منع المحظور من التفعيل
    final auth = context.read<AuthProvider>();
    if (auth.isBanned && !_isOnline) {
            TopSnackBar.error(context, 'حسابك محظور. لا يمكنك تفعيل حالة النشاط.');
      return;
    }
    
    setState(() => _isOnline = !_isOnline);
    if (_isOnline) {
      _fetchOrders();
    } else {
      setState(() {
        _orders = [];
        _shipments = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // مطلوب لـ AutomaticKeepAliveClientMixin
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchOrders,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // بطاقة حالة السائق
            _buildDriverCard(isDark, textColor),
            const SizedBox(height: 24),

            // عنوان الطلبات المتاحة
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  'الطلبات المتاحة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isOnline ? AppColors.primary.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_orders.length + _shipments.length} طلب',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _isOnline ? AppColors.primary : Colors.grey,
                    ),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 300.ms),

            const SizedBox(height: 16),

            // قائمة الطلبات المتاحة
            if (_isOnline && _isLoadingOrders)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_isOnline && _orders.isNotEmpty)
              ...List.generate(_orders.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildOrderCard(_orders[i], isDark, textColor),
                ).animate().fadeIn(delay: (400 + i * 80).ms).slideX(begin: 0.05, end: 0);
              }),

            // الإرساليات المتاحة
            if (_isOnline && _shipments.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE65100).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.inventory_2_rounded, color: Color(0xFFE65100), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'إرساليات متاحة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE65100).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_shipments.length} إرسالية',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFE65100)),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 500.ms),
              const SizedBox(height: 12),
              ...List.generate(_shipments.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildShipmentCard(_shipments[i], isDark, textColor),
                ).animate().fadeIn(delay: (600 + i * 80).ms).slideX(begin: 0.05, end: 0);
              }),
            ],

            if (_isOnline && _isBusy && !_isLoadingOrders)
              _buildBusyState(isDark, textColor)
            else if (_isOnline && _orders.isEmpty && _shipments.isEmpty && !_isLoadingOrders)
              _buildEmptyState(isDark, textColor)
            else if (!_isOnline)
              _buildOfflineState(isDark, textColor),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverCard(bool isDark, Color textColor) {
    final auth = context.watch<AuthProvider>();
    final name = auth.userName.isNotEmpty ? auth.userName : 'كابتن';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: _isOnline
            ? const LinearGradient(colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)])
            : LinearGradient(colors: [
                isDark ? const Color(0xFF2D3439) : const Color(0xFF424242),
                isDark ? const Color(0xFF1A1F24) : const Color(0xFF616161),
              ]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (_isOnline ? AppColors.primary : Colors.grey).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // صورة السائق
          GestureDetector(
            onTap: () => context.push(AppRoutes.profile),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
                color: Colors.white.withOpacity(0.2),
              ),
              child: ClipOval(
                child: (auth.user?['profileImage'] ?? '').isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: auth.user!['profileImage'],
                        fit: BoxFit.cover, width: 52, height: 52,
                        placeholder: (_, __) => const Icon(Icons.person, color: Colors.white, size: 28),
                        errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 28),
                      )
                    : const Icon(Icons.person, color: Colors.white, size: 28),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // معلومات السائق
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateTime.now().hour < 12 ? 'صباح الخير' : 'مساء الخير'}، $name 👋',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        color: _isOnline ? AppColors.primary : Colors.grey[400],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOnline ? 'متصل - جاهز للاستلام' : 'غير متصل',
                      style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // جرس الإشعارات
          Consumer<NotificationProvider>(
            builder: (context, provider, _) {
              return Stack(
                children: [
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.notifications),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                    ),
                  ),
                  if (provider.unreadCount > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '${provider.unreadCount > 9 ? "9+" : provider.unreadCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          const SizedBox(width: 8),

          // زر التبديل
          GestureDetector(
            onTap: _toggleOnline,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 60,
              height: 32,
              decoration: BoxDecoration(
                color: _isOnline ? Colors.white.withOpacity(0.3) : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 300),
                alignment: _isOnline ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4),
                    ],
                  ),
                  child: Icon(
                    _isOnline ? Icons.power_settings_new : Icons.power_off,
                    size: 14,
                    color: _isOnline ? AppColors.primary : Colors.grey,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1, end: 0);
  }

  Widget _buildOrderCard(Map<String, dynamic> order, bool isDark, Color textColor) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OrderDetailsScreen(order: order)),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            // Header: store info
            Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: (order['merchantProfileImage'] ?? '').isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: order['merchantProfileImage'],
                            fit: BoxFit.cover, width: 44, height: 44,
                            placeholder: (_, __) => const Icon(Icons.store, color: AppColors.primary, size: 22),
                            errorWidget: (_, __, ___) => const Icon(Icons.store, color: AppColors.primary, size: 22),
                          )
                        : const Icon(Icons.store, color: AppColors.primary, size: 22),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order['storeName'] ?? '', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor)),
                    Text(order['id'] ?? '', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[400])),
                  ],
                ),
                const Spacer(),
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: AppColors.success.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 3))],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => OrderDetailsScreen(order: order)),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Icon(Icons.check, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text('قبول', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
            const SizedBox(height: 12),

            // Details row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildDetailChip(Icons.shopping_bag_outlined, '${order['items']} منتج', isDark),
                _buildDetailChip(Icons.route, order['distance'] ?? '', isDark),
                _buildDetailChip(Icons.attach_money, '${order['deliveryFee']} ج', isDark, isPrice: true),
              ],
            ),

            const SizedBox(height: 10),

            // العنوان
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    order['area'] ?? '',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String label, bool isDark, {bool isPrice = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isPrice
            ? AppColors.primary.withOpacity(0.1)
            : (isDark ? Colors.grey[800] : Colors.grey[100]),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isPrice ? AppColors.primary : (isDark ? Colors.grey[300] : Colors.grey[700]))),
          const SizedBox(width: 4),
          Icon(icon, size: 14, color: isPrice ? AppColors.primary : (isDark ? Colors.grey[400] : Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> shipment, bool isDark, Color textColor) {
    final sizeLabels = {'small': 'صغير', 'medium': 'متوسط', 'large': 'كبير'};
    final sizeVehicle = {'small': '🏍️ دراجة', 'medium': '🛣️ ركشة', 'large': '🚗 سيارة'};
    const shipmentColor = Color(0xFFE65100);
    final shipmentImage = shipment['image'] ?? '';
    final senderPhone = shipment['phone'] ?? shipment['senderPhone'] ?? '';

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CourierShipmentDetailsScreen(shipment: shipment)),
        );
        if (result == true) _fetchOrders();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: shipmentColor.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(color: shipmentColor.withOpacity(isDark ? 0.08 : 0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: shipmentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: shipmentImage.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: shipmentImage, fit: BoxFit.cover, width: 44, height: 44,
                            placeholder: (_, __) => const Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 22),
                            errorWidget: (_, __, ___) => const Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 22),
                          )
                        : const Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 22),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shipment['senderName'] ?? 'مرسل', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor)),
                      Text(shipment['description'] ?? '', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[400]), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: shipmentColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: shipmentColor.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 3))],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CourierShipmentDetailsScreen(shipment: shipment)),
                        );
                        if (result == true) _fetchOrders();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Row(children: [
                          Icon(Icons.check, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text('قبول', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
            const SizedBox(height: 12),

            // Route
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: Colors.green),
                const SizedBox(width: 6),
                Expanded(child: Text('${shipment['pickupCity'] ?? ''}', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]), overflow: TextOverflow.ellipsis)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward, size: 14, color: shipmentColor)),
                Icon(Icons.circle, size: 8, color: Colors.red[400]),
                const SizedBox(width: 6),
                Expanded(child: Text('${shipment['deliveryCity'] ?? ''}', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]), overflow: TextOverflow.ellipsis)),
              ],
            ),

            if (senderPhone.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.phone_outlined, size: 13, color: isDark ? Colors.grey[400] : Colors.grey[500]),
                const SizedBox(width: 4),
                Text(senderPhone, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
              ]),
            ],

            const SizedBox(height: 10),

            // Details chips
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildDetailChip(Icons.straighten, sizeLabels[shipment['size']] ?? 'صغير', isDark),
                _buildDetailChip(Icons.directions, sizeVehicle[shipment['size']] ?? '', isDark),
                _buildDetailChip(Icons.attach_money, '${shipment['proposedPrice'] ?? 0} ج', isDark, isPrice: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptShipment(Map<String, dynamic> shipment) async {
    final result = await ApiService.put('/shipments/${shipment['_id']}/accept', body: {});

    if (!mounted) return;

    if (result['success'] == true) {
            TopSnackBar.success(context, '✅ تم قبول الإرسالية');
      _fetchOrders(); // refresh
    } else {
            TopSnackBar.error(context, '❌ ${result['error'] ?? 'فشل قبول الإرسالية'}');
    }
  }

  Widget _buildBusyState(bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.pending_actions_rounded, size: 60, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text('لديك طلب نشط', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'أكمل الطلب الحالي أولاً لتتمكن من قبول طلبات جديدة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              // جلب الطلب/الإرسالية النشطة والانتقال إليها مباشرة
              final orderResult = await ApiService.get('/orders/courier');
              if (orderResult['success'] == true) {
                final List orders = orderResult['orders'] ?? [];
                for (var o in orders) {
                  final status = o['status'] ?? '';
                  if (status == 'pickup' || status == 'delivering') {
                    final deliveryInfo = o['deliveryInfo'] as Map<String, dynamic>? ?? {};
                    final items = o['items'] as List? ?? [];
                    final mapped = {
                      'id': o['orderId'] ?? o['_id'] ?? '',
                      '_id': o['_id'] ?? '',
                      'rawStatus': status,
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
                      'distance': deliveryInfo['distance'] != null ? '${deliveryInfo['distance']} كم' : 'غير محدد',
                      'deliveryFee': deliveryInfo['agreedPrice'] ?? o['deliveryPrice'] ?? deliveryInfo['proposedPrice'] ?? 0,
                      'totalPrice': o['totalPrice'] ?? 0,
                      'items': items.length,
                      'itemsList': items,
                      'pickupBarcode': o['pickupBarcode'] ?? '',
                      'deliveryBarcode': o['deliveryBarcode'] ?? '',
                    };
                    if (!mounted) return;
                    final screen = status == 'pickup'
                        ? OrderPickupScreen(order: mapped)
                        : OrderDeliveryScreen(order: mapped);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
                    return;
                  }
                }
              }
              // محاولة جلب إرسالية نشطة
              final shipResult = await ApiService.get('/shipments/courier');
              if (shipResult['success'] == true) {
                final List shipments = shipResult['shipments'] ?? [];
                for (var s in shipments) {
                  final status = s['status'] ?? '';
                  if (status == 'accepted' || status == 'picked_up') {
                    if (!mounted) return;
                    final screen = status == 'accepted'
                        ? ShipmentPickupScreen(shipment: Map<String, dynamic>.from(s))
                        : ShipmentDeliveryScreen(shipment: Map<String, dynamic>.from(s));
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
                    return;
                  }
                }
              }
            },
            icon: const Icon(Icons.assignment, color: Colors.white, size: 18),
            label: const Text('عرض طلباتي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildEmptyState(bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: (isDark ? Colors.grey[800] : Colors.grey[200])!.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.inbox_outlined, size: 60, color: isDark ? Colors.grey[600] : Colors.grey[400]),
          ),
          const SizedBox(height: 20),
          Text('لا توجد طلبات حالياً', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Text(
            'سيتم عرض الطلبات الجديدة هنا',
            style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[500] : Colors.grey[500]),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildOfflineState(bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: (isDark ? Colors.grey[800] : Colors.grey[200])!.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.wifi_off_rounded, size: 60, color: isDark ? Colors.grey[600] : Colors.grey[400]),
          ),
          const SizedBox(height: 20),
          Text('أنت غير متصل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Text(
            'قم بتشغيل الاتصال لاستقبال الطلبات',
            style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[500] : Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          Container(
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _toggleOnline,
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.power_settings_new, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('اتصل الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.9, 0.9));
  }
}
