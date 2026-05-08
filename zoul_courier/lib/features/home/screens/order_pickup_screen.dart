import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/utils/top_snackbar.dart';
import 'order_delivery_screen.dart';

/// شاشة استلام الطلب من التاجر
class OrderPickupScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OrderPickupScreen({super.key, required this.order});

  @override
  State<OrderPickupScreen> createState() => _OrderPickupScreenState();
}

class _OrderPickupScreenState extends State<OrderPickupScreen> {
  List<Map<String, dynamic>> get _products {
    final itemsList = widget.order['itemsList'];
    if (itemsList != null && itemsList is List && itemsList.isNotEmpty) {
      return itemsList.map<Map<String, dynamic>>((item) {
        return {
          'name': item['productName'] ?? 'منتج',
          'qty': item['quantity'] ?? 1,
          'type': item['note'] ?? '',
        };
      }).toList();
    }
    return [{'name': 'منتج', 'qty': widget.order['items'] ?? 1, 'type': ''}];
  }

  String get _storePhone => widget.order['merchantPhone'] ?? '';

  String get _pickupBarcodeData {
    final mongoId = widget.order['_id'] ?? '';
    final orderId = widget.order['id'] ?? '';
    return 'COURIER_PICKUP:$mongoId:$orderId';
  }

  bool _isVerifying = false;
  Timer? _pollTimer;
  bool _barcodeDialogOpen = false;

  @override
  void initState() {
    super.initState();
    LocationService.startTracking();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    LocationService.stopTracking();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkOrderStatus());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _checkOrderStatus() async {
    if (!mounted || !_barcodeDialogOpen) return;
    final orderId = widget.order['_id'] ?? '';
    if (orderId.isEmpty) return;

    final result = await ApiService.get('/orders/$orderId');
    if (!mounted || !_barcodeDialogOpen) return;

    if (result['success'] == true) {
      final order = result['order'] as Map<String, dynamic>? ?? {};
      final status = order['status'] ?? '';
      if (status == 'delivering') {
        _stopPolling();
        _barcodeDialogOpen = false;
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderDeliveryScreen(order: {
              ...widget.order,
              ...order,
            }),
          ),
        );
      }
    }
  }

  Future<void> _verifyPickupBarcode() async {
    setState(() => _isVerifying = true);
    final result = await ApiService.post('/orders/verify-barcode', body: {
      'barcode': _pickupBarcodeData,
      'type': 'courier_pickup',
    });
    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (result['success'] == true) {
      final updatedOrder = result['order'] as Map<String, dynamic>? ?? {};
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderDeliveryScreen(order: {
            ...widget.order,
            ...updatedOrder,
          }),
        ),
      );
    } else {
      TopSnackBar.error(context, result['error'] ?? 'فشل التحقق');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              child: Column(
                children: [
                  _buildStepIndicator(isDark),
                  const SizedBox(height: 24),
                  _buildStoreProfile(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 16),
                  _buildContactButtons(isDark, cardBg),
                  const SizedBox(height: 20),
                  _buildProductsList(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Positioned(
              bottom: 24, left: 20, right: 20,
              child: _buildArrivedButton(isDark, cardBg),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator(bool isDark) {
    return Row(
      children: [
        _stepDot('الاستلام', true),
        Expanded(child: Container(height: 2, color: isDark ? Colors.grey[700] : Colors.grey[300])),
        _stepDot('التوصيل', false),
        Expanded(child: Container(height: 2, color: isDark ? Colors.grey[700] : Colors.grey[300])),
        _stepDot('مكتمل', false),
      ],
    ).animate().fadeIn();
  }

  Widget _stepDot(String label, bool isActive) {
    return Column(
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(color: isActive ? AppColors.primary : Colors.grey[400], shape: BoxShape.circle),
          child: Icon(isActive ? Icons.local_shipping : Icons.circle_outlined, color: Colors.white, size: 14),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? AppColors.primary : Colors.grey)),
      ],
    );
  }

  Widget _buildStoreProfile(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Column(
      children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 3),
            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 20, spreadRadius: 2)],
          ),
          child: ClipOval(
            child: (widget.order['merchantProfileImage'] ?? '').isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: widget.order['merchantProfileImage'],
                    fit: BoxFit.cover, width: 100, height: 100,
                    placeholder: (_, __) => const Icon(Icons.store, color: AppColors.primary, size: 48),
                    errorWidget: (_, __, ___) => const Icon(Icons.store, color: AppColors.primary, size: 48),
                  )
                : const Icon(Icons.store, color: AppColors.primary, size: 48),
          ),
        ).animate().scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms),
        const SizedBox(height: 14),
        Text(widget.order['storeName'] ?? 'المتجر', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_on_outlined, size: 16, color: subtleColor),
            const SizedBox(width: 4),
            Flexible(child: Text(widget.order['merchantAddress'] ?? widget.order['area'] ?? '', style: TextStyle(fontSize: 13, color: subtleColor), textAlign: TextAlign.center)),
          ],
        ).animate().fadeIn(delay: 150.ms),
        const SizedBox(height: 10),
        if (_storePhone.isNotEmpty)
          GestureDetector(
            onTap: _makeCall,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone, size: 16, color: AppColors.success),
                  const SizedBox(width: 6),
                  Text(_storePhone, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.success)),
                ],
              ),
            ),
          ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }

  Widget _buildContactButtons(bool isDark, Color cardBg) {
    return Row(
      children: [
        Expanded(child: _contactButton(icon: Icons.map_outlined, label: 'عرض المسار', color: const Color(0xFF4285F4), onTap: _openMapToStore)),
        const SizedBox(width: 12),
        if (_storePhone.isNotEmpty)
          Expanded(child: _contactButton(icon: Icons.chat, label: 'واتساب', color: const Color(0xFF25D366), onTap: _openWhatsApp)),
      ],
    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _contactButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsList(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 20)),
            const SizedBox(width: 10),
            Text('المنتجات للاستلام', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Text('${_products.length} منتج', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary))),
          ]),
          const SizedBox(height: 16),
          Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
          const SizedBox(height: 12),
          ...List.generate(_products.length, (i) {
            final p = _products[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Container(width: 36, height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                  child: Center(child: Text('${p['qty']}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p['name'], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textColor)),
                  if ((p['type'] ?? '').isNotEmpty) Text(p['type'], style: TextStyle(fontSize: 11, color: subtleColor)),
                ])),
                Icon(Icons.check_circle_outline, size: 18, color: Colors.grey[400]),
              ]),
            ).animate().fadeIn(delay: (300 + i * 60).ms);
          }),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildArrivedButton(bool isDark, Color cardBg) {
    return SizedBox(
      width: double.infinity, height: 56,
      child: ElevatedButton.icon(
        onPressed: () => _showBarcodeDialog(),
        icon: const Icon(Icons.storefront, size: 22, color: Colors.white),
        label: const Text('وصلت للتاجر', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4, shadowColor: AppColors.primary.withOpacity(0.3),
        ),
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0);
  }

  void _showBarcodeDialog() {
    _barcodeDialogOpen = true;
    _startPolling();

    showModalBottomSheet(
      context: context, isDismissible: true, enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: const EdgeInsets.all(28),
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 16),
                    const Text('باركود الاستلام من التاجر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('اعرض هذا الباركود للتاجر لتأكيد الاستلام', style: TextStyle(fontSize: 12, color: Colors.grey[600]), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: QrImageView(data: _pickupBarcodeData, version: QrVersions.auto, size: 160, gapless: true),
                    ),
                    const SizedBox(height: 8),
                    Text(widget.order['id'] ?? '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey[400])),
                        const SizedBox(width: 8),
                        Text('في انتظار مسح الباركود...', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('إغلاق', style: TextStyle(color: Colors.grey))),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _barcodeDialogOpen = false;
      _stopPolling();
    });
  }

  void _makeCall() async {
    final url = Uri.parse('tel:$_storePhone');
    try { await launchUrl(url); } catch (_) {}
  }

  void _openMapToStore() async {
    final storeLat = widget.order['storeLat'] ?? 15.5007;
    final storeLng = widget.order['storeLng'] ?? 32.5599;
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$storeLat,$storeLng&travelmode=driving');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }

  void _openWhatsApp() async {
    String phone = _storePhone.replaceAll('+', '');
    if (phone.startsWith('0')) phone = '249${phone.substring(1)}';
    final url = Uri.parse('https://wa.me/$phone');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }
}
