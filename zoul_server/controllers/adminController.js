const User = require('../models/User');
const Order = require('../models/Order');
const Product = require('../models/Product');
const Transaction = require('../models/Transaction');
const Shipment = require('../models/Shipment');
const jwt = require('jsonwebtoken');
const config = require('../config/config');
const notificationService = require('../services/notificationService');

// Admin login (email + password)
exports.login = async (req, res) => {
    try {
        const { email, password } = req.body;
        if (!email || !password) {
            return res.status(400).json({ error: 'البريد وكلمة المرور مطلوبة' });
        }

        const user = await User.findOne({ email, role: 'admin' });
        if (!user) {
            // Also try phone-based admin
            const phoneUser = await User.findOne({ phone: email, role: 'admin' });
            if (!phoneUser) {
                return res.status(401).json({ error: 'بيانات الدخول غير صحيحة' });
            }
            const isMatch = await phoneUser.comparePassword(password);
            if (!isMatch) {
                return res.status(401).json({ error: 'كلمة المرور خاطئة' });
            }
            const token = jwt.sign({ userId: phoneUser._id }, config.jwtSecret, { expiresIn: '7d' });
            return res.json({ success: true, token, user: phoneUser.toJSON() });
        }

        const isMatch = await user.comparePassword(password);
        if (!isMatch) {
            return res.status(401).json({ error: 'كلمة المرور خاطئة' });
        }

        const token = jwt.sign({ userId: user._id }, config.jwtSecret, { expiresIn: '7d' });
        res.json({ success: true, token, user: user.toJSON() });
    } catch (error) {
        console.error('Admin login error:', error);
        res.status(500).json({ error: 'فشل تسجيل الدخول' });
    }
};

// Dashboard stats
exports.getStats = async (req, res) => {
    try {
        const [
            usersCount,
            merchantsCount,
            pendingMerchants,
            couriersCount,
            pendingCouriers,
            pendingOrders,
        ] = await Promise.all([
            User.countDocuments({ role: 'user' }),
            User.countDocuments({ role: 'merchant' }),
            User.countDocuments({ role: 'merchant', accountStatus: 'pending' }),
            User.countDocuments({ role: 'courier' }),
            User.countDocuments({ role: 'courier', accountStatus: 'pending' }),
            Order.countDocuments({ status: 'pending' }),
        ]);

        // Today's orders
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const todayOrders = await Order.countDocuments({ createdAt: { $gte: today } });

        res.json({
            success: true,
            stats: {
                users: usersCount,
                merchants: merchantsCount,
                pendingMerchants,
                couriers: couriersCount,
                pendingCouriers,
                todayOrders,
                pendingOrders,
            },
        });
    } catch (error) {
        console.error('Stats error:', error);
        res.status(500).json({ error: 'فشل جلب الإحصائيات' });
    }
};

// List users with filters
exports.getUsers = async (req, res) => {
    try {
        const { role, status, page = 1, limit = 50 } = req.query;
        const filter = {};
        if (role) filter.role = role;
        if (status) filter.accountStatus = status;

        const users = await User.find(filter)
            .select('-password')
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const total = await User.countDocuments(filter);

        res.json({ success: true, users, total, page: parseInt(page), pages: Math.ceil(total / limit) });
    } catch (error) {
        console.error('Get users error:', error);
        res.status(500).json({ error: 'فشل جلب المستخدمين' });
    }
};

// Update user (approve/reject/ban)
exports.updateUser = async (req, res) => {
    try {
        const updates = req.body;

        // Auto-set isVerified when approved
        if (updates.accountStatus === 'approved') {
            updates.isVerified = true;
        } else if (updates.accountStatus === 'rejected') {
            updates.isVerified = false;
        } else if (updates.accountStatus === 'banned') {
            updates.isVerified = false;
        }

        const user = await User.findByIdAndUpdate(
            req.params.id,
            updates,
            { new: true }
        ).select('-password');

        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        // Handle ban side effects
        if (updates.accountStatus === 'banned') {
            if (user.role === 'merchant') {
                // Hide all merchant products
                const result = await Product.updateMany(
                    { merchantId: user._id.toString() },
                    { isActive: false }
                );
                console.log(`🚫 Merchant "${user.merchantInfo?.storeName}" banned. ${result.modifiedCount} products hidden.`);
            } else if (user.role === 'courier') {
                // Disable courier availability
                await User.findByIdAndUpdate(user._id, { 'courierInfo.isAvailable': false });
                console.log(`🚫 Courier "${user.name}" banned. Availability disabled.`);
            }
        }

        // Handle unban (restore to approved)
        if (updates.accountStatus === 'approved') {
            if (user.role === 'merchant') {
                // Re-activate merchant products
                const result = await Product.updateMany(
                    { merchantId: user._id.toString() },
                    { isActive: true }
                );
                console.log(`✅ Merchant "${user.merchantInfo?.storeName}" unbanned. ${result.modifiedCount} products restored.`);
            }
        }

        // إشعار المستخدم بتغيير حالة الحساب
        if (updates.accountStatus) {
            try {
                const userId = user._id.toString();
                const displayName = user.role === 'merchant'
                    ? (user.merchantInfo?.storeName || user.name || '')
                    : (user.name || '');

                if (updates.accountStatus === 'approved') {
                    await notificationService.createNotification(
                        userId,
                        'account_approved',
                        'تم قبول حسابك! ✅',
                        user.role === 'merchant'
                            ? `تهانينا! تم قبول متجر "${displayName}". يمكنك الآن إضافة منتجاتك.`
                            : `تهانينا ${displayName}! تم قبول حسابك كمندوب. يمكنك الآن استقبال الطلبات.`,
                    );
                } else if (updates.accountStatus === 'rejected') {
                    await notificationService.createNotification(
                        userId,
                        'account_rejected',
                        'تم رفض حسابك ❌',
                        'للأسف تم رفض طلبك. تواصل مع الدعم لمزيد من المعلومات.',
                    );
                } else if (updates.accountStatus === 'banned') {
                    await notificationService.createNotification(
                        userId,
                        'admin',
                        'تم حظر حسابك ⛔',
                        'تم حظر حسابك من قبل الإدارة. تواصل مع الدعم.',
                    );
                }
            } catch (e) {
                console.log('Account status notification failed:', e.message);
            }
        }

        res.json({ success: true, user });
    } catch (error) {
        console.error('Update user error:', error);
        res.status(500).json({ error: 'فشل تحديث المستخدم' });
    }
};

// Batch verify merchant products
exports.verifyMerchantProducts = async (req, res) => {
    try {
        const result = await Product.updateMany(
            { merchantId: req.params.id },
            { merchantVerified: true }
        );
        res.json({ success: true, modified: result.modifiedCount });
    } catch (error) {
        console.error('Verify products error:', error);
        res.status(500).json({ error: 'فشل توثيق المنتجات' });
    }
};

// Get all orders (admin)
exports.getOrders = async (req, res) => {
    try {
        const { status, page = 1, limit = 20 } = req.query;
        const filter = {};
        if (status && status !== 'all') filter.status = status;

        const orders = await Order.find(filter)
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        // Populate user and merchant names + courier info
        const populatedOrders = [];
        for (const order of orders) {
            const orderObj = order.toObject();
            try {
                const promises = [
                    User.findById(order.userId).select('name phone').lean(),
                    User.findById(order.merchantId).select('name phone merchantInfo').lean(),
                ];
                if (order.courierId) {
                    promises.push(User.findById(order.courierId).select('name phone courierInfo').lean());
                }
                const [buyer, merchant, courier] = await Promise.all(promises);
                orderObj.userName = buyer?.name || 'غير معروف';
                orderObj.userPhone = buyer?.phone || orderObj.userPhone || '';
                orderObj.merchantName = merchant?.merchantInfo?.storeName || merchant?.name || 'غير معروف';
                orderObj.merchantPhone = merchant?.phone || orderObj.merchantPhone || '';
                orderObj.merchantAddress = merchant?.merchantInfo?.storeAddress || orderObj.merchantAddress || '';
                if (courier) {
                    orderObj.courierName = courier?.name || '';
                    orderObj.courierPhone = courier?.phone || '';
                    orderObj.courierVehicle = courier?.courierInfo?.vehicleType || '';
                }
            } catch (e) {
                orderObj.userName = 'غير معروف';
                orderObj.merchantName = 'غير معروف';
            }
            populatedOrders.push(orderObj);
        }

        const total = await Order.countDocuments(filter);

        res.json({
            success: true,
            orders: populatedOrders,
            total,
            page: parseInt(page),
            pages: Math.ceil(total / limit),
            hasMore: page * limit < total,
        });
    } catch (error) {
        console.error('Get orders error:', error);
        res.status(500).json({ error: 'فشل جلب الطلبات' });
    }
};

// Get all shipments (admin)
exports.getShipments = async (req, res) => {
    try {
        const { status, page = 1, limit = 20 } = req.query;
        const filter = {};
        if (status && status !== 'all') filter.status = status;

        const shipments = await Shipment.find(filter)
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const populatedShipments = [];
        for (const shipment of shipments) {
            const shipObj = shipment.toObject();
            try {
                const promises = [
                    User.findById(shipment.senderId).select('name phone').lean(),
                ];
                if (shipment.courierId) {
                    promises.push(User.findById(shipment.courierId).select('name phone courierInfo').lean());
                }
                const [sender, courier] = await Promise.all(promises);
                shipObj.senderName = sender?.name || shipObj.senderName || 'غير معروف';
                shipObj.senderPhone = sender?.phone || shipObj.senderPhone || '';
                if (courier) {
                    shipObj.courierName = courier?.name || shipObj.courierName || '';
                    shipObj.courierPhone = courier?.phone || shipObj.courierPhone || '';
                    shipObj.courierVehicle = courier?.courierInfo?.vehicleType || '';
                }
            } catch (e) {
                shipObj.senderName = shipObj.senderName || 'غير معروف';
            }
            populatedShipments.push(shipObj);
        }

        const total = await Shipment.countDocuments(filter);

        res.json({
            success: true,
            shipments: populatedShipments,
            total,
            page: parseInt(page),
            pages: Math.ceil(total / limit),
            hasMore: page * limit < total,
        });
    } catch (error) {
        console.error('Get shipments error:', error);
        res.status(500).json({ error: 'فشل جلب الإرساليات' });
    }
};

// Update order status (admin)
exports.updateOrder = async (req, res) => {
    try {
        const order = await Order.findByIdAndUpdate(req.params.id, req.body, { new: true });
        if (!order) {
            return res.status(404).json({ error: 'الطلب غير موجود' });
        }

        const io = req.app.get('io');
        if (io) {
            io.to(`order_${order._id}`).emit('orderUpdated', order);
        }

        res.json({ success: true, order });
    } catch (error) {
        console.error('Update order error:', error);
        res.status(500).json({ error: 'فشل تحديث الطلب' });
    }
};

// Search wallet by walletId
exports.searchWallet = async (req, res) => {
    try {
        const { walletId } = req.query;
        if (!walletId) {
            return res.status(400).json({ error: 'معرف المحفظة مطلوب' });
        }

        const user = await User.findOne({ walletId: walletId.toUpperCase() }).select('-password');
        if (!user) {
            return res.status(404).json({ error: 'لم يتم العثور على مستخدم بهذا المعرف' });
        }

        // Get recent transactions
        const transactions = await Transaction.find({ userId: user._id })
            .sort({ createdAt: -1 })
            .limit(10);

        res.json({
            success: true,
            user: {
                uid: user._id,
                name: user.name || 'بدون اسم',
                email: user.email || '',
                phone: user.phone,
                role: user.role,
                walletId: user.walletId,
                walletBalance: user.walletBalance || 0,
                lockedAmount: user.lockedAmount || 0,
            },
            transactions: transactions.map(tx => ({
                id: tx._id,
                amount: tx.amount,
                type: tx.type === 'recharge' || tx.amount > 0 ? 'credit' : 'debit',
                description: tx.description,
                createdAt: tx.createdAt,
            })),
        });
    } catch (error) {
        console.error('Search wallet error:', error);
        res.status(500).json({ error: 'فشل البحث' });
    }
};

// Recharge wallet
exports.rechargeWallet = async (req, res) => {
    try {
        const { userId, amount, note } = req.body;
        if (!userId || !amount || amount <= 0) {
            return res.status(400).json({ error: 'بيانات غير صحيحة' });
        }

        const user = await User.findById(userId);
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        user.walletBalance = (user.walletBalance || 0) + amount;
        await user.save();

        await Transaction.create({
            userId,
            type: 'recharge',
            amount,
            description: note || 'شحن من الإدارة',
        });

        res.json({
            success: true,
            newBalance: user.walletBalance,
            message: `تم شحن ${amount} ج.س بنجاح`,
        });

        // إشعار المستخدم بشحن المحفظة
        try {
            await notificationService.createNotification(
                userId,
                'wallet_recharge',
                'تم شحن محفظتك بنجاح! 💳',
                `تم إضافة ${amount} ج.س إلى رصيدك. رصيدك الحالي: ${user.walletBalance} ج.س`,
                { amount },
            );
        } catch (e) {
            console.log('Wallet recharge notification failed:', e.message);
        }
    } catch (error) {
        console.error('Recharge error:', error);
        res.status(500).json({ error: 'فشل شحن المحفظة' });
    }
};

// ==================== Broadcast Notifications ====================

/**
 * Create a broadcast notification (immediate or scheduled)
 */
exports.createBroadcast = async (req, res) => {
    try {
        const { title, body, type, targetRoles, imageUrl, scheduledAt } = req.body;

        if (!title || !body || !targetRoles || !Array.isArray(targetRoles) || targetRoles.length === 0) {
            return res.status(400).json({ error: 'العنوان والنص والفئة المستهدفة مطلوبة' });
        }

        // التحقق من صحة الفئات
        const validRoles = ['user', 'merchant', 'courier'];
        const invalidRoles = targetRoles.filter(r => !validRoles.includes(r));
        if (invalidRoles.length > 0) {
            return res.status(400).json({ error: `فئات غير صالحة: ${invalidRoles.join(', ')}` });
        }

        const BroadcastNotification = require('../models/BroadcastNotification');
        const broadcast = await BroadcastNotification.create({
            title,
            body,
            type: type || 'announcement',
            targetRoles,
            imageUrl: imageUrl || '',
            scheduledAt: scheduledAt || null,
            createdBy: req.userId || '',
        });

        // إرسال فوري إذا لم يكن مجدولاً
        if (!scheduledAt) {
            await notificationService.sendBroadcastNotification(broadcast._id);
        }

        res.status(201).json({
            success: true,
            broadcast,
            message: scheduledAt ? 'تم جدولة الإشعار بنجاح' : 'تم إرسال الإشعار بنجاح',
        });
    } catch (error) {
        console.error('Create broadcast error:', error);
        res.status(500).json({ error: 'فشل إنشاء الإشعار' });
    }
};

/**
 * Get all broadcast notifications
 */
exports.getBroadcasts = async (req, res) => {
    try {
        const BroadcastNotification = require('../models/BroadcastNotification');
        const { status, page = 1, limit = 20 } = req.query;

        const filter = {};
        if (status) filter.status = status;

        const broadcasts = await BroadcastNotification.find(filter)
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit))
            .lean();

        const total = await BroadcastNotification.countDocuments(filter);

        res.json({ success: true, broadcasts, total, page: parseInt(page), pages: Math.ceil(total / limit) });
    } catch (error) {
        console.error('Get broadcasts error:', error);
        res.status(500).json({ error: 'فشل جلب الإشعارات' });
    }
};

/**
 * Delete or cancel a broadcast notification
 */
exports.deleteBroadcast = async (req, res) => {
    try {
        const BroadcastNotification = require('../models/BroadcastNotification');
        const broadcast = await BroadcastNotification.findById(req.params.id);

        if (!broadcast) {
            return res.status(404).json({ error: 'الإشعار غير موجود' });
        }

        if (broadcast.status === 'pending') {
            broadcast.status = 'cancelled';
            await broadcast.save();
            res.json({ success: true, message: 'تم إلغاء الإشعار المجدول' });
        } else {
            await BroadcastNotification.findByIdAndDelete(req.params.id);
            res.json({ success: true, message: 'تم حذف الإشعار' });
        }
    } catch (error) {
        console.error('Delete broadcast error:', error);
        res.status(500).json({ error: 'فشل حذف الإشعار' });
    }
};
