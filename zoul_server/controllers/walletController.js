const User = require('../models/User');
const Transaction = require('../models/Transaction');

exports.getWallet = async (req, res) => {
    try {
        const userId = req.params.userId || req.userId;
        const user = await User.findById(userId).select('walletBalance lockedAmount walletId');
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        const transactions = await Transaction.find({ userId })
            .sort({ createdAt: -1 })
            .limit(50);

        res.json({
            success: true,
            wallet: {
                balance: user.walletBalance,
                lockedAmount: user.lockedAmount,
                walletId: user.walletId,
            },
            transactions,
        });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب بيانات المحفظة' });
    }
};

exports.addBalance = async (req, res) => {
    try {
        const { userId, amount, description, type, orderId } = req.body;
        const targetUserId = userId || req.userId;

        const user = await User.findById(targetUserId);
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        user.walletBalance += amount;
        await user.save();

        const transaction = await Transaction.create({
            userId: targetUserId,
            type: type || 'recharge',
            amount,
            description: description || 'شحن رصيد',
            orderId,
        });

        res.json({ success: true, balance: user.walletBalance, transaction });
    } catch (error) {
        res.status(500).json({ error: 'فشل إضافة الرصيد' });
    }
};

exports.deductBalance = async (req, res) => {
    try {
        const { amount, description, orderId } = req.body;

        const user = await User.findById(req.userId);
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        if (user.walletBalance < amount) {
            return res.status(400).json({ error: 'رصيد غير كافي' });
        }

        user.walletBalance -= amount;
        await user.save();

        const transaction = await Transaction.create({
            userId: req.userId,
            type: 'purchase',
            amount: -amount,
            description: description || 'شراء',
            orderId,
        });

        res.json({ success: true, balance: user.walletBalance, transaction });
    } catch (error) {
        res.status(500).json({ error: 'فشل الخصم' });
    }
};

exports.lockAmount = async (req, res) => {
    try {
        const { userId, amount, description, orderId } = req.body;
        const targetUserId = userId || req.userId;

        const user = await User.findById(targetUserId);
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        user.lockedAmount += amount;
        await user.save();

        const transaction = await Transaction.create({
            userId: targetUserId,
            type: 'saleIncoming',
            amount,
            description: description || 'مبلغ محجوز',
            orderId,
        });

        res.json({ success: true, lockedAmount: user.lockedAmount, transaction });
    } catch (error) {
        res.status(500).json({ error: 'فشل حجز المبلغ' });
    }
};

exports.transferLocked = async (req, res) => {
    try {
        const { fromUserId, toUserId, amount, description, toType, orderId } = req.body;

        const fromUser = await User.findById(fromUserId);
        const toUser = await User.findById(toUserId);

        if (!fromUser || !toUser) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        fromUser.lockedAmount = Math.max(0, fromUser.lockedAmount - amount);
        toUser.walletBalance += amount;

        await fromUser.save();
        await toUser.save();

        await Transaction.create({
            userId: toUserId,
            type: toType || 'sale',
            amount,
            description: description || 'تحويل',
            orderId,
        });

        res.json({ success: true, message: 'تم التحويل بنجاح' });
    } catch (error) {
        res.status(500).json({ error: 'فشل التحويل' });
    }
};

exports.getTransactions = async (req, res) => {
    try {
        const transactions = await Transaction.find({ userId: req.userId })
            .sort({ createdAt: -1 })
            .limit(parseInt(req.query.limit) || 50);
        res.json({ success: true, transactions });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب المعاملات' });
    }
};
