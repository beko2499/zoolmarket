const router = require('express').Router();
const walletController = require('../controllers/walletController');
const { auth } = require('../middleware/auth');

router.use(auth);

router.get('/', walletController.getWallet);
router.get('/transactions', walletController.getTransactions);
router.get('/:userId', walletController.getWallet);
router.post('/add', walletController.addBalance);
router.post('/deduct', walletController.deductBalance);
router.post('/lock', walletController.lockAmount);
router.post('/transfer', walletController.transferLocked);

module.exports = router;
