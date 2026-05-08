import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';
import 'shipment_delivery_screen.dart';

/// شاشة استلام الإرسالية من المرسل
class ShipmentPickupScreen extends StatefulWidget {
  final Map<String, dynamic> shipment;
  const ShipmentPickupScreen({super.key, required this.shipment});

  @override
  State<ShipmentPickupScreen> createState() => _ShipmentPickupScreenState();
}

class _ShipmentPickupScreenState extends State<ShipmentPickupScreen> {
  bool _isUpdating = false;

  String get _senderPhone => widget.shipment['phone'] ?? widget.shipment['senderPhone'] ?? '';

  String get _sizeLabel {
    switch (widget.shipment['size'] ?? 'small') {
      case 'small': return '📦 صغير';
      case 'medium': return '📦 متوسط';
      case 'large': return '📦 كبير';
      default: return '';
    }
  }

  String get _vehicleLabel {
    switch (widget.shipment['size'] ?? 'small') {
      case 'small': return '🏍️ دراجة نارية';
      case 'medium': return '🛺 ركشة';
      case 'large': return '🚗 سيارة';
      default: return '';
    }
  }

  Future<void> _markPickedUp() async {
    setState(() => _isUpdating = true);
    final result = await ApiService.put('/shipments/${widget.shipment['_id']}/status', body: {
      'status': 'picked_up',
    });
    if (!mounted) return;
    setState(() => _isUpdating = false);

    if (result['success'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ShipmentDeliveryScreen(shipment: {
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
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
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 200,
                        placeholder: (_, __) => Container(
                          height: 200, color: isDark ? Colors.grey[800] : Colors.grey[200],
                          child: const Center(child: CircularProgressIndicator()),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          height: 200, color: isDark ? Colors.grey[800] : Colors.grey[200],
                          child: Icon(Icons.broken_image, size: 48, color: Colors.grey[400]),
                        ),
                      ),
                    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95)),

                  if (shipmentImage.isNotEmpty) const SizedBox(height: 16),

                  // رقم الهاتف
                  if (_senderPhone.isNotEmpty)
                    GestureDetector(
                      onTap: () => _makeCall(_senderPhone),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.phone, size: 18, color: AppColors.success),
                            const SizedBox(width: 8),
                            Text(_senderPhone, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.success)),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 100.ms),

                  const SizedBox(height: 16),

                  // أزرار المسار والواتساب
                  _buildContactButtons(isDark),
                  const SizedBox(height: 20),

                  // تفاصيل الإرسالية
                  _buildShipmentDetails(isDark, textColor, cardBg, subtleColor),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // زر وصلت واستلمت
            Positioned(
              bottom: 24, left: 20, right: 20,
              child: _buildPickedUpButton(isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator(bool isDark) {
    return Row(
      children: [
        _stepDot('الاستلام', true, false),
        Expanded(child: Container(height: 2, color: isDark ? Colors.grey[700] : Colors.grey[300])),
        _stepDot('التوصيل', false, false),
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
          child: Icon(isDone ? Icons.check : (isActive ? Icons.inventory_2 : Icons.circle_outlined), color: Colors.white, size: 14),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? AppColors.primary : Colors.grey)),
      ],
    );
  }

  Widget _buildContactButtons(bool isDark) {
    return Row(
      children: [
        Expanded(child: _contactButton(
          icon: Icons.map_outlined, label: 'عرض المسار', color: const Color(0xFF4285F4),
          onTap: () => _openMap(widget.shipment['pickupLatitude'], widget.shipment['pickupLongitude']),
        )),
        if (_senderPhone.isNotEmpty) ...[
          const SizedBox(width: 12),
          Expanded(child: _contactButton(
            icon: Icons.chat, label: 'واتساب', color: const Color(0xFF25D366),
            onTap: () => _openWhatsApp(_senderPhone),
          )),
        ],
      ],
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
          _infoRow(Icons.straighten, 'الحجم', _sizeLabel, textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.directions, 'المركبة', _vehicleLabel, textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.location_on_outlined, 'من', '${widget.shipment['pickupCity'] ?? ''} - ${widget.shipment['pickupAddress'] ?? ''}', textColor, subtleColor),
          const SizedBox(height: 10),
          _infoRow(Icons.flag_outlined, 'إلى', '${widget.shipment['deliveryCity'] ?? ''} - ${widget.shipment['deliveryAddress'] ?? ''}', textColor, subtleColor),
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

  Widget _buildPickedUpButton(bool isDark) {
    return SizedBox(
      width: double.infinity, height: 56,
      child: ElevatedButton.icon(
        onPressed: _isUpdating ? null : _markPickedUp,
        icon: _isUpdating
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.check_circle, size: 22, color: Colors.white),
        label: Text(_isUpdating ? 'جاري التحديث...' : 'وصلت واستلمت الإرسالية', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4, shadowColor: AppColors.primary.withOpacity(0.3),
        ),
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2);
  }

  void _makeCall(String phone) async {
    try { await launchUrl(Uri.parse('tel:$phone')); } catch (_) {}
  }

  void _openMap(dynamic lat, dynamic lng) async {
    final la = lat ?? 15.5007;
    final ln = lng ?? 32.5599;
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$la,$ln&travelmode=driving');
    try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
  }

  void _openWhatsApp(String phone) async {
    String p = phone.replaceAll('+', '');
    if (p.startsWith('0')) p = '249${p.substring(1)}';
    try { await launchUrl(Uri.parse('https://wa.me/$p'), mode: LaunchMode.externalApplication); } catch (_) {}
  }
}
