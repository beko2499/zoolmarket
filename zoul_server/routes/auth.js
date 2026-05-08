const router = require('express').Router();
const authController = require('../controllers/authController');
const { auth } = require('../middleware/auth');

// OTP-based registration
router.post('/send-otp', authController.sendOtp);
router.post('/verify-otp', authController.verifyOtp);

// Login with phone + password
router.post('/login', authController.login);

// Get current user (requires auth)
router.get('/me', auth, authController.getMe);

// Update profile
router.put('/profile', auth, authController.updateProfile);

// Get any user's public profile by ID
router.get('/user/:id', authController.getUser);

// Forgot password
router.post('/forgot-password', authController.forgotPassword);
router.post('/reset-password', authController.resetPassword);
router.post('/verify-and-update', authController.verifyAndUpdate);

// Courier location update
router.put('/courier-location', auth, authController.updateCourierLocation);

// Search merchants by store name
router.get('/merchants/search', authController.searchMerchants);

module.exports = router;
