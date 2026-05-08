const router = require('express').Router();
const { auth } = require('../middleware/auth');
const shipmentController = require('../controllers/shipmentController');

// إنشاء إرسالية
router.post('/', auth, shipmentController.createShipment);

// إرسالياتي (المستخدم)
router.get('/my', auth, shipmentController.getMyShipments);

// الإرساليات المتاحة (المندوب)
router.get('/available', auth, shipmentController.getAvailableShipments);

// إرساليات المندوب
router.get('/courier', auth, shipmentController.getCourierShipments);

// جلب إرسالية واحدة
router.get('/:id', auth, shipmentController.getShipment);

// قبول إرسالية
router.put('/:id/accept', auth, shipmentController.acceptShipment);

// تحديث حالة
router.put('/:id/status', auth, shipmentController.updateShipmentStatus);

// التحقق من باركود تسليم الإرسالية
router.post('/verify-barcode', auth, shipmentController.verifyShipmentBarcode);

// التحقق من رمز PIN للتسليم
router.post('/verify-pin', auth, shipmentController.verifyShipmentPin);

module.exports = router;
