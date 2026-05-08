const express = require('express');
const router = express.Router();
const uploadController = require('../controllers/uploadController');
const { auth } = require('../middleware/auth');

// Upload image as Base64 JSON (stored in MongoDB)
router.post('/single', auth, uploadController.uploadSingle);
router.post('/multiple', auth, uploadController.uploadMultiple);

module.exports = router;
