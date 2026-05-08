const router = require('express').Router();
const adminController = require('../controllers/adminController');
const { auth } = require('../middleware/auth');

// Admin login (no auth required)
router.post('/login', adminController.login);

// All routes below require auth
router.use(auth);

// Dashboard
router.get('/stats', adminController.getStats);

// Users management
router.get('/users', adminController.getUsers);
router.put('/users/:id', adminController.updateUser);
router.put('/users/:id/verify-products', adminController.verifyMerchantProducts);

// Orders management
router.get('/orders', adminController.getOrders);
router.put('/orders/:id', adminController.updateOrder);

// Shipments management
router.get('/shipments', adminController.getShipments);

// Wallets
router.get('/wallets/search', adminController.searchWallet);
router.post('/wallets/recharge', adminController.rechargeWallet);

// Broadcast notifications
router.post('/broadcasts', adminController.createBroadcast);
router.get('/broadcasts', adminController.getBroadcasts);
router.delete('/broadcasts/:id', adminController.deleteBroadcast);

module.exports = router;
