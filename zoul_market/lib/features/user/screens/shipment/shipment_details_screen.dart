import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة تفاصيل الإرسالية
class ShipmentDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> shipment;
  const ShipmentDetailsScreen({super.key, required this.shipment});

  @override
  State<ShipmentDetailsScreen> createState() => _ShipmentDetailsScreenState();
}

class _ShipmentDetailsScreenState extends State<ShipmentDetailsScreen> {
  late Map<String, dynamic> _shipment;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _shipment = Map.from(widget.shipment);
  }

  Future<void> _refreshShipment() async {
    final id = _shipment['_id'] ?? _shipment['id'];
    if (id == null) return;
    final result = await ApiService.get('/shipments/$id');
    if (!mounted) return;
    if (result['success'] == true && result['shipment'] != null) {
      final updated = result['shipment'] as Map<String, dynamic>;
      setState(() {
        _shipment = {..._shipment, ...updated};
      });
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending': return '⏳ في انتظار مندوب';
      case 'accepted': return '✅ تم القبول';
      case 'picked_up': return '🚚 تم الاستلام';
      case 'delivered': return '🎉 تم التوصيل';
      case 'cancelled': return '❌ ملغاة';
      default: return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'accepted': return Colors.blue;
      case 'picked_up': return AppColors.primary;
      case 'delivered': return Colors.green;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _sizeLabel(String size) {
    switch (size) {
      case 'small': return '📦 صغير - ظرف أو علبة صغيرة';
      case 'medium': return '📦 متوسط - صندوق متوسط الحجم';
      case 'large': return '📦 كبير - طرد كبير أو ثقيل';
      default: return size;
    }
  }

  String _vehicleLabel(String size) {
    switch (size) {
      case 'small': return '🏍️ دراجة نارية';
      case 'medium': return '🛣️ ركشة / توك توك';
      case 'large': return '🚗 سيارة';
      default: return '';
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} - ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  Future<void> _cancelShipment() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('إلغاء الإرسالية'),
          ],
        ),
        content: const Text('هل أنت متأكد من إلغاء هذه الإرسالية؟\nلا يمكن التراجع عن هذا الإجراء.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا، تراجع'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('نعم، إلغاء', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isCancelling = true);

    final result = await ApiService.put('/shipments/${_shipment['_id']}/status', body: {
      'status': 'cancelled',
    });

    setState(() => _isCancelling = false);

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() => _shipment['status'] = 'cancelled');
      TopSnackBar.success(context, '✅ تم إلغاء الإرسالية');
      Navigator.of(context).pop(true); // return true to refresh list
    } else {
      TopSnackBar.error(context, '❌ ${result['error'] ?? 'فشل إلغاء الإرسالية'}');
    }
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _ShipmentBarcodeScannerScreen()),
    );
    if (result == null || !mounted) return;

    final verifyResult = await ApiService.post('/shipments/verify-barcode', body: {
      'barcode': result,
    });

    if (!mounted) return;

    if (verifyResult['success'] == true) {
      setState(() => _shipment['status'] = 'delivered');
      TopSnackBar.success(context, '✅ تم تأكيد استلام الإرسالية بنجاح');
      Navigator.of(context).pop(true);
    } else {
      TopSnackBar.error(context, '❌ ${verifyResult['error'] ?? 'فشل التحقق من الباركود'}');
    }
  }

  void _showPinDialog() {
    final pin = _shipment['deliveryPin'] ?? '';
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('رمز PIN للتسليم', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('شارك هذا الرمز مع المندوب لتأكيد التسليم', style: TextStyle(fontSize: 12, color: Colors.grey[600]), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Text(
                  pin.isNotEmpty ? pin : '----',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 12, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (pin.isNotEmpty) {
                      Clipboard.setData(ClipboardData(text: pin));
                                            TopSnackBar.success(ctx, '✅ تم نسخ الرمز');
                    }
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('نسخ الرمز'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final secondaryColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    final borderColor = isDark ? Colors.white12 : Colors.grey[200]!;
    final status = _shipment['status'] ?? 'pending';
    final statusColor = _statusColor(status);
    final shipmentImage = _shipment['image'] ?? '';

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back, color: AppColors.primary, size: 20),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '📦 تفاصيل الإرسالية',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
            ).animate().fadeIn(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),

                    // Status Progress Bar or Cancelled Banner
                    if (status == 'cancelled')
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.cancel, color: Colors.red, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('❌ تم إلغاء الإرسالية',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                                  const SizedBox(height: 4),
                                  Text('تاريخ الإنشاء: ${_formatDate(_shipment['createdAt'])}',
                                    style: TextStyle(fontSize: 12, color: secondaryColor)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn().slideY(begin: -0.1)
                    else
                      _buildStatusStepper(status, isDark, cardColor, borderColor, secondaryColor)
                          .animate().fadeIn().slideY(begin: -0.1),

                    const SizedBox(height: 16),

                    // Shipment Image
                    if (shipmentImage.isNotEmpty)
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: CachedNetworkImage(
                            imageUrl: shipmentImage,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            placeholder: (_, __) => Center(
                              child: CircularProgressIndicator(color: AppColors.primary),
                            ),
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(Icons.broken_image, size: 48, color: Colors.grey[400]),
                            ),
                          ),
                        ),
                      ).animate().fadeIn(delay: 100.ms),

                    if (shipmentImage.isNotEmpty) const SizedBox(height: 16),

                    // Description Card
                    _buildDetailCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      icon: Icons.description_outlined,
                      iconColor: AppColors.primary,
                      title: 'وصف الإرسالية',
                      child: Text(
                        _shipment['description'] ?? '',
                        style: TextStyle(fontSize: 15, color: textColor, height: 1.5),
                      ),
                    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.05),

                    const SizedBox(height: 14),

                    // Route Card
                    _buildDetailCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      icon: Icons.route,
                      iconColor: Colors.blue,
                      title: 'المسار',
                      child: Column(
                        children: [
                          _buildRouteRow(
                            icon: Icons.circle,
                            iconColor: Colors.green,
                            label: 'موقع الاستلام',
                            value: '${_shipment['pickupCity'] ?? ''} - ${_shipment['pickupAddress'] ?? ''}',
                            textColor: textColor,
                            secondaryColor: secondaryColor,
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Column(
                              children: List.generate(3, (_) => Container(
                                width: 2, height: 6,
                                margin: const EdgeInsets.symmetric(vertical: 1),
                                color: Colors.grey[400],
                              )),
                            ),
                          ),
                          _buildRouteRow(
                            icon: Icons.circle,
                            iconColor: Colors.red,
                            label: 'موقع التوصيل',
                            value: '${_shipment['deliveryCity'] ?? ''} - ${_shipment['deliveryAddress'] ?? ''}',
                            textColor: textColor,
                            secondaryColor: secondaryColor,
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05),

                    const SizedBox(height: 14),

                    // Info Card
                    _buildDetailCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      icon: Icons.info_outline,
                      iconColor: Colors.teal,
                      title: 'معلومات الإرسالية',
                      child: Column(
                        children: [
                          _buildInfoRow('📏 الحجم', _sizeLabel(_shipment['size'] ?? 'small'), textColor, secondaryColor),
                          const SizedBox(height: 10),
                          _buildInfoRow('🚗 نوع المركبة', _vehicleLabel(_shipment['size'] ?? 'small'), textColor, secondaryColor),
                          const SizedBox(height: 10),
                          _buildInfoRow('💰 السعر المقترح', '${_shipment['proposedPrice'] ?? 0} ج.س', textColor, secondaryColor),
                          if (_shipment['phone'] != null && (_shipment['phone'] as String).isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _buildInfoRow('📱 رقم التواصل', _shipment['phone'], textColor, secondaryColor),
                          ],
                          if (_shipment['agreedPrice'] != null) ...[
                            const SizedBox(height: 10),
                            _buildInfoRow('🤝 السعر المتفق', '${_shipment['agreedPrice']} ج.س', textColor, secondaryColor),
                          ],
                        ],
                      ),
                    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.05),

                    // Courier Info
                    if (_shipment['courierName'] != null && (_shipment['courierName'] as String).isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _buildDetailCard(
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        icon: Icons.delivery_dining,
                        iconColor: Colors.blue,
                        title: 'المندوب',
                        child: Column(
                          children: [
                            _buildInfoRow('👤 الاسم', _shipment['courierName'] ?? '', textColor, secondaryColor),
                            if (_shipment['courierPhone'] != null && (_shipment['courierPhone'] as String).isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _buildInfoRow('📱 الهاتف', _shipment['courierPhone'], textColor, secondaryColor),
                            ],
                          ],
                        ),
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05),
                    ],

                    const SizedBox(height: 24),

                    // Cancel Button (only if pending)
                    if (status == 'pending')
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _isCancelling ? null : _cancelShipment,
                          icon: _isCancelling
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.cancel_outlined, size: 20),
                          label: Text(_isCancelling ? 'جاري الإلغاء...' : 'إلغاء الإرسالية'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.1),

                    // Scan Barcode & PIN Buttons (only if picked_up)
                    if (status == 'picked_up') ...[
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _scanBarcode,
                                icon: const Icon(Icons.qr_code_scanner, size: 20),
                                label: const Text('مسح الباركود'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _showPinDialog,
                                icon: const Icon(Icons.pin, size: 20),
                                label: const Text('إدخال PIN'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.1),
                    ],

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  int _getStepIndex(String status) {
    switch (status) {
      case 'pending': return 0;
      case 'accepted': return 1;
      case 'picked_up': return 2;
      case 'delivered': return 3;
      default: return 0;
    }
  }

  Widget _buildStatusStepper(String status, bool isDark, Color cardColor, Color borderColor, Color secondaryColor) {
    final currentStep = _getStepIndex(status);
    final steps = [
      {'icon': Icons.hourglass_empty, 'label': 'في انتظار\nمندوب'},
      {'icon': Icons.check_circle_outline, 'label': 'جاري\nالاستلام'},
      {'icon': Icons.local_shipping, 'label': 'في الطريق\nللتوصيل'},
      {'icon': Icons.done_all, 'label': 'تم\nالتوصيل'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Date
          Text(
            'تاريخ الإنشاء: ${_formatDate(_shipment['createdAt'])}',
            style: TextStyle(fontSize: 11, color: secondaryColor),
          ),
          const SizedBox(height: 16),
          // Stepper Row
          Row(
            children: List.generate(steps.length * 2 - 1, (index) {
              // Even = circle step, Odd = line
              if (index.isOdd) {
                final lineStepIndex = index ~/ 2;
                final isCompleted = lineStepIndex < currentStep;
                return Expanded(
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: isCompleted
                          ? Colors.green
                          : (isDark ? Colors.grey[700] : Colors.grey[300]),
                    ),
                  ),
                );
              } else {
                final stepIndex = index ~/ 2;
                final isCompleted = stepIndex < currentStep;
                final isActive = stepIndex == currentStep;
                final stepData = steps[stepIndex];

                final circleColor = isCompleted
                    ? Colors.green
                    : isActive
                        ? AppColors.primary
                        : (isDark ? Colors.grey[700]! : Colors.grey[300]!);

                final iconColor = (isCompleted || isActive)
                    ? Colors.white
                    : (isDark ? Colors.grey[500]! : Colors.grey[400]!);

                return Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: isActive ? 44 : 36,
                      height: isActive ? 44 : 36,
                      decoration: BoxDecoration(
                        color: circleColor,
                        shape: BoxShape.circle,
                        boxShadow: isActive ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ] : null,
                      ),
                      child: Icon(
                        isCompleted ? Icons.check : stepData['icon'] as IconData,
                        color: iconColor,
                        size: isActive ? 22 : 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      stepData['label'] as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: (isActive || isCompleted) ? FontWeight.bold : FontWeight.normal,
                        color: isActive
                            ? AppColors.primary
                            : isCompleted
                                ? Colors.green
                                : (isDark ? Colors.grey[500] : Colors.grey[400]),
                      ),
                    ),
                  ],
                );
              }
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required IconData icon,
    required Color iconColor,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text(title, style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              )),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildRouteRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color textColor,
    required Color secondaryColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 10, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: secondaryColor)),
              const SizedBox(height: 2),
              Text(value, style: TextStyle(fontSize: 14, color: textColor)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, Color textColor, Color secondaryColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: secondaryColor)),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
      ],
    );
  }
}

/// شاشة ماسح الباركود للإرسالية
class _ShipmentBarcodeScannerScreen extends StatefulWidget {
  @override
  State<_ShipmentBarcodeScannerScreen> createState() => _ShipmentBarcodeScannerScreenState();
}

class _ShipmentBarcodeScannerScreenState extends State<_ShipmentBarcodeScannerScreen> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مسح باركود التسليم'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_scanned) return;
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                _scanned = true;
                Navigator.of(context).pop(barcodes.first.rawValue);
              }
            },
          ),
          Center(
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('وجّه الكاميرا نحو باركود المندوب', style: TextStyle(color: Colors.white, fontSize: 14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
