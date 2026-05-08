import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/top_snackbar.dart';
import 'shipment_pickup_screen.dart';
import 'courier_negotiation_chat_screen.dart';

/// شاشة تفاصيل الإرسالية للمندوب
class CourierShipmentDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> shipment;

  const CourierShipmentDetailsScreen({super.key, required this.shipment});

  @override
  State<CourierShipmentDetailsScreen> createState() => _CourierShipmentDetailsScreenState();
}

class _CourierShipmentDetailsScreenState extends State<CourierShipmentDetailsScreen> {
  double _slideProgress = 0.0;
  bool _confirmed = false;

  String get _sizeLabel {
    switch (widget.shipment['size'] ?? 'small') {
      case 'small': return '📦 صغير - ظرف أو علبة صغيرة';
      case 'medium': return '📦 متوسط - صندوق متوسط';
      case 'large': return '📦 كبير - طرد كبير أو ثقيل';
      default: return 'غير محدد';
    }
  }

  String get _vehicleLabel {
    switch (widget.shipment['size'] ?? 'small') {
      case 'small': return '🏍️ دراجة نارية';
      case 'medium': return '🛺 ركشة / توك توك';
      case 'large': return '🚗 سيارة';
      default: return '';
    }
  }

  /// قبول الإرسالية عبر API
  Future<void> _acceptShipment() async {
    final shipmentId = widget.shipment['_id'] ?? '';

    if (shipmentId.isEmpty) {
      TopSnackBar.error(context, 'خطأ: معرف الإرسالية غير موجود');
      return;
    }

    final result = await ApiService.put('/shipments/$shipmentId/accept', body: {});

    if (!mounted) return;

    if (result['success'] == true) {
      TopSnackBar.success(context, 'تم قبول الإرسالية بنجاح ✅');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ShipmentPickupScreen(shipment: {
            ...widget.shipment,
            ...(result['shipment'] as Map<String, dynamic>? ?? {}),
          }),
        ),
      );
    } else {
      TopSnackBar.error(context, result['error'] ?? 'فشل قبول الإرسالية');
      setState(() {
        _confirmed = false;
        _slideProgress = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    const shipmentColor = Color(0xFFE65100);
    final shipmentImage = widget.shipment['image'] ?? '';

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // ===== بطاقة تفاصيل الإرسالية =====
                  _buildShipmentInfoCard(isDark, textColor, cardBg, subtleColor, shipmentColor, shipmentImage),
                  const SizedBox(height: 20),

                  // ===== موقع الاستلام والتوصيل =====
                  _buildRouteSection(isDark, textColor, cardBg, subtleColor, shipmentColor),
                  const SizedBox(height: 20),

                  // ===== ملخص المبالغ + زر المسار =====
                  _buildSummaryCard(isDark, textColor, cardBg, subtleColor),
                ],
              ),
            ),

            // زر الإغلاق
            Positioned(
              top: 12,
              right: 16,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cardBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
                    ],
                  ),
                  child: Icon(Icons.close, color: textColor, size: 22),
                ),
              ).animate().fadeIn(),
            ),

            // ===== زر السحب للتأكيد =====
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: _buildSlideToConfirm(isDark, textColor, cardBg),
            ),
          ],
        ),
      ),
    );
  }

  // ===== بطاقة تفاصيل الإرسالية =====
  Widget _buildShipmentInfoCard(bool isDark, Color textColor, Color cardBg, Color subtleColor, Color shipmentColor, String shipmentImage) {
    final phone = widget.shipment['phone'] ?? widget.shipment['senderPhone'] ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // العنوان
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: shipmentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.inventory_2_rounded, color: shipmentColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text('تفاصيل الإرسالية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textColor)),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
          const SizedBox(height: 14),

          // صورة الإرسالية إن وجدت
          if (shipmentImage.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: CachedNetworkImage(
                imageUrl: shipmentImage,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 160,
                placeholder: (_, __) => Container(
                  height: 160,
                  color: isDark ? Colors.grey[800] : Colors.grey[200],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => Container(
                  height: 160,
                  color: isDark ? Colors.grey[800] : Colors.grey[200],
                  child: Icon(Icons.broken_image, size: 40, color: Colors.grey[400]),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // اسم المرسل
          _infoRow(Icons.person_outline, 'المرسل', widget.shipment['senderName'] ?? 'غير محدد', textColor, subtleColor),
          const SizedBox(height: 10),

          // الوصف
          _infoRow(Icons.description_outlined, 'الوصف', widget.shipment['description'] ?? '', textColor, subtleColor),
          const SizedBox(height: 10),

          // الحجم
          _infoRow(Icons.straighten, 'الحجم', _sizeLabel, textColor, subtleColor),
          const SizedBox(height: 10),

          // نوع المركبة
          _infoRow(Icons.directions, 'المركبة المطلوبة', _vehicleLabel, textColor, subtleColor),

          // رقم الهاتف
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            _infoRow(Icons.phone_outlined, 'رقم التواصل', phone, textColor, subtleColor),
          ],
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.05, end: 0);
  }

  Widget _infoRow(IconData icon, String label, String value, Color textColor, Color subtleColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: subtleColor),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(fontSize: 13, color: subtleColor)),
        Expanded(
          child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor)),
        ),
      ],
    );
  }

  // ===== موقع الاستلام والتوصيل =====
  Widget _buildRouteSection(bool isDark, Color textColor, Color cardBg, Color subtleColor, Color shipmentColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          // موقع الاستلام - يمين
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: shipmentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.location_on, color: shipmentColor, size: 32),
                ),
                const SizedBox(height: 10),
                Text('موقع الاستلام', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(
                  '${widget.shipment['pickupCity'] ?? ''}\n${widget.shipment['pickupAddress'] ?? ''}',
                  style: TextStyle(fontSize: 11, color: subtleColor),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // الخط الفاصل مع سهم
          Column(
            children: [
              Container(
                width: 1,
                height: 40,
                color: isDark ? Colors.grey[700] : Colors.grey[200],
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: shipmentColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward, size: 16, color: shipmentColor),
              ),
              Container(
                width: 1,
                height: 40,
                color: isDark ? Colors.grey[700] : Colors.grey[200],
              ),
            ],
          ),

          // موقع التوصيل - يسار
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.location_on, color: Colors.green, size: 32),
                ),
                const SizedBox(height: 10),
                Text('موقع التوصيل', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(
                  '${widget.shipment['deliveryCity'] ?? ''}\n${widget.shipment['deliveryAddress'] ?? ''}',
                  style: TextStyle(fontSize: 11, color: subtleColor),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05, end: 0);
  }

  // ===== ملخص السعر + زر المسار =====
  Widget _buildSummaryCard(bool isDark, Color textColor, Color cardBg, Color subtleColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text('السعر المقترح', style: TextStyle(fontSize: 14, color: subtleColor)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${widget.shipment['proposedPrice'] ?? 0}', style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(width: 8),
              Text('ج.س', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.primary.withOpacity(0.7))),
            ],
          ),
          const SizedBox(height: 20),
          // أزرار المسار والتفاوض
          Row(
            children: [
              // زر عرض المسار
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _openGoogleMaps,
                    icon: const Icon(Icons.map_outlined, size: 20, color: Colors.white),
                    label: const Text('عرض المسار', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4285F4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // زر التفاوض
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _openNegotiation,
                    icon: const Icon(Icons.chat_outlined, size: 20, color: Colors.white),
                    label: const Text('تفاوض', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7A00),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05, end: 0);
  }

  void _openGoogleMaps() async {
    final pickupLat = widget.shipment['pickupLatitude'] ?? 15.5007;
    final pickupLng = widget.shipment['pickupLongitude'] ?? 32.5599;
    final deliveryLat = widget.shipment['deliveryLatitude'] ?? 15.6150;
    final deliveryLng = widget.shipment['deliveryLongitude'] ?? 32.5340;
    final url = Uri.parse('https://www.google.com/maps/dir/$pickupLat,$pickupLng/$deliveryLat,$deliveryLng');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  /// فتح محادثة التفاوض مع المرسل
  Future<void> _openNegotiation() async {
    final shipmentId = widget.shipment['_id'] ?? '';
    final senderId = widget.shipment['senderId'] ?? '';

    if (shipmentId.isEmpty || senderId.isEmpty) {
      TopSnackBar.error(context, 'خطأ في بيانات الإرسالية');
      return;
    }

    // تحويل بيانات الإرسالية لشكل الطلب المتوقع من شاشة التفاوض
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CourierNegotiationChatScreen(
          order: {
            ...widget.shipment,
            '_id': shipmentId,
            'id': widget.shipment['shipmentId'] ?? '',
            'orderId': widget.shipment['shipmentId'] ?? '',
            'userId': senderId,
            'storeName': widget.shipment['senderName'] ?? 'المرسل',
            'customerName': widget.shipment['senderName'] ?? '',
            'deliveryFee': widget.shipment['agreedPrice'] ?? widget.shipment['proposedPrice'] ?? 0,
            'items': 0,
            'merchantProfileImage': '',
          },
        ),
      ),
    );
  }

  // ===== زر السحب للتأكيد =====
  Widget _buildSlideToConfirm(bool isDark, Color textColor, Color cardBg) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double buttonPadding = 5.0;
        final maxSlide = constraints.maxWidth - 70 + buttonPadding;
        return Container(
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)]),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // النص مع تأثير الإيحاء
              Center(
                child: AnimatedOpacity(
                  opacity: _slideProgress > 0.3 ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.5), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, curve: Curves.easeInOut),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.7), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 100.ms, curve: Curves.easeInOut),
                      const SizedBox(width: 8),
                      const Text('اسحب لقبول الإرسالية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.7), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 200.ms, curve: Curves.easeInOut),
                      Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.5), size: 18)
                          .animate(onPlay: (c) => c.repeat())
                          .moveX(begin: 6, end: -6, duration: 800.ms, delay: 300.ms, curve: Curves.easeInOut),
                    ],
                  ),
                ),
              ),

              // الزر المتحرك
              AnimatedPositioned(
                duration: _confirmed ? const Duration(milliseconds: 300) : Duration.zero,
                left: _confirmed ? maxSlide : buttonPadding + (_slideProgress * (maxSlide - buttonPadding)),
                top: 5,
                child: GestureDetector(
                  onHorizontalDragUpdate: _confirmed ? null : (details) {
                    setState(() {
                      _slideProgress += details.delta.dx / maxSlide;
                      _slideProgress = _slideProgress.clamp(0.0, 1.0);
                    });
                  },
                  onHorizontalDragEnd: _confirmed ? null : (details) {
                    if (_slideProgress > 0.75) {
                      setState(() {
                        _confirmed = true;
                        _slideProgress = 1.0;
                      });
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) _acceptShipment();
                      });
                    } else {
                      setState(() => _slideProgress = 0.0);
                    }
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6),
                      ],
                    ),
                    child: Icon(
                      _confirmed ? Icons.check : Icons.arrow_back,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3, end: 0);
      },
    );
  }
}
