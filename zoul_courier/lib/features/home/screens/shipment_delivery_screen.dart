import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';
import 'shipment_pickup_screen.dart';
import 'shipment_complete_screen.dart';

/// شاشة توصيل الإرسالية
class ShipmentDeliveryScreen extends StatefulWidget {
  final Map<String, dynamic> shipment;
  const ShipmentDeliveryScreen({super.key, required this.shipment});

  @override
  State<ShipmentDeliveryScreen> createState() => _ShipmentDeliveryScreenState();
}

class _ShipmentDeliveryScreenState extends State<ShipmentDeliveryScreen> {
  bool _isUpdating = false;
  Timer? _pollTimer;
  bool _barcodeDialogOpen = false;

  String get _deliveryBarcodeData {
    final mongoId = widget.shipment['_id'] ?? '';
    final shipmentId = widget.shipment['shipmentId'] ?? '';
    return 'SHIPMENT_DELIVERY:$mongoId:$shipmentId';
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkShipmentStatus());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _checkShipmentStatus() async {
    if (!mounted || !_barcodeDialogOpen) return;
    final id = widget.shipment['_id'] ?? '';
    if (id.isEmpty) return;

    final result = await ApiService.get('/shipments/$id');
    if (!mounted || !_barcodeDialogOpen) return;

    if (result['success'] == true) {
      final shipment = result['shipment'] as Map<String, dynamic>? ?? {};
      if (shipment['status'] == 'delivered') {
        _stopPolling();
        _barcodeDialogOpen = false;
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ShipmentCompleteScreen(shipment: {
              ...widget.shipment,
              ...shipment,
            }),
          ),
        );
      }
    }
  }

  Future<void> _goBackToPickup() async {
    setState(() => _isUpdating = true);
    final result = await ApiService.put('/shipments/${widget.shipment['_id']}/status', body: {
      'status': 'accepted',
    });
    if (!mounted) return;
    setState(() => _isUpdating = false);

    if (result['success'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ShipmentPickupScreen(shipment: {
            ...widget.shipment,
            ...(result['shipment'] as Map<String, dynamic>? ?? {}),
          }),
        ),
      );
    } else {
      TopSnackBar.error(context, result['error'] ?? 'فشل تحديث الحالة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    final shipmentImage = widget.shipment['image'] ?? '';

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
              child: Column(
                children: [
                  _buildStepIndicator(isDark),
                  const SizedBox(height: 24),

                  // صورة الإرسالية
                  if (shipmentImage.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: CachedNetworkImage(
                        imageUrl: shipmentImage,
                        fit: BoxFit.cover, width: double.infinity, height: 180,
                        placeholder: (_, __) => Container(height: 180, color: isDark ? Colors.grey[800] : Colors.grey[200],
                          child: const Center(child: CircularProgressIndicator())),
                        errorWidget: (_, __, ___) => Container(height: 180, color: isDark ? Colors.grey[800] : Colors.grey[200],
                          child: Icon(Icons.broken_image, size: 48, color: Colors.grey[400])),
                      ),
                    ).animate().fadeIn(),

                  if (shipmentImage.isNotEmpty) const SizedBox(height: 16),

                  // زر عرض المسار للتوصيل
                  _buildContactButtons(isDark),
                  const SizedBox(height: 20),

                  // تفاصيل الإرسالية
                  _buildShipmentDetails(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // أزرار الأسفل
            Positioned(
              bottom: 24, left: 20, right: 20,
              child: _buildBottomButtons(isDark),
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

  Widget _buildContactButtons(bool isDark) {
    return SizedBox(
      width: double.infinity,
      child: _contactButton(
        icon: Icons.map_outlined, label: 'عرض المسار إلى موقع التوصيل', color: const Color(0xFF4285F4),
        onTap: () => _openMap(widget.shipment['deliveryLatitude'], widget.shipment['deliveryLongitude']),
      ),
    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.05);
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
          border: Border.all(color: color.withOpacity(0.2)),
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

  Widget _buildShipmentDetails(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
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
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFE65100).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.inventory_2_outlined, color: Color(0xFFE65100), size: 20)),
            const SizedBox(width: 10),
            Text('تفاصيل الإرسالية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
          ]),
          const SizedBox(height: 16),
          Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
          const SizedBox(height: 12),
          _infoRow(Icons.person_outline, 'المرسل', widget.shipment['senderName'] ?? '', textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.description_outlined, 'الوصف', widget.shipment['description'] ?? '', textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.flag_outlined, 'موقع التوصيل', '${widget.shipment['deliveryCity'] ?? ''} - ${widget.shipment['deliveryAddress'] ?? ''}', textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.attach_money, 'السعر', '${widget.shipment['agreedPrice'] ?? widget.shipment['proposedPrice'] ?? 0} ج.س', textColor, subtleColor),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05);
  }

  Widget _infoRow(IconData icon, String label, String value, Color textColor, Color subtleColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: subtleColor),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(fontSize: 13, color: subtleColor)),
        Expanded(child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor))),
      ],
    );
  }

  Widget _buildBottomButtons(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // زر لم استلم بعد
        SizedBox(
          width: double.infinity, height: 48,
          child: OutlinedButton.icon(
            onPressed: _isUpdating ? null : _goBackToPickup,
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('لم أستلم الإرسالية بعد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // زر وصلت لموقع التوصيل
        SizedBox(
          width: double.infinity, height: 56,
          child: ElevatedButton.icon(
            onPressed: _isUpdating ? null : _showBarcodeDialog,
            icon: const Icon(Icons.qr_code_2, size: 22, color: Colors.white),
            label: const Text('وصلت لموقع التوصيل / تسليم', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4, shadowColor: AppColors.primary.withOpacity(0.3),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2);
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
                  const Text('باركود تسليم الإرسالية', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('اعرض هذا الباركود للمستلم لتأكيد التسليم', style: TextStyle(fontSize: 12, color: Colors.grey[600]), textAlign: TextAlign.center),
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
                  Center(child: Text(widget.shipment['shipmentId'] ?? '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[600]))),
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
                        final result = await ApiService.post('/shipments/verify-pin', body: {
                          'pin': pin,
                          'shipmentId': widget.shipment['_id'] ?? widget.shipment['id'],
                        });
                        if (result['success'] == true) {
                          if (mounted) {
                            Navigator.pushReplacement(context, MaterialPageRoute(
                              builder: (_) => ShipmentCompleteScreen(shipment: widget.shipment),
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

  void _openMap(dynamic lat, dynamic lng) async {
    final la = lat ?? 15.5007;
    final ln = lng ?? 32.5599;
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$la,$ln&travelmode=driving');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }
}
