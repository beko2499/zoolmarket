const router = require('express').Router();
const ratingController = require('../controllers/ratingController');
const { auth } = require('../middleware/auth');

// Get a user's rating for a merchant
router.get('/:merchantId/:userId', ratingController.getRating);

// Submit a rating (requires auth)
router.post('/', auth, ratingController.submitRating);

module.exports = router;
