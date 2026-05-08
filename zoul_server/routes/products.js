const router = require('express').Router();
const productController = require('../controllers/productController');
const { auth, optionalAuth } = require('../middleware/auth');

// Public routes
router.get('/', optionalAuth, productController.getProducts);
router.get('/:id', productController.getProduct);
router.get('/merchant/:merchantId', productController.getMerchantProducts);

// Protected routes
router.post('/', auth, productController.createProduct);
router.put('/:id', auth, productController.updateProduct);
router.delete('/:id', auth, productController.deleteProduct);

module.exports = router;
