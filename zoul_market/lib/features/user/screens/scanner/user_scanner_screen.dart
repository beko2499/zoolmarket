import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة ماسح الباركود للمستخدم - لتأكيد استلام الطلب من المندوب
class UserScannerScreen extends StatefulWidget {
  const UserScannerScreen({super.key});

  @override
  State<UserScannerScreen> createState() => _UserScannerScreenState();
}

class _UserScannerScreenState extends State<UserScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  String? _scannedCode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || capture.barcodes.isEmpty) return;

    final barcode = capture.barcodes.first.rawValue;
    if (barcode == null || barcode == _scannedCode) return;

    setState(() {
      _isProcessing = true;
      _scannedCode = barcode;
    });

    try {
      final ordersProvider = context.read<OrdersProvider>();
      final user = context.read<AuthProvider>().user;

      if (user == null) throw Exception('المستخدم غير مسجل');

      // طباعة للتصحيح
      debugPrint('User scanned barcode: $barcode');

      // التحقق من نوع الباركود
      if (barcode.startsWith('DELIVERY:') || barcode.startsWith('COURIER_DELIVERY:')) {
        // باركود تسليم الطلب للمستخدم (من التاجر أو المندوب)
        final type = barcode.startsWith('COURIER_DELIVERY:') ? 'courier_delivery' : 'delivery';
        final verified = await ordersProvider.verifyDeliveryBarcode(
          barcode,
          user.uid,
          type: type,
        );

        if (verified) {
          if (mounted) {
                        TopSnackBar.success(context, 'تم تأكيد استلام الطلب بنجاح! 🎉');
            context.pop();
          }
        } else {
          final errorMsg = ordersProvider.error ?? 'الباركود غير صحيح';
          throw Exception(errorMsg);
        }
      } else {
        throw Exception('هذا الباركود غير مخصص لاستلام الطلبات');
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          setState(() => _scannedCode = null);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استلام الطلب'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // الماسح
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          // تراكب للتوجيه
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
            ),
            child: Center(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary, width: 3),
                  borderRadius: BorderRadius.circular(24),
                  color: Colors.transparent,
                ),
                child: Stack(
                  children: [
                    // زوايا ملونة
                    ..._buildCorners(),
                    // نص التعليمات
                    const Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Text(
                        'امسح باركود التسليم من المندوب',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // مؤشر التحميل
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildCorners() {
    const double size = 30;
    const double thickness = 4;
    const color = AppColors.success;

    return [
      // أعلى يسار
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: size,
          height: thickness,
          color: color,
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: size,
          color: color,
        ),
      ),
      // أعلى يمين
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: size,
          height: thickness,
          color: color,
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: size,
          color: color,
        ),
      ),
      // أسفل يسار
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: size,
          height: thickness,
          color: color,
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: size,
          color: color,
        ),
      ),
      // أسفل يمين
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: size,
          height: thickness,
          color: color,
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: size,
          color: color,
        ),
      ),
    ];
  }
}
