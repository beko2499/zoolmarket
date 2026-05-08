const Notification = require('../models/Notification');
const User = require('../models/User');
const admin = require('firebase-admin');
const path = require('path');

let ioInstance = null;
let fcmInitialized = false;

/**
 * Initialize Firebase Admin SDK
 */
function initFirebase() {
    try {
        const serviceAccountPath = path.join(__dirname, '..', 'firebase-service-account.json');
        const serviceAccount = require(serviceAccountPath);
        admin.initializeApp({
            credential: admin.credential.cert(serviceAccount),
        });
        fcmInitialized = true;
        console.log('🔥 Firebase Admin SDK initialized');
    } catch (error) {
        console.error('⚠️ Firebase Admin SDK init failed:', error.message);
        console.log('⚠️ Push notifications will not work (FCM disabled)');
    }
}

// Initialize Firebase on module load
initFirebase();

/**
 * Initialize the notification service with a Socket.io instance
 */
exports.init = (io) => {
    ioInstance = io;
    console.log('🔔 Notification service initialized');
};

/**
 * Send FCM push notification to a user's device
 */
async function sendPushNotification(userId, title, body, data = {}) {
    if (!fcmInitialized) return;

    try {
        const user = await User.findById(userId).select('fcmToken');
        if (!user?.fcmToken) return;

        // اختيار قناة الإشعار حسب النوع
        const type = data.type || '';
        let channelId = 'zoul_notifications';
        if (type === 'new_order_available' || type === 'new_shipment_available') {
            channelId = 'courier_urgent_v3';
        } else if (type.startsWith('account_') || type === 'registration_submitted') {
            channelId = 'courier_notifications';
        }

        const message = {
            token: user.fcmToken,
            notification: {
                title,
                body,
            },
            data: {
                type: data.type || '',
                orderId: data.orderId || '',
                shipmentId: data.shipmentId || '',
                chatId: data.chatId || '',
                click_action: 'FLUTTER_NOTIFICATION_CLICK',
            },
            android: {
                priority: 'high',
                notification: {
                    channelId,
                    priority: 'max',
                    defaultSound: true,
                },
            },
        };

        await admin.messaging().send(message);
        console.log(`📱 FCM push sent to user ${userId} (channel: ${channelId})`);
    } catch (error) {
        // Token invalid or expired — clear it
        if (error.code === 'messaging/invalid-registration-token' ||
            error.code === 'messaging/registration-token-not-registered') {
            await User.findByIdAndUpdate(userId, { fcmToken: '' });
            console.log(`🗑️ Cleared invalid FCM token for user ${userId}`);
        } else {
            console.log(`⚠️ FCM push failed for user ${userId}:`, error.message);
        }
    }
}

/**
 * Create a notification and emit it via Socket.io + FCM push
 */
exports.createNotification = async (userId, type, title, body, data = {}) => {
    try {
        const notification = await Notification.create({
            userId,
            type,
            title,
            body,
            data,
        });

        // Emit real-time notification via Socket.io
        if (ioInstance) {
            ioInstance.to(`user_${userId}`).emit('newNotification', notification);

            // Also emit unread count update
            const unreadCount = await Notification.countDocuments({ userId, isRead: false });
            ioInstance.to(`user_${userId}`).emit('unreadNotifications', unreadCount);
        }

        // Send FCM push notification (for background/closed app)
        sendPushNotification(userId, title, body, { type, ...data });

        console.log(`🔔 Notification [${type}] → user ${userId}: ${title}`);
        return notification;
    } catch (error) {
        console.error('Create notification error:', error.message);
        return null;
    }
};

/**
 * Send notification using io from request (fallback if service not initialized)
 */
exports.createNotificationWithIO = async (io, userId, type, title, body, data = {}) => {
    try {
        const notification = await Notification.create({
            userId,
            type,
            title,
            body,
            data,
        });

        if (io) {
            io.to(`user_${userId}`).emit('newNotification', notification);
            const unreadCount = await Notification.countDocuments({ userId, isRead: false });
            io.to(`user_${userId}`).emit('unreadNotifications', unreadCount);
        }

        // Send FCM push notification
        sendPushNotification(userId, title, body, { type, ...data });

        console.log(`🔔 Notification [${type}] → user ${userId}: ${title}`);
        return notification;
    } catch (error) {
        console.error('Create notification error:', error.message);
        return null;
    }
};

/**
 * Save FCM token for a user
 */
exports.saveFcmToken = async (userId, fcmToken) => {
    try {
        await User.findByIdAndUpdate(userId, { fcmToken });
        console.log(`📱 FCM token saved for user ${userId}`);
        return true;
    } catch (error) {
        console.error('Save FCM token error:', error.message);
        return false;
    }
};

/**
 * Send broadcast notification to all users matching target roles
 */
exports.sendBroadcastNotification = async (broadcastId) => {
    const BroadcastNotification = require('../models/BroadcastNotification');
    try {
        const broadcast = await BroadcastNotification.findById(broadcastId);
        if (!broadcast || broadcast.status === 'sent' || broadcast.status === 'cancelled') return;

        const notificationType = broadcast.type === 'offer' ? 'broadcast_offer' : 'broadcast_announcement';

        // جلب المستخدمين حسب الفئات المستهدفة
        const users = await User.find({
            role: { $in: broadcast.targetRoles },
            accountStatus: { $in: ['approved', 'guest'] },
        }).select('_id fcmToken').lean();

        console.log(`📢 Broadcasting "${broadcast.title}" to ${users.length} users (roles: ${broadcast.targetRoles.join(', ')})`);

        let sentCount = 0;
        for (const user of users) {
            try {
                // إنشاء إشعار في قاعدة البيانات
                const notification = await Notification.create({
                    userId: user._id.toString(),
                    type: notificationType,
                    title: broadcast.title,
                    body: broadcast.body,
                    data: { imageUrl: broadcast.imageUrl || '' },
                });

                // إرسال عبر Socket.io
                if (ioInstance) {
                    ioInstance.to(`user_${user._id}`).emit('newNotification', notification);
                    const unreadCount = await Notification.countDocuments({ userId: user._id.toString(), isRead: false });
                    ioInstance.to(`user_${user._id}`).emit('unreadNotifications', unreadCount);
                }

                // إرسال FCM push
                if (user.fcmToken) {
                    sendPushNotification(user._id.toString(), broadcast.title, broadcast.body, { type: notificationType });
                }

                sentCount++;
            } catch (e) {
                // تجاهل أخطاء المستخدم الفردي
            }
        }

        // تحديث حالة الإشعار
        broadcast.status = 'sent';
        broadcast.sentAt = new Date();
        broadcast.recipientCount = sentCount;
        await broadcast.save();

        console.log(`✅ Broadcast sent to ${sentCount}/${users.length} users`);
        return sentCount;
    } catch (error) {
        console.error('Broadcast notification error:', error.message);
        return 0;
    }
};

/**
 * Process scheduled notifications that are due
 */
exports.processScheduledNotifications = async () => {
    const BroadcastNotification = require('../models/BroadcastNotification');
    try {
        const now = new Date();
        const dueNotifications = await BroadcastNotification.find({
            status: 'pending',
            scheduledAt: { $ne: null, $lte: now },
        });

        for (const broadcast of dueNotifications) {
            console.log(`⏰ Processing scheduled broadcast: ${broadcast.title}`);
            await exports.sendBroadcastNotification(broadcast._id);
        }

        if (dueNotifications.length > 0) {
            console.log(`⏰ Processed ${dueNotifications.length} scheduled broadcasts`);
        }
    } catch (error) {
        console.error('Process scheduled notifications error:', error.message);
    }
};
