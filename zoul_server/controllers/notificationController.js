const Notification = require('../models/Notification');

// جلب إشعارات المستخدم الحالي (مع صفحات)
exports.getMyNotifications = async (req, res) => {
    try {
        const page = parseInt(req.query.page) || 1;
        const limit = parseInt(req.query.limit) || 20;
        const skip = (page - 1) * limit;

        const [notifications, total] = await Promise.all([
            Notification.find({ userId: req.userId })
                .sort({ createdAt: -1 })
                .skip(skip)
                .limit(limit),
            Notification.countDocuments({ userId: req.userId }),
        ]);

        res.json({
            success: true,
            notifications,
            pagination: {
                page,
                limit,
                total,
                pages: Math.ceil(total / limit),
            },
        });
    } catch (error) {
        console.error('Get notifications error:', error);
        res.status(500).json({ error: 'فشل جلب الإشعارات' });
    }
};

// عدد الإشعارات غير المقروءة
exports.getUnreadCount = async (req, res) => {
    try {
        const count = await Notification.countDocuments({ userId: req.userId, isRead: false });
        res.json({ success: true, count });
    } catch (error) {
        console.error('Get unread count error:', error);
        res.status(500).json({ error: 'فشل جلب عدد الإشعارات' });
    }
};

// تعليم إشعار كمقروء
exports.markAsRead = async (req, res) => {
    try {
        const notification = await Notification.findOneAndUpdate(
            { _id: req.params.id, userId: req.userId },
            { isRead: true },
            { new: true }
        );
        if (!notification) {
            return res.status(404).json({ error: 'الإشعار غير موجود' });
        }
        res.json({ success: true, notification });
    } catch (error) {
        console.error('Mark as read error:', error);
        res.status(500).json({ error: 'فشل تحديث الإشعار' });
    }
};

// تعليم جميع الإشعارات كمقروءة
exports.markAllAsRead = async (req, res) => {
    try {
        await Notification.updateMany(
            { userId: req.userId, isRead: false },
            { isRead: true }
        );
        res.json({ success: true, message: 'تم تعليم جميع الإشعارات كمقروءة' });
    } catch (error) {
        console.error('Mark all as read error:', error);
        res.status(500).json({ error: 'فشل تحديث الإشعارات' });
    }
};

// حذف إشعار
exports.deleteNotification = async (req, res) => {
    try {
        const notification = await Notification.findOneAndDelete({
            _id: req.params.id,
            userId: req.userId,
        });
        if (!notification) {
            return res.status(404).json({ error: 'الإشعار غير موجود' });
        }
        res.json({ success: true, message: 'تم حذف الإشعار' });
    } catch (error) {
        console.error('Delete notification error:', error);
        res.status(500).json({ error: 'فشل حذف الإشعار' });
    }
};
