import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/api_service.dart';
import '../../../../shared/providers/wallet_provider.dart';
import 'create_shipment_screen.dart';
import 'shipment_details_screen.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة إرسالياتي
class MyShipmentsScreen extends StatefulWidget {
  final bool embedded;
  const MyShipmentsScreen({super.key, this.embedded = false});

  @override
  State<MyShipmentsScreen> createState() => _MyShipmentsScreenState();
}

class _MyShipmentsScreenState extends State<MyShipmentsScreen> {
  List<Map<String, dynamic>> _shipments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadShipments();
  }

  Future<void> _loadShipments() async {
    setState(() => _isLoading = true);
    final result = await ApiService.get('/shipments/my');
    if (result['success'] == true) {
      _shipments = List<Map<String, dynamic>>.from(result['shipments'] ?? []);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending': return 'في انتظار مندوب';
      case 'accepted': return 'تم القبول';
      case 'picked_up': return 'تم الاستلام';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'ملغاة';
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

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pending': return Icons.hourglass_empty;
      case 'accepted': return Icons.check_circle_outline;
      case 'picked_up': return Icons.local_shipping;
      case 'delivered': return Icons.done_all;
      case 'cancelled': return Icons.cancel_outlined;
      default: return Icons.info_outline;
    }
  }

  String _sizeLabel(String size) {
    switch (size) {
      case 'small': return 'صغير';
      case 'medium': return 'متوسط';
      case 'large': return 'كبير';
      default: return size;
    }
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      return '${date.day}/${date.month}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: widget.embedded ? null : AppBar(
        title: const Text('📦 إرسالياتي'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateShipmentScreen()),
          );
          if (result == true) _loadShipments();
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadShipments,
              child: _shipments.isEmpty
                  ? _buildEmptyState(isDark)
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _shipments.length,
                      itemBuilder: (context, i) => _buildShipmentCard(_shipments[i], isDark, i),
                    ),
            ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.1),
        Center(
          child: Column(
            children: [
              Image.asset(
                'assets/images/empty_shipment.png',
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.local_shipping_outlined, size: 56, color: AppColors.primary.withOpacity(0.5)),
                ),
              ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
              const SizedBox(height: 20),
              Text(
                'لا توجد إرساليات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87),
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 8),
              Text(
                'اضغط + لإنشاء إرسالية جديدة',
                style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[400] : Colors.grey[500]),
              ).animate().fadeIn(delay: 300.ms),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> shipment, bool isDark, int index) {
    final status = shipment['status'] ?? 'pending';
    final color = _statusColor(status);

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ShipmentDetailsScreen(shipment: shipment)),
        );
        if (result == true) _loadShipments();
      },
      child: Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الحالة والوقت
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_statusIcon(status), size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(
                      _statusLabel(status),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                    ),
                  ],
                ),
              ),
              Text(
                _formatTime(shipment['createdAt']),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // الوصف
          Text(
            shipment['description'] ?? '',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),

          // المسار
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: Colors.green),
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
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Icon(Icons.more_vert, size: 14, color: Colors.grey[400]),
          ),
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: Colors.red[400]),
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
          const SizedBox(height: 10),

          // الحجم والسعر
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.straighten, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    _sizeLabel(shipment['size'] ?? 'small'),
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                  ),
                ],
              ),
              Text(
                '${shipment['proposedPrice'] ?? 0} ج.س',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          // اسم المندوب إن وجد
          if (shipment['courierName'] != null && (shipment['courierName'] as String).isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.delivery_dining, size: 14, color: Colors.blue),
                const SizedBox(width: 4),
                Text(
                  'المندوب: ${shipment['courierName']}',
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.blue[300] : Colors.blue[700]),
                ),
              ],
            ),
          ],
          // زر مسح الباركود للاستلام
          if (status == 'picked_up') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _scanBarcode(shipment),
                icon: const Icon(Icons.qr_code_scanner, size: 18, color: Colors.white),
                label: const Text('مسح باركود الاستلام', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ],
      ),
      ),
    ).animate().fadeIn(delay: (100 + index * 80).ms).slideX(begin: 0.05);
  }

  Future<void> _scanBarcode(Map<String, dynamic> shipment) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _BarcodeScannerScreen()),
    );
    if (result == null || !mounted) return;

    // إرسال الباركود للسيرفر للتحقق
    final verifyResult = await ApiService.post('/shipments/verify-barcode', body: {
      'barcode': result,
    });

    if (!mounted) return;

    if (verifyResult['success'] == true) {
      TopSnackBar.success(context, '✅ تم تأكيد استلام الإرسالية بنجاح');
      _loadShipments();
    } else {
      TopSnackBar.error(context, '❌ ${verifyResult['error'] ?? 'فشل التحقق من الباركود'}');
    }
  }
}

/// شاشة ماسح الباركود
class _BarcodeScannerScreen extends StatefulWidget {
  @override
  State<_BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<_BarcodeScannerScreen> {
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
          // إطار المسح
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
