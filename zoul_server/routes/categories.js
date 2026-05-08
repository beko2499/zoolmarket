const router = require('express').Router();
const categoryController = require('../controllers/categoryController');
const { auth, optionalAuth } = require('../middleware/auth');

router.get('/', categoryController.getCategories);
router.post('/', auth, categoryController.createCategory);
router.put('/:id', auth, categoryController.updateCategory);
router.delete('/:id', auth, categoryController.deleteCategory);

module.exports = router;
