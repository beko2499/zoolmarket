const express = require('express');
const router = express.Router();
const { auth } = require('../middleware/auth');
const notificationController = require('../controllers/notificationController');

// جميع الراوتات تحتاج تسجيل دخول
router.use(auth);

// جلب الإشعارات (مع صفحات)
router.get('/', notificationController.getMyNotifications);

// عدد الإشعارات غير المقروءة
router.get('/unread', notificationController.getUnreadCount);

// تعليم جميع الإشعارات كمقروءة
router.put('/read-all', notificationController.markAllAsRead);

// تعليم إشعار كمقروء
router.put('/:id/read', notificationController.markAsRead);

// حذف إشعار
router.delete('/:id', notificationController.deleteNotification);

// حفظ FCM Token
router.post('/fcm-token', async (req, res) => {
    try {
        const { fcmToken } = req.body;
        if (!fcmToken) return res.status(400).json({ error: 'FCM token مطلوب' });
        const notificationService = require('../services/notificationService');
        await notificationService.saveFcmToken(req.userId, fcmToken);
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: 'فشل حفظ التوكن' });
    }
});

module.exports = router;
