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
import 'order_complete_screen.dart';

/// شاشة توصيل الطلب للعميل
class OrderDeliveryScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OrderDeliveryScreen({super.key, required this.order});

  @override
  State<OrderDeliveryScreen> createState() => _OrderDeliveryScreenState();
}

class _OrderDeliveryScreenState extends State<OrderDeliveryScreen> {
  // المنتجات الحقيقية من بيانات الطلب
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

  // رقم هاتف المستخدم الحقيقي
  String get _customerPhone => widget.order['customerPhone'] ?? '';

  // باركود التسليم الحقيقي
  String get _deliveryBarcodeData {
    final mongoId = widget.order['_id'] ?? '';
    final orderId = widget.order['id'] ?? '';
    return 'COURIER_DELIVERY:$mongoId:$orderId';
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

  /// بدء ال polling لمراقبة تغير حالة الطلب
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkOrderStatus());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// التحقق من حالة الطلب - هل تم مسح الباركود؟
  Future<void> _checkOrderStatus() async {
    if (!mounted || !_barcodeDialogOpen) return;

    final orderId = widget.order['_id'] ?? '';
    if (orderId.isEmpty) return;

    final result = await ApiService.get('/orders/$orderId');
    if (!mounted || !_barcodeDialogOpen) return;

    if (result['success'] == true) {
      final order = result['order'] as Map<String, dynamic>? ?? {};
      final status = order['status'] ?? '';

      // إذا تغيرت الحالة إلى delivered يعني تم مسح الباركود
      if (status == 'delivered') {
        _stopPolling();
        _barcodeDialogOpen = false;
        Navigator.of(context).pop(); // إغلاق الـ dialog
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderCompleteScreen(order: {
              ...widget.order,
              ...order,
            }),
          ),
        );
      }
    }
  }

  /// التحقق من الباركود وإكمال الطلب (احتياطي)
  Future<void> _verifyDeliveryBarcode() async {
    setState(() => _isVerifying = true);

    final result = await ApiService.post('/orders/verify-barcode', body: {
      'barcode': _deliveryBarcodeData,
      'type': 'courier_delivery',
    });

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (result['success'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderCompleteScreen(order: widget.order),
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
                  _buildCustomerProfile(isDark, textColor, cardBg, subtleColor),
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
        _stepDot('الاستلام', true, true),
        Expanded(child: Container(height: 2, color: AppColors.primary)),
        _stepDot('التوصيل', true, false),
        Expanded(child: Container(height: 2, color: isDark ? Colors.grey[700] : Colors.grey[300])),
        _stepDot('مكتمل', false, false),
      ],
    ).animate().fadeIn();
  }

  Widget _stepDot(String label, bool isActive, bool isDone) {
    return Column(
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(color: isActive ? AppColors.primary : Colors.grey[400], shape: BoxShape.circle),
          child: Icon(isDone ? Icons.check : (isActive ? Icons.delivery_dining : Icons.circle_outlined), color: Colors.white, size: 14),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? AppColors.primary : Colors.grey)),
      ],
    );
  }

  Widget _buildCustomerProfile(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Column(
      children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.1), shape: BoxShape.circle,
            border: Border.all(color: AppColors.secondary.withOpacity(0.3), width: 3),
            boxShadow: [BoxShadow(color: AppColors.secondary.withOpacity(0.15), blurRadius: 20, spreadRadius: 2)],
          ),
          child: ClipOval(
            child: (widget.order['userProfileImage'] ?? '').isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: widget.order['userProfileImage'],
                    fit: BoxFit.cover, width: 100, height: 100,
                    placeholder: (_, __) => const Icon(Icons.person, color: AppColors.secondary, size: 48),
                    errorWidget: (_, __, ___) => const Icon(Icons.person, color: AppColors.secondary, size: 48),
                  )
                : const Icon(Icons.person, color: AppColors.secondary, size: 48),
          ),
        ).animate().scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms),
        const SizedBox(height: 14),
        Text(widget.order['customerName'] ?? 'العميل', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_on_outlined, size: 16, color: subtleColor),
            const SizedBox(width: 4),
            Flexible(child: Text(widget.order['customerArea'] ?? widget.order['area'] ?? '', style: TextStyle(fontSize: 13, color: subtleColor), textAlign: TextAlign.center)),
          ],
        ).animate().fadeIn(delay: 150.ms),
        const SizedBox(height: 10),
        if (_customerPhone.isNotEmpty)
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
                  Text(_customerPhone, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.success)),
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
        Expanded(child: _contactButton(icon: Icons.map_outlined, label: 'عرض المسار', color: const Color(0xFF4285F4), onTap: _openMapToCustomer)),
        const SizedBox(width: 12),
        if (_customerPhone.isNotEmpty)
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
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.inventory_2_outlined, color: AppColors.secondary, size: 20)),
            const SizedBox(width: 10),
            Text('المنتجات للتسليم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Text('${_products.length} منتج', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary))),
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
                  decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                  child: Center(child: Text('${p['qty']}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary)))),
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
        icon: const Icon(Icons.person_pin_circle, size: 22, color: Colors.white),
        label: const Text('وصلت للعميل', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4, shadowColor: AppColors.secondary.withOpacity(0.3),
        ),
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0);
  }

  void _showPinInputDialog() {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إدخال رمز PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('أدخل رمز PIN المكون من 4 أرقام الذي أعطاك إياه المستلم', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 8),
              decoration: InputDecoration(
                hintText: '----',
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.warning, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final pin = pinController.text.trim();
              if (pin.length != 4) {
                TopSnackBar.error(ctx, 'أدخل رمز PIN مكون من 4 أرقام');
                return;
              }
              Navigator.pop(ctx);
              try {
                final result = await ApiService.post('/orders/verify-pin', body: {
                  'pin': pin,
                  'orderId': widget.order['_id'] ?? widget.order['id'],
                });
                if (result['success'] == true) {
                  if (mounted) {
                    Navigator.pushReplacement(context, MaterialPageRoute(
                      builder: (_) => OrderCompleteScreen(order: widget.order),
                    ));
                  }
                } else {
                  if (mounted) TopSnackBar.error(context, result['error'] ?? 'رمز PIN غير صحيح');
                }
              } catch (e) {
                if (mounted) TopSnackBar.error(context, 'خطأ: $e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  void _showBarcodeDialog() {
    _barcodeDialogOpen = true;
    _startPolling();
    final pinController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final maxH = MediaQuery.of(ctx).size.height * 0.8;
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Text('باركود التسليم للعميل', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('اعرض هذا الباركود للعميل لتأكيد التسليم', style: TextStyle(fontSize: 12, color: Colors.grey[600]), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: QrImageView(data: _deliveryBarcodeData, version: QrVersions.auto, size: 140, gapless: true),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(child: Text(widget.order['id'] ?? '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[600]))),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey[400])),
                      const SizedBox(width: 8),
                      Text('في انتظار مسح الباركود...', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: Colors.grey[300]),
                  const SizedBox(height: 8),
                  Center(child: Text('أو أدخل رمز PIN من المستلم', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[700]))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: pinController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
                    decoration: InputDecoration(
                      hintText: '----',
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.warning, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () async {
                      final pin = pinController.text.trim();
                      if (pin.length != 4) {
                        TopSnackBar.error(ctx, 'أدخل 4 أرقام');
                        return;
                      }
                      Navigator.pop(ctx);
                      try {
                        final result = await ApiService.post('/orders/verify-pin', body: {
                          'pin': pin,
                          'orderId': widget.order['_id'] ?? widget.order['id'],
                        });
                        if (result['success'] == true) {
                          if (mounted) {
                            Navigator.pushReplacement(context, MaterialPageRoute(
                              builder: (_) => OrderCompleteScreen(order: widget.order),
                            ));
                          }
                        } else {
                          if (mounted) TopSnackBar.error(context, result['error'] ?? 'رمز PIN غير صحيح');
                        }
                      } catch (e) {
                        if (mounted) TopSnackBar.error(context, 'خطأ: $e');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('تأكيد PIN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                  const SizedBox(height: 6),
                  Center(child: TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('إغلاق', style: TextStyle(color: Colors.grey)))),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      _barcodeDialogOpen = false;
      _stopPolling();
    });
  }



  void _makeCall() async {
    final url = Uri.parse('tel:$_customerPhone');
    try { await launchUrl(url); } catch (_) {}
  }

  void _openMapToCustomer() async {
    final lat = widget.order['customerLat'] ?? 15.5007;
    final lng = widget.order['customerLng'] ?? 32.5599;
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }

  void _openWhatsApp() async {
    String phone = _customerPhone.replaceAll('+', '');
    if (phone.startsWith('0')) phone = '249${phone.substring(1)}';
    final url = Uri.parse('https://wa.me/$phone');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }
}
