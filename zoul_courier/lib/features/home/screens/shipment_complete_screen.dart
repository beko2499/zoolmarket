import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import '../../../core/constants/app_colors.dart';

/// شاشة اكتمال الإرسالية 🎉
class ShipmentCompleteScreen extends StatefulWidget {
  final Map<String, dynamic> shipment;
  const ShipmentCompleteScreen({super.key, required this.shipment});

  @override
  State<ShipmentCompleteScreen> createState() => _ShipmentCompleteScreenState();
}

class _ShipmentCompleteScreenState extends State<ShipmentCompleteScreen> with TickerProviderStateMixin {
  late final AnimationController _lottieController;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get s => widget.shipment;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final subtleColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    final deliveryFee = s['agreedPrice'] ?? s['proposedPrice'] ?? 0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // أنيميشن النجاح
              ClipRect(
                child: SizedBox(
                  width: 180, height: 150,
                  child: Transform.scale(
                    scale: 1.6,
                    child: Lottie.asset(
                      'assets/images/registration/complete.json',
                      controller: _lottieController,
                      fit: BoxFit.contain,
                      onLoaded: (composition) {
                        _lottieController.duration = composition.duration;
                        _lottieController.animateTo(0.70);
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // سعر التوصيل
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$deliveryFee', style: const TextStyle(fontSize: 52, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  const SizedBox(width: 8),
                  Text('ج.س', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.primary.withOpacity(0.7))),
                ],
              ).animate().fadeIn(delay: 400.ms).scale(begin: const Offset(0.8, 0.8)),

              const SizedBox(height: 6),
              Text('تمت إضافتها لمحفظتك', style: TextStyle(fontSize: 15, color: subtleColor)).animate().fadeIn(delay: 500.ms),

              const SizedBox(height: 28),

              // تفاصيل الإرسالية
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06), blurRadius: 12)],
                ),
                child: Column(
                  children: [
                    _detailRow(Icons.receipt_outlined, 'رقم الإرسالية', s['shipmentId'] ?? '', textColor, subtleColor),
                    _divider(isDark),
                    _detailRow(Icons.person_outline, 'المرسل', s['senderName'] ?? '', textColor, subtleColor),
                    _divider(isDark),
                    _detailRow(Icons.description_outlined, 'الوصف', s['description'] ?? '', textColor, subtleColor),
                    _divider(isDark),
                    _detailRow(Icons.location_on_outlined, 'من', s['pickupCity'] ?? '', textColor, subtleColor),
                    _divider(isDark),
                    _detailRow(Icons.flag_outlined, 'إلى', s['deliveryCity'] ?? '', textColor, subtleColor),
                  ],
                ),
              ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.05),

              const SizedBox(height: 28),

              // زر العودة
              SizedBox(
                width: double.infinity, height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  icon: const Icon(Icons.home_outlined, size: 22, color: Colors.white),
                  label: const Text('العودة للرئيسية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4, shadowColor: AppColors.primary.withOpacity(0.3),
                  ),
                ),
              ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.1),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Divider(color: isDark ? Colors.grey[700] : Colors.grey[200], height: 1),
    );
  }

  Widget _detailRow(IconData icon, String label, String value, Color textColor, Color subtleColor) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 13, color: subtleColor)),
        const SizedBox(width: 8),
        Expanded(child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor), textAlign: TextAlign.left, overflow: TextOverflow.ellipsis, maxLines: 1)),
      ],
    );
  }
}
