const router = require('express').Router();
const orderController = require('../controllers/orderController');
const { auth } = require('../middleware/auth');

router.use(auth); // All order routes require auth

router.post('/', orderController.createOrder);
router.get('/user', orderController.getUserOrders);
router.get('/merchant', orderController.getMerchantOrders);
router.get('/delivery', orderController.getAvailableDeliveryOrders);
router.get('/courier', orderController.getCourierOrders);
router.get('/:id', orderController.getOrder);
router.put('/:id', orderController.updateOrder);
router.post('/verify-barcode', orderController.verifyBarcode);
router.post('/verify-pin', orderController.verifyPin);
router.post('/:id/cancel', orderController.cancelOrder);
router.post('/:id/rate', orderController.rateOrder);

module.exports = router;
