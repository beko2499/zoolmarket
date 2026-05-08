const Order = require('../models/Order');
const User = require('../models/User');
const Product = require('../models/Product');
const Transaction = require('../models/Transaction');
const Chat = require('../models/Chat');
const Shipment = require('../models/Shipment');
const { v4: uuidv4 } = require('uuid');
const notificationService = require('../services/notificationService');

// دالة مساعدة: هل المندوب لديه طلب/إرسالية نشطة؟
async function courierHasActiveTask(courierId, excludeOrderId = null) {
    const orderFilter = {
        courierId,
        status: { $in: ['pickup', 'delivering'] },
    };
    if (excludeOrderId) orderFilter._id = { $ne: excludeOrderId };
    const activeOrder = await Order.findOne(orderFilter);
    if (activeOrder) return true;

    const activeShipment = await Shipment.findOne({
        courierId,
        status: { $in: ['accepted', 'picked_up'] },
    });
    return !!activeShipment;
}

const generateOrderId = () => {
    const date = new Date();
    const dateStr = `${date.getFullYear()}${(date.getMonth() + 1).toString().padStart(2, '0')}${date.getDate().toString().padStart(2, '0')}`;
    const random = Math.floor(1000 + Math.random() * 9000);
    return `ZM-${dateStr}-${random}`;
};

exports.createOrder = async (req, res) => {
    try {
        // جلب بيانات التاجر تلقائياً
        let merchantName = req.body.merchantName || '';
        let merchantPhone = req.body.merchantPhone || '';
        let merchantAddress = req.body.merchantAddress || '';
        let merchantLat = null;
        let merchantLng = null;
        if (req.body.merchantId) {
            const merchant = await User.findById(req.body.merchantId);
            if (merchant) {
                merchantName = merchantName || merchant.merchantInfo?.storeName || merchant.name || '';
                merchantPhone = merchantPhone || merchant.phone || '';
                merchantAddress = merchantAddress || merchant.merchantInfo?.storeAddress || merchant.city || '';
                merchantLat = merchant.merchantInfo?.latitude || null;
                merchantLng = merchant.merchantInfo?.longitude || null;
            }
        }

        // التحقق من رصيد المحفظة قبل إنشاء الطلب
        const buyer = await User.findById(req.userId);
        if (buyer && req.body.totalPrice) {
            const availableBalance = (buyer.walletBalance || 0) - (buyer.lockedAmount || 0);
            if (availableBalance < req.body.totalPrice) {
                return res.status(400).json({
                    error: `رصيدك غير كافي. المطلوب: ${req.body.totalPrice} ج.س، المتاح: ${availableBalance} ج.س`
                });
            }
        }

        const orderData = {
            ...req.body,
            orderId: generateOrderId(),
            userId: req.userId,
            merchantName,
            merchantPhone,
            merchantAddress,
            pickupBarcode: uuidv4(),
            deliveryBarcode: uuidv4(),
            paidAt: req.body.status === 'paid' ? new Date() : null,
        };

        // إضافة موقع التاجر في deliveryInfo إذا كان موجوداً
        if (merchantLat && merchantLng && orderData.deliveryInfo) {
            orderData.deliveryInfo.merchantLatitude = merchantLat;
            orderData.deliveryInfo.merchantLongitude = merchantLng;
        }

        // التحقق من توفر الكمية المطلوبة في المخزون
        if (req.body.items && req.body.items.length > 0) {
            for (const item of req.body.items) {
                const product = await Product.findById(item.productId);
                if (product && product.stock < item.quantity) {
                    return res.status(400).json({
                        error: `الكمية المطلوبة من "${product.name}" (${item.quantity}) أكثر من المتوفر (${product.stock})`,
                    });
                }
            }
        }

        const order = await Order.create(orderData);

        // خصم الكمية من المخزون
        try {
            if (order.items && order.items.length > 0) {
                for (const item of order.items) {
                    await Product.findByIdAndUpdate(item.productId, {
                        $inc: { stock: -item.quantity },
                    });
                }
                console.log(`✅ Stock decremented for ${order.items.length} products - order ${order.orderId}`);
            }
        } catch (stockError) {
            console.error('Stock decrement error (order still created):', stockError);
        }

        // إشعار المستخدم بإنشاء الطلب
        try {
            const itemNames = order.items.map(i => i.productName).join('، ');
            await notificationService.createNotification(
                req.userId,
                'order_created',
                'تم شراء المنتجات بنجاح 🛒',
                `تم إنشاء طلبك #${order.orderId} (${itemNames}) بمبلغ ${order.totalPrice} ج.س`,
                { orderId: order._id.toString() },
            );
        } catch (e) {
            console.log('Order notification failed:', e.message);
        }

        // إشعار التاجر بشراء منتجاته
        try {
            if (order.merchantId) {
                const itemNames = order.items.map(i => `${i.productName} (${i.quantity})`).join('، ');
                await notificationService.createNotification(
                    order.merchantId,
                    'product_purchased',
                    'طلب جديد على متجرك! 🛒',
                    `قام ${order.userName || 'مستخدم'} بشراء: ${itemNames} بمبلغ ${order.totalPrice} ج.س`,
                    { orderId: order._id.toString() },
                );
            }
        } catch (e) {
            console.log('Merchant purchase notification failed:', e.message);
        }


        // إشعار التاجر بنفاذ كمية منتج
        try {
            if (order.items && order.items.length > 0) {
                for (const item of order.items) {
                    const product = await Product.findById(item.productId);
                    if (product && product.stock <= 0 && order.merchantId) {
                        await notificationService.createNotification(
                            order.merchantId,
                            'stock_depleted',
                            'نفذت كمية منتج! ⚠️',
                            `المنتج "${product.name}" نفذت كميته. قم بتحديث المخزون.`,
                        );
                    }
                }
            }
        } catch (e) {
            console.log('Stock depletion notification failed:', e.message);
        }

        res.status(201).json({ success: true, order });
    } catch (error) {
        console.error('Create order error:', error);
        res.status(500).json({ error: 'فشل إنشاء الطلب' });
    }
};

exports.getUserOrders = async (req, res) => {
    try {
        const orders = await Order.find({ userId: req.userId }).sort({ createdAt: -1 });
        res.json({ success: true, orders });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب الطلبات' });
    }
};

exports.getMerchantOrders = async (req, res) => {
    try {
        const orders = await Order.find({ merchantId: req.userId }).sort({ createdAt: -1 });
        res.json({ success: true, orders });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب الطلبات' });
    }
};

exports.getOrder = async (req, res) => {
    try {
        const order = await Order.findById(req.params.id);
        if (!order) {
            return res.status(404).json({ error: 'الطلب غير موجود' });
        }
        res.json({ success: true, order });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب الطلب' });
    }
};

exports.updateOrder = async (req, res) => {
    try {
        console.log('--- updateOrder ---');
        console.log('req.params.id:', req.params.id);
        console.log('req.body:', req.body);

        const oldOrder = await Order.findById(req.params.id);
        if (!oldOrder) {
            return res.status(404).json({ error: 'الطلب غير موجود' });
        }

        // التحقق من رصيد المحفظة عند نشر طلب التوصيل
        if (req.body.deliveryInfo && req.body.deliveryInfo.isPublished === true && req.body.deliveryInfo.proposedPrice) {
            const user = await User.findById(oldOrder.userId);
            if (user) {
                const available = (user.walletBalance || 0) - (user.lockedAmount || 0);
                if (req.body.deliveryInfo.proposedPrice > available) {
                    return res.status(400).json({
                        error: `رصيد المحفظة غير كافٍ. المتاح: ${available.toFixed(0)} ج.س`
                    });
                }
            }
        }

        // تعيين paidAt عند تغيير الحالة إلى paid
        if (req.body.status === 'paid' && oldOrder.status !== 'paid') {
            req.body.paidAt = new Date();
        }

        const order = await Order.findByIdAndUpdate(req.params.id, req.body, { new: true });
        console.log('updated order courierId:', order.courierId);

        // عند قبول المندوب للطلب (الحالة تتغير إلى pickup)
        if (req.body.status === 'pickup' && req.body.courierId && oldOrder.status !== 'pickup') {
            // قاعدة 1: التحقق من عدم وجود طلب أو إرسالية نشطة للمندوب
            const isBusy = await courierHasActiveTask(req.body.courierId, order._id);
            if (isBusy) {
                // إرجاع الطلب لحالته السابقة
                await Order.findByIdAndUpdate(order._id, {
                    courierId: null,
                    status: oldOrder.status,
                    deliveryPrice: oldOrder.deliveryPrice,
                });
                return res.status(400).json({ error: 'لديك طلب أو إرسالية نشطة بالفعل. أكمل الطلب الحالي أولاً.' });
            }

            // قاعدة 2: إلغاء جميع عروض الأسعار المعلّقة من هذا المندوب في الطلبات الأخرى
            try {
                const otherChats = await Chat.find({
                    type: 'delivery',
                    participants: req.body.courierId,
                    orderId: { $ne: order._id },
                });
                for (const chat of otherChats) {
                    let changed = false;
                    for (const msg of chat.messages) {
                        if (msg.type === 'priceProposal' && msg.priceProposal && msg.priceProposal.status === 'pending') {
                            msg.priceProposal.status = 'rejected';
                            changed = true;
                        }
                    }
                    if (changed) await chat.save();
                }
                console.log(`✅ Cancelled ${otherChats.length} other proposals for courier ${req.body.courierId}`);
            } catch (cancelError) {
                console.error('Cancel proposals error:', cancelError);
            }

            console.log(`✅ Courier ${req.body.courierId} assigned to order ${order.orderId}`);
        }

        // Emit real-time update via Socket.io
        const io = req.app.get('io');
        if (io) {
            io.to(`order_${order._id}`).emit('orderUpdated', order);
        }

        // إشعار المندوبين عند نشر طلب التوصيل
        if (req.body.deliveryInfo && req.body.deliveryInfo.isPublished === true) {
            try {
                const deliveryCity = req.body.deliveryInfo.city || order.deliveryInfo?.city || '';
                const couriers = await User.find({ role: 'courier', accountStatus: 'approved', 'courierInfo.isAvailable': { $ne: false } }).select('_id').lean();
                const itemNames = order.items.map(i => i.productName).join('، ');
                const price = req.body.deliveryInfo.proposedPrice || order.deliveryInfo?.proposedPrice || 0;
                for (const courier of couriers) {
                    await notificationService.createNotification(
                        courier._id.toString(),
                        'new_order_available',
                        'طلب توصيل جديد! 🔔',
                        `طلب #${order.orderId} (${itemNames}) - ${deliveryCity || 'غير محدد'} - أجرة ${price} ج.س`,
                        { orderId: order._id.toString() },
                    );
                }
                console.log(`📢 Notified ${couriers.length} couriers about published order ${order.orderId}`);
            } catch (e) {
                console.log('Courier publish notification failed:', e.message);
            }
        }

        // إشعار المستخدم بتغيير حالة الطلب
        if (req.body.status && req.body.status !== oldOrder.status) {
            try {
                const statusNames = {
                    pending: 'قيد الانتظار',
                    paid: 'تم الدفع',
                    pickup: 'جاري الاستلام',
                    delivering: 'جاري التوصيل',
                    delivered: 'تم التسليم',
                    cancelled: 'ملغي',
                };
                await notificationService.createNotification(
                    order.userId,
                    'order_status',
                    'تحديث حالة الطلب 📦',
                    `تم تحديث حالة طلبك #${order.orderId} إلى: ${statusNames[req.body.status] || req.body.status}`,
                    { orderId: order._id.toString() },
                );

                // إشعار التاجر بتغيير حالة الطلب
                if (order.merchantId) {
                    await notificationService.createNotification(
                        order.merchantId,
                        'order_status',
                        'تحديث حالة طلب 📦',
                        `تم تحديث حالة الطلب #${order.orderId} إلى: ${statusNames[req.body.status] || req.body.status}`,
                        { orderId: order._id.toString() },
                    );
                }
            } catch (e) {
                console.log('Order status notification failed:', e.message);
            }
        }

        // إشعار التاجر عند تعيين مندوب للطلب
        if (req.body.status === 'pickup' && req.body.courierId && oldOrder.status !== 'pickup') {
            try {
                if (order.merchantId) {
                    const courier = await User.findById(req.body.courierId);
                    const courierName = courier?.name || 'مندوب';
                    await notificationService.createNotification(
                        order.merchantId,
                        'courier_assigned',
                        'تم تعيين مندوب لطلبك! 🚚',
                        `المندوب ${courierName} قبل توصيل طلب #${order.orderId}. جهّز الطلب للاستلام.`,
                        { orderId: order._id.toString() },
                    );
                }
            } catch (e) {
                console.log('Courier assigned notification failed:', e.message);
            }
        }

        res.json({ success: true, order });
    } catch (error) {
        res.status(500).json({ error: 'فشل تحديث الطلب' });
    }
};

// جلب طلبات المندوب الحالي (المقبولة + قيد التوصيل + المكتملة)
exports.getCourierOrders = async (req, res) => {
    try {
        const courierId = req.user.id || req.user._id;
        console.log('--- getCourierOrders ---');
        console.log('Querying for courierId:', courierId);

        const orders = await Order.find({
            courierId: courierId,
        }).sort({ createdAt: -1 }).lean();

        console.log('Found orders count:', orders.length);

        // إثراء بصور البروفايل
        for (const order of orders) {
            if (order.merchantId) {
                try {
                    const merchant = await User.findById(order.merchantId);
                    if (merchant) {
                        order.merchantName = order.merchantName || merchant.merchantInfo?.storeName || merchant.name || '';
                        order.merchantPhone = order.merchantPhone || merchant.phone || '';
                        order.merchantAddress = order.merchantAddress || merchant.merchantInfo?.storeAddress || '';
                        order.merchantProfileImage = merchant.profileImage || '';
                    }
                } catch (_) { }
            }
            if (order.userId) {
                try {
                    const user = await User.findById(order.userId);
                    if (user) {
                        order.userProfileImage = user.profileImage || '';
                        order.userName = order.userName || user.name || '';
                        order.userPhone = order.userPhone || user.phone || '';
                    }
                } catch (_) { }
            }
        }

        res.json({ success: true, orders });
    } catch (error) {
        console.error('Get courier orders error:', error);
        res.status(500).json({ error: 'فشل جلب طلبات المندوب' });
    }
};

exports.getAvailableDeliveryOrders = async (req, res) => {
    try {
        // التحقق: هل المندوب لديه طلب/إرسالية نشطة؟
        const courierId = req.userId;
        if (courierId) {
            const isBusy = await courierHasActiveTask(courierId);
            if (isBusy) {
                return res.json({ success: true, orders: [], busy: true });
            }
        }

        const { city } = req.query;
        const filter = {
            status: 'paid',
            courierId: null,
            'deliveryInfo.isPublished': true,
        };
        if (city) {
            // معاملة الخرطوم الكبرى كمنطقة واحدة
            const khartoumCities = ['الخرطوم', 'أم درمان', 'بحري', 'امدرمان'];
            const isKhartoumArea = khartoumCities.some(c => city.includes(c) || c.includes(city));
            if (isKhartoumArea) {
                filter['deliveryInfo.city'] = { $regex: khartoumCities.join('|'), $options: 'i' };
            } else {
                filter['deliveryInfo.city'] = { $regex: city, $options: 'i' };
            }
        }
        const orders = await Order.find(filter).sort({ createdAt: -1 }).lean();

        // إثراء الطلبات بصور البروفايل وبيانات التاجر/المستخدم
        for (const order of orders) {
            // إثراء بيانات التاجر
            if (order.merchantId) {
                try {
                    const merchant = await User.findById(order.merchantId);
                    if (merchant) {
                        order.merchantName = order.merchantName || merchant.merchantInfo?.storeName || merchant.name || '';
                        order.merchantPhone = order.merchantPhone || merchant.phone || '';
                        order.merchantAddress = order.merchantAddress || merchant.merchantInfo?.storeAddress || merchant.city || '';
                        order.merchantProfileImage = merchant.profileImage || '';
                        if (order.deliveryInfo && !order.deliveryInfo.merchantLatitude) {
                            order.deliveryInfo.merchantLatitude = merchant.merchantInfo?.latitude || null;
                            order.deliveryInfo.merchantLongitude = merchant.merchantInfo?.longitude || null;
                        }
                    }
                } catch (_) { }
            }
            // إثراء بيانات المستخدم
            if (order.userId) {
                try {
                    const user = await User.findById(order.userId);
                    if (user) {
                        order.userProfileImage = user.profileImage || '';
                        order.userName = order.userName || user.name || '';
                        order.userPhone = order.userPhone || user.phone || '';
                    }
                } catch (_) { }
            }
        }

        res.json({ success: true, orders });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب طلبات التوصيل' });
    }
};

exports.verifyBarcode = async (req, res) => {
    try {
        const { barcode, type } = req.body;

        let order = null;

        // Parse structured barcode format: TYPE:mongoId:orderId
        if (barcode && (barcode.startsWith('PICKUP:') || barcode.startsWith('DELIVERY:') || barcode.startsWith('COURIER_PICKUP:') || barcode.startsWith('COURIER_DELIVERY:'))) {
            const parts = barcode.split(':');
            const mongoId = parts[1]; // MongoDB _id
            order = await Order.findById(mongoId);
        } else {
            // Fallback: search by UUID barcode field
            const field = type === 'pickup' ? 'pickupBarcode' : 'deliveryBarcode';
            order = await Order.findOne({ [field]: barcode });
        }

        if (!order) {
            return res.status(404).json({ error: 'الباركود غير صحيح' });
        }

        // منع المسح المزدوج - إذا الطلب مسلّم بالفعل
        if (order.status === 'delivered') {
            return res.json({ success: true, order, message: 'الطلب مسلّم بالفعل' });
        }

        // Update order status based on barcode type
        const statusMap = {
            'pickup': 'delivered',          // استلام ذاتي = الطلب مكتمل فوراً
            'delivery': 'delivered',        // تسليم للمستخدم
            'courier_pickup': 'delivering', // المندوب استلم من التاجر
            'courier_delivery': 'delivered', // المندوب سلّم للعميل
        };
        const newStatus = statusMap[type] || 'delivered';
        const updateData = { status: newStatus };
        if (newStatus === 'delivered') {
            updateData.deliveredAt = new Date();
        }
        // توليد رمز PIN عند انتقال الطلب لحالة التوصيل
        if (newStatus === 'delivering') {
            updateData.deliveryPin = String(Math.floor(1000 + Math.random() * 9000));
        }

        order = await Order.findByIdAndUpdate(order._id, updateData, { new: true });

        // عند استلام المندوب من التاجر (courier_pickup) أو التسليم المباشر (delivered)
        // → نقل مبلغ الطلب من محجوز التاجر إلى رصيده
        if (newStatus === 'delivering' || newStatus === 'delivered') {
            try {
                const amount = order.negotiatedPrice || order.totalPrice;
                const merchant = await User.findById(order.merchantId);

                if (merchant && amount > 0) {
                    // التحقق أن المبلغ لم يُنقل مسبقاً
                    const existingSale = await Transaction.findOne({ orderId: order._id, userId: order.merchantId, type: 'sale' });
                    if (!existingSale) {
                        merchant.lockedAmount = Math.max(0, (merchant.lockedAmount || 0) - amount);
                        merchant.walletBalance = (merchant.walletBalance || 0) + amount;
                        await merchant.save();

                        await Transaction.create({
                            userId: order.merchantId,
                            type: 'sale',
                            amount,
                            description: `بيع طلب ${order.orderId}`,
                            orderId: order._id,
                        });

                        console.log(`✅ Transferred ${amount} to merchant ${order.merchantId} - order ${order.orderId}`);
                    }
                }
            } catch (merchantError) {
                console.error('Merchant transfer error:', merchantError);
            }
        }

        // عند إكمال التسليم النهائي → نقل رسوم التوصيل من المستخدم للمندوب
        if (newStatus === 'delivered') {
            try {
                const deliveryFee = order.deliveryPrice || order.deliveryInfo?.proposedPrice || order.deliveryInfo?.agreedPrice || 0;
                if (order.courierId && deliveryFee > 0) {
                    // فك الحجز + خصم المبلغ من محفظة المستخدم
                    const customer = await User.findById(order.userId);
                    if (customer) {
                        customer.lockedAmount = Math.max(0, (customer.lockedAmount || 0) - deliveryFee);
                        customer.walletBalance = Math.max(0, (customer.walletBalance || 0) - deliveryFee);
                        await customer.save();

                        await Transaction.create({
                            userId: order.userId,
                            type: 'delivery_fee',
                            amount: -deliveryFee,
                            description: `رسوم توصيل طلب ${order.orderId}`,
                            orderId: order._id,
                        });

                        console.log(`✅ Deducted ${deliveryFee} from user ${order.userId} (unlocked + spent)`);
                    }

                    // إضافة المبلغ لرصيد المندوب مباشرة
                    const courier = await User.findById(order.courierId);
                    if (courier) {
                        courier.walletBalance = (courier.walletBalance || 0) + deliveryFee;
                        await courier.save();

                        await Transaction.create({
                            userId: order.courierId,
                            type: 'delivery_earning',
                            amount: deliveryFee,
                            description: `أجرة توصيل طلب ${order.orderId}`,
                            orderId: order._id,
                        });

                        console.log(`✅ Transferred ${deliveryFee} delivery fee to courier ${order.courierId}`);
                    }
                }
            } catch (transferError) {
                console.error('Transfer error (order still delivered):', transferError);
            }
        }

        // Emit real-time update via Socket.io
        const io = req.app.get('io');
        if (io) {
            io.to(`order_${order._id}`).emit('orderUpdated', order);
        }

        // إشعار المستخدم باكتمال الطلب + خصم التوصيل
        if (newStatus === 'delivered') {
            try {
                const deliveryFee = order.deliveryPrice || order.deliveryInfo?.proposedPrice || order.deliveryInfo?.agreedPrice || 0;
                await notificationService.createNotification(
                    order.userId,
                    'delivery_discount',
                    'تم اكتمال طلبك بنجاح! ✅',
                    deliveryFee > 0
                        ? `تم تسليم طلبك #${order.orderId} بنجاح. تم خصم رسوم التوصيل ${deliveryFee} ج.س`
                        : `تم تسليم طلبك #${order.orderId} بنجاح.`,
                    { orderId: order._id.toString(), amount: deliveryFee },
                );

                // إشعار التاجر باكتمال التسليم + فك الحجز
                if (order.merchantId) {
                    const saleAmount = order.negotiatedPrice || order.totalPrice;
                    await notificationService.createNotification(
                        order.merchantId,
                        'amount_released',
                        'تم تسليم الطلب وفك حجز المبلغ! 💰',
                        `تم تسليم الطلب #${order.orderId} بنجاح. تم تحويل ${saleAmount} ج.س إلى رصيدك.`,
                        { orderId: order._id.toString(), amount: saleAmount },
                    );
                }
            } catch (e) {
                console.log('Delivery completion notification failed:', e.message);
            }
        } else if (newStatus === 'delivering') {
            try {
                await notificationService.createNotification(
                    order.userId,
                    'order_status',
                    'جاري توصيل طلبك 🚚',
                    `المندوب استلم طلبك #${order.orderId} من التاجر وفي الطريق إليك.`,
                    { orderId: order._id.toString() },
                );
            } catch (e) {
                console.log('Delivering notification failed:', e.message);
            }
        }

        res.json({ success: true, order });
    } catch (error) {
        console.error('Verify barcode error:', error);
        res.status(500).json({ error: 'فشل التحقق من الباركود' });
    }
};

// تقييم الرحلة من المندوب
module.exports.rateOrder = async (req, res) => {
    try {
        const { id } = req.params;
        const { rating } = req.body;

        if (!rating || rating < 1 || rating > 5) {
            return res.status(400).json({ error: 'التقييم يجب أن يكون بين 1 و 5' });
        }

        const order = await Order.findByIdAndUpdate(
            id,
            { courierRating: rating },
            { new: true }
        );

        if (!order) {
            return res.status(404).json({ error: 'الطلب غير موجود' });
        }

        res.json({ success: true, order });
    } catch (error) {
        console.error('Rate order error:', error);
        res.status(500).json({ error: 'فشل تسجيل التقييم' });
    }
};

// إلغاء الطلب مع استرداد المبلغ (متاح خلال 5 دقائق فقط)
exports.cancelOrder = async (req, res) => {
    try {
        const order = await Order.findById(req.params.id);
        if (!order) return res.status(404).json({ error: 'الطلب غير موجود' });

        // التحقق أن الطلب بحالة paid فقط
        if (order.status !== 'paid') {
            return res.status(400).json({ error: 'لا يمكن إلغاء هذا الطلب' });
        }

        // التحقق أن المستخدم هو صاحب الطلب
        if (order.userId !== req.userId) {
            return res.status(403).json({ error: 'غير مصرح لك بإلغاء هذا الطلب' });
        }

        // التحقق من مرور 5 دقائق أو أقل
        const paidTime = order.paidAt || order.createdAt;
        const fiveMinutes = 5 * 60 * 1000;
        if (Date.now() - new Date(paidTime).getTime() > fiveMinutes) {
            return res.status(400).json({ error: 'انتهت مدة إلغاء الطلب (5 دقائق)' });
        }

        const refundAmount = order.negotiatedPrice || order.totalPrice;

        // 1. إرجاع المبلغ من حجز التاجر إلى المشتري
        const merchant = await User.findById(order.merchantId);
        const buyer = await User.findById(order.userId);

        if (merchant) {
            // خصم المبلغ من المحجوز فقط (المبلغ لم يُضاف للرصيد المتاح بعد)
            merchant.lockedAmount = Math.max(0, (merchant.lockedAmount || 0) - refundAmount);
            await merchant.save();

            // معاملة إلغاء البيع الوارد للتاجر
            await Transaction.create({
                userId: order.merchantId,
                type: 'deduction',
                amount: -refundAmount,
                description: `إلغاء بيع - طلب ${order.orderId} (تم استرداد المبلغ للمشتري)`,
                orderId: order._id,
            });
        }

        if (buyer) {
            buyer.walletBalance = (buyer.walletBalance || 0) + refundAmount;
            await buyer.save();

            // معاملة استرداد للمشتري
            await Transaction.create({
                userId: order.userId,
                type: 'refund',
                amount: refundAmount,
                description: `استرداد - إلغاء طلب ${order.orderId}`,
                orderId: order._id,
            });
        }

        // 2. استعادة المخزون
        try {
            if (order.items && order.items.length > 0) {
                for (const item of order.items) {
                    await Product.findByIdAndUpdate(item.productId, {
                        $inc: { stock: item.quantity },
                    });
                }
                console.log(`✅ Stock restored for ${order.items.length} products - order ${order.orderId}`);
            }
        } catch (stockError) {
            console.error('Stock restore error:', stockError);
        }

        // 3. تحديث حالة الطلب
        order.status = 'cancelled';
        await order.save();

        console.log(`🚫 Order ${order.orderId} cancelled. Refunded ${refundAmount} to user ${order.userId}`);

        // إشعار التاجر بإلغاء الطلب واسترجاع المبلغ
        try {
            if (order.merchantId) {
                await notificationService.createNotification(
                    order.merchantId,
                    'order_cancelled',
                    'تم إلغاء طلب وخصم المبلغ ❌',
                    `قام المستخدم بإلغاء الطلب #${order.orderId}. تم خصم ${refundAmount} ج.س من حسابك واسترجاعه للمشتري.`,
                    { orderId: order._id.toString(), amount: refundAmount },
                );
            }
        } catch (e) {
            console.log('Cancel order merchant notification failed:', e.message);
        }

        res.json({ success: true, order, message: 'تم إلغاء الطلب واسترداد المبلغ بنجاح' });
    } catch (error) {
        console.error('Cancel order error:', error);
        res.status(500).json({ error: 'فشل إلغاء الطلب' });
    }
};

// تأكيد التسليم بواسطة رمز PIN
exports.verifyPin = async (req, res) => {
    try {
        const { pin, orderId } = req.body;
        if (!pin || !orderId) {
            return res.status(400).json({ error: 'رمز PIN ومعرف الطلب مطلوبان' });
        }

        const order = await Order.findById(orderId);
        if (!order) return res.status(404).json({ error: 'الطلب غير موجود' });

        if (order.status !== 'delivering') {
            return res.status(400).json({ error: 'الطلب ليس في حالة التوصيل' });
        }

        if (order.deliveryPin !== pin) {
            return res.status(400).json({ error: 'رمز PIN غير صحيح' });
        }

        // تحديث حالة الطلب
        order.status = 'delivered';
        order.deliveredAt = new Date();
        await order.save();

        // نقل مبلغ الطلب للتاجر (إذا لم يُنقل مسبقاً)
        try {
            const amount = order.negotiatedPrice || order.totalPrice;
            const merchant = await User.findById(order.merchantId);
            if (merchant && amount > 0) {
                const existingSale = await Transaction.findOne({ orderId: order._id, userId: order.merchantId, type: 'sale' });
                if (!existingSale) {
                    merchant.lockedAmount = Math.max(0, (merchant.lockedAmount || 0) - amount);
                    merchant.walletBalance = (merchant.walletBalance || 0) + amount;
                    await merchant.save();
                    await Transaction.create({
                        userId: order.merchantId, type: 'sale', amount,
                        description: `بيع طلب ${order.orderId}`, orderId: order._id,
                    });
                }
            }
        } catch (e) { console.error('Merchant transfer error:', e); }

        // نقل رسوم التوصيل للمندوب
        try {
            const deliveryFee = order.deliveryPrice || order.deliveryInfo?.proposedPrice || order.deliveryInfo?.agreedPrice || 0;
            if (order.courierId && deliveryFee > 0) {
                const customer = await User.findById(order.userId);
                if (customer) {
                    customer.lockedAmount = Math.max(0, (customer.lockedAmount || 0) - deliveryFee);
                    customer.walletBalance = Math.max(0, (customer.walletBalance || 0) - deliveryFee);
                    await customer.save();
                    await Transaction.create({
                        userId: order.userId, type: 'delivery_fee', amount: -deliveryFee,
                        description: `رسوم توصيل طلب ${order.orderId}`, orderId: order._id,
                    });
                }
                const courier = await User.findById(order.courierId);
                if (courier) {
                    courier.walletBalance = (courier.walletBalance || 0) + deliveryFee;
                    await courier.save();
                    await Transaction.create({
                        userId: order.courierId, type: 'delivery_earning', amount: deliveryFee,
                        description: `أجرة توصيل طلب ${order.orderId}`, orderId: order._id,
                    });
                }
            }
        } catch (e) { console.error('Delivery fee error:', e); }

        console.log(`✅ Order ${order.orderId} delivered via PIN by courier ${order.courierId}`);

        // إشعار المستخدم باكتمال التوصيل
        try {
            const fee = order.deliveryPrice || order.deliveryInfo?.proposedPrice || order.deliveryInfo?.agreedPrice || 0;
            await notificationService.createNotification(
                order.userId,
                'delivery_discount',
                'تم اكتمال طلبك بنجاح! ✅',
                fee > 0
                    ? `تم تسليم طلبك #${order.orderId} بنجاح. تم خصم رسوم التوصيل ${fee} ج.س`
                    : `تم تسليم طلبك #${order.orderId} بنجاح.`,
                { orderId: order._id.toString(), amount: fee },
            );

            // إشعار التاجر باكتمال التسليم + فك الحجز
            if (order.merchantId) {
                const saleAmount = order.negotiatedPrice || order.totalPrice;
                await notificationService.createNotification(
                    order.merchantId,
                    'amount_released',
                    'تم تسليم الطلب وفك حجز المبلغ! 💰',
                    `تم تسليم الطلب #${order.orderId} بنجاح. تم تحويل ${saleAmount} ج.س إلى رصيدك.`,
                    { orderId: order._id.toString(), amount: saleAmount },
                );
            }
        } catch (e) {
            console.log('PIN delivery notification failed:', e.message);
        }

        res.json({ success: true, order, message: 'تم تأكيد التسليم بنجاح' });
    } catch (error) {
        console.error('Verify PIN error:', error);
        res.status(500).json({ error: 'فشل التحقق من رمز PIN' });
    }
};
