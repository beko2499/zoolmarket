import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../shared/providers/orders_provider.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة مسح الباركود للتاجر
class MerchantScannerScreen extends StatefulWidget {
  const MerchantScannerScreen({super.key});

  @override
  State<MerchantScannerScreen> createState() => _MerchantScannerScreenState();
}

class _MerchantScannerScreenState extends State<MerchantScannerScreen> {
  MobileScannerController? _scannerController;
  bool _isProcessing = false;
  String? _scannedCode;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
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
      debugPrint('Scanned barcode: $barcode');
      debugPrint('Merchant ID: ${user.uid}');

      bool verified = false;
      String successMessage = '';

      // التحقق من نوع الباركود
      if (barcode.startsWith('COURIER_PICKUP:')) {
        // باركود استلام المندوب
        verified = await ordersProvider.verifyCourierPickupBarcode(
          barcode,
          user.uid,
        );
        successMessage = 'تم تسليم الطلب للمندوب بنجاح!';
      } else if (barcode.startsWith('PICKUP:')) {
        // باركود الاستلام الذاتي للمستخدم
        verified = await ordersProvider.verifyPickupBarcode(
          barcode,
          user.uid,
        );
        successMessage = 'تم تأكيد استلام الطلب بنجاح!';
      } else {
        throw Exception('نوع الباركود غير معروف');
      }

      if (verified) {
        if (mounted) {
                    TopSnackBar.success(context, successMessage);
          context.pop();
        }
      } else {
        // عرض رسالة الخطأ الفعلية من المزود
        final errorMsg = ordersProvider.error ?? 'الباركود غير صحيح';
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        // إعادة تعيين للسماح بمسح جديد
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
        title: const Text('مسح باركود الاستلام'),
        actions: [
          IconButton(
            onPressed: () => _scannerController?.toggleTorch(),
            icon: const Icon(Icons.flashlight_on),
          ),
          IconButton(
            onPressed: () => _scannerController?.switchCamera(),
            icon: const Icon(Icons.cameraswitch),
          ),
        ],
      ),
      body: Column(
        children: [
          // تعليمات
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.info.withOpacity(0.1),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.info),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'قم بمسح الباركود الذي يظهره العميل لتأكيد استلام الطلب',
                    style: TextStyle(color: AppColors.info),
                  ),
                ),
              ],
            ),
          ),

          // الكاميرا
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: _onDetect,
                ),

                // إطار المسح
                Center(
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _isProcessing 
                            ? AppColors.success 
                            : Colors.white,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),

                // مؤشر المعالجة
                if (_isProcessing)
                  Container(
                    color: Colors.black54,
                    child: const LoadingIndicator(
                      message: 'جاري التحقق...',
                    ),
                  ),
              ],
            ),
          ),

          // الجزء السفلي
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    size: 60,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'وجه الكاميرا نحو الباركود',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'سيتم التعرف على الباركود تلقائياً',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
