const Shipment = require('../models/Shipment');
const User = require('../models/User');
const Transaction = require('../models/Transaction');
const Order = require('../models/Order');
const notificationService = require('../services/notificationService');

// دالة مساعدة: هل المندوب لديه طلب/إرسالية نشطة؟
async function courierHasActiveTask(courierId) {
    const activeOrder = await Order.findOne({
        courierId,
        status: { $in: ['pickup', 'delivering'] },
    });
    if (activeOrder) return true;

    const activeShipment = await Shipment.findOne({
        courierId,
        status: { $in: ['accepted', 'picked_up'] },
    });
    return !!activeShipment;
}
// إنشاء إرسالية جديدة
exports.createShipment = async (req, res) => {
    try {
        const {
            pickupAddress, pickupCity, pickupLatitude, pickupLongitude,
            deliveryAddress, deliveryCity, deliveryLatitude, deliveryLongitude,
            description, image, size, proposedPrice, phone
        } = req.body;
        const senderId = req.userId;

        if (!pickupAddress || !deliveryAddress || !description || !proposedPrice) {
            return res.status(400).json({ error: 'جميع الحقول المطلوبة يجب ملؤها' });
        }

        // جلب بيانات المرسل
        const User = require('../models/User');
        const sender = await User.findById(senderId);

        // التحقق من رصيد المحفظة
        const availableBalance = (sender?.walletBalance || 0) - (sender?.lockedAmount || 0);
        if (availableBalance < proposedPrice) {
            return res.status(400).json({
                error: `رصيدك غير كافي. المطلوب: ${proposedPrice} ج.س، المتاح: ${availableBalance} ج.س`
            });
        }

        const shipmentId = `SH-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).substr(2, 4).toUpperCase()}`;

        const shipment = await Shipment.create({
            shipmentId,
            senderId,
            senderName: sender?.name || '',
            senderPhone: phone || sender?.phone || '',
            pickupAddress,
            pickupCity: pickupCity || '',
            pickupLatitude: pickupLatitude || null,
            pickupLongitude: pickupLongitude || null,
            deliveryAddress,
            deliveryCity: deliveryCity || '',
            deliveryLatitude: deliveryLatitude || null,
            deliveryLongitude: deliveryLongitude || null,
            description,
            image: image || '',
            size: size || 'small',
            proposedPrice,
            phone: phone || sender?.phone || '',
        });

        // إشعار المرسل بإنشاء الإرسالية
        try {
            await notificationService.createNotification(
                senderId,
                'shipment_created',
                'تم إنشاء إرساليتك بنجاح 📦',
                `تم إنشاء إرسالية #${shipmentId} من ${pickupAddress} إلى ${deliveryAddress}`,
                { shipmentId: shipment._id.toString() },
            );
        } catch (e) {
            console.log('Shipment creation notification failed:', e.message);
        }
        // إشعار المندوبين المتاحين بوجود إرسالية جديدة
        try {
            const sizeToVehicle = { 'small': 'motorcycle', 'medium': 'rickshaw', 'large': 'car' };
            const requiredVehicle = sizeToVehicle[size] || '';
            const courierFilter = { role: 'courier', accountStatus: 'approved' };
            if (requiredVehicle) courierFilter['courierInfo.vehicleType'] = requiredVehicle;
            const couriers = await User.find(courierFilter).select('_id').lean();
            for (const courier of couriers) {
                await notificationService.createNotification(
                    courier._id.toString(),
                    'new_shipment_available',
                    'إرسالية جديدة! 📦🔔',
                    `إرسالية من ${pickupCity || pickupAddress} إلى ${deliveryCity || deliveryAddress} - ${proposedPrice} ج.س`,
                    { shipmentId: shipment._id.toString() },
                );
            }
            console.log(`📢 Notified ${couriers.length} couriers about new shipment ${shipmentId}`);
        } catch (e) {
            console.log('Courier shipment notification failed:', e.message);
        }

        res.status(201).json({ success: true, shipment });
    } catch (error) {
        console.error('createShipment error:', error);
        res.status(500).json({ error: 'فشل إنشاء الإرسالية' });
    }
};

// جلب إرساليات المستخدم
exports.getMyShipments = async (req, res) => {
    try {
        const shipments = await Shipment.find({ senderId: req.userId }).sort({ createdAt: -1 });
        res.json({ success: true, shipments });
    } catch (error) {
        console.error('getMyShipments error:', error);
        res.status(500).json({ error: 'فشل جلب الإرساليات' });
    }
};

// جلب الإرساليات المتاحة (للمندوب) - مفلترة حسب نوع المركبة
exports.getAvailableShipments = async (req, res) => {
    try {
        // التحقق: هل المندوب لديه طلب/إرسالية نشطة؟
        const courierId = req.userId;
        if (courierId) {
            const isBusy = await courierHasActiveTask(courierId);
            if (isBusy) {
                return res.json({ success: true, shipments: [], busy: true });
            }
        }

        const { vehicleType } = req.query;

        // فلترة حسب نوع المركبة:
        // small -> motorcycle فقط
        // medium -> tuk_tuk فقط
        // large -> car فقط
        const sizeFilter = {};
        if (vehicleType) {
            const vehicleToSizes = {
                'motorcycle': ['small'],
                'tuk_tuk': ['medium'],
                'car': ['large'],
            };
            const allowedSizes = vehicleToSizes[vehicleType];
            if (allowedSizes) {
                sizeFilter.size = { $in: allowedSizes };
            }
        }

        const shipments = await Shipment.find({ status: 'pending', ...sizeFilter }).sort({ createdAt: -1 });
        res.json({ success: true, shipments });
    } catch (error) {
        console.error('getAvailableShipments error:', error);
        res.status(500).json({ error: 'فشل جلب الإرساليات' });
    }
};

// جلب إرساليات المندوب
exports.getCourierShipments = async (req, res) => {
    try {
        const shipments = await Shipment.find({ courierId: req.userId }).sort({ createdAt: -1 });
        res.json({ success: true, shipments });
    } catch (error) {
        console.error('getCourierShipments error:', error);
        res.status(500).json({ error: 'فشل جلب الإرساليات' });
    }
};

// قبول إرسالية (مندوب)
exports.acceptShipment = async (req, res) => {
    try {
        const { id } = req.params;
        const courierId = req.userId;

        const courier = await User.findById(courierId);

        const shipment = await Shipment.findById(id);
        if (!shipment) return res.status(404).json({ error: 'الإرسالية غير موجودة' });
        if (shipment.status !== 'pending') return res.status(400).json({ error: 'الإرسالية غير متاحة' });

        // التحقق: هل المندوب لديه طلب/إرسالية نشطة بالفعل؟
        const isBusy = await courierHasActiveTask(courierId);
        if (isBusy) {
            return res.status(400).json({ error: 'لديك طلب أو إرسالية نشطة بالفعل. أكمل الطلب الحالي أولاً.' });
        }

        const price = shipment.agreedPrice || shipment.proposedPrice || 0;

        // حجز المبلغ من محفظة المرسل
        if (price > 0) {
            const sender = await User.findById(shipment.senderId);
            if (!sender) return res.status(404).json({ error: 'المرسل غير موجود' });

            const availableBalance = (sender.walletBalance || 0) - (sender.lockedAmount || 0);
            if (availableBalance < price) {
                return res.status(400).json({ error: `رصيدك غير كافي. المطلوب: ${price} ج.س، المتاح: ${availableBalance} ج.س` });
            }

            sender.lockedAmount = (sender.lockedAmount || 0) + price;
            await sender.save();
            console.log(`🔒 Locked ${price} from sender ${shipment.senderId} for shipment ${shipment.shipmentId}`);
        }

        shipment.courierId = courierId;
        shipment.courierName = courier?.name || '';
        shipment.courierPhone = courier?.phone || '';
        shipment.agreedPrice = price;
        shipment.status = 'accepted';
        await shipment.save();

        // إشعار المرسل بقبول الإرسالية
        try {
            await notificationService.createNotification(
                shipment.senderId,
                'shipment_status',
                'تم قبول إرساليتك 🚚',
                `المندوب ${courier?.name || ''} قبل إرساليتك #${shipment.shipmentId}`,
                { shipmentId: shipment._id.toString() },
            );
        } catch (e) {
            console.log('Shipment accept notification failed:', e.message);
        }

        res.json({ success: true, shipment });
    } catch (error) {
        console.error('acceptShipment error:', error);
        res.status(500).json({ error: 'فشل قبول الإرسالية' });
    }
};

// تحديث حالة الإرسالية
exports.updateShipmentStatus = async (req, res) => {
    try {
        const { id } = req.params;
        const { status, agreedPrice } = req.body;

        const validStatuses = ['pending', 'accepted', 'picked_up', 'delivered', 'cancelled'];
        if (status && !validStatuses.includes(status)) {
            return res.status(400).json({ error: 'حالة غير صالحة' });
        }

        const shipment = await Shipment.findById(id);
        if (!shipment) return res.status(404).json({ error: 'الإرسالية غير موجودة' });

        const oldStatus = shipment.status;
        if (status && status !== shipment.status) {
            shipment.status = status;
            if (status === 'picked_up') {
                shipment.pickedUpAt = new Date();
                shipment.deliveryPin = String(Math.floor(1000 + Math.random() * 9000));
            }
            if (status === 'delivered') shipment.deliveredAt = new Date();
        }
        if (agreedPrice !== undefined) {
            shipment.agreedPrice = agreedPrice;
        }
        await shipment.save();

        // إشعار المرسل بتغيير حالة الإرسالية
        if (status && status !== oldStatus) {
            try {
                const statusNames = {
                    pending: 'قيد الانتظار',
                    accepted: 'تم القبول',
                    picked_up: 'تم الاستلام',
                    delivered: 'تم التسليم',
                    cancelled: 'ملغية',
                };
                await notificationService.createNotification(
                    shipment.senderId,
                    'shipment_status',
                    'تحديث حالة الإرسالية 📦',
                    `تم تحديث حالة إرساليتك #${shipment.shipmentId} إلى: ${statusNames[status] || status}`,
                    { shipmentId: shipment._id.toString() },
                );
            } catch (e) {
                console.log('Shipment status notification failed:', e.message);
            }
        }

        res.json({ success: true, shipment });
    } catch (error) {
        console.error('updateShipmentStatus error:', error);
        res.status(500).json({ error: 'فشل تحديث الحالة' });
    }
};

// جلب إرسالية واحدة
exports.getShipment = async (req, res) => {
    try {
        const shipment = await Shipment.findById(req.params.id);
        if (!shipment) return res.status(404).json({ error: 'الإرسالية غير موجودة' });
        res.json({ success: true, shipment });
    } catch (error) {
        console.error('getShipment error:', error);
        res.status(500).json({ error: 'فشل جلب الإرسالية' });
    }
};

// التحقق من باركود تسليم الإرسالية
exports.verifyShipmentBarcode = async (req, res) => {
    try {
        let { barcode } = req.body;
        if (!barcode) return res.status(400).json({ error: 'الباركود مطلوب' });

        barcode = barcode.trim();
        console.log('verifyShipmentBarcode - received barcode:', JSON.stringify(barcode));

        // تحليل الباركود: SHIPMENT_DELIVERY:mongoId:shipmentId
        const parts = barcode.split(':');
        if (parts.length < 3 || parts[0] !== 'SHIPMENT_DELIVERY') {
            return res.status(400).json({ error: 'باركود غير صالح', received: barcode });
        }

        const mongoId = parts[1];
        const shipment = await Shipment.findById(mongoId);
        if (!shipment) return res.status(404).json({ error: 'الإرسالية غير موجودة' });

        if (shipment.status === 'delivered') {
            return res.json({ success: true, shipment, message: 'تم التسليم مسبقاً' });
        }

        if (shipment.status !== 'picked_up') {
            return res.status(400).json({ error: 'الإرسالية ليست في حالة التوصيل' });
        }

        shipment.status = 'delivered';
        shipment.deliveredAt = new Date();
        await shipment.save();

        // === التحويل المالي: من المرسل إلى المندوب ===
        const deliveryFee = shipment.agreedPrice || shipment.proposedPrice || 0;
        if (shipment.courierId && deliveryFee > 0) {
            try {
                // فك الحجز + خصم من محفظة المرسل
                const sender = await User.findById(shipment.senderId);
                if (sender) {
                    sender.lockedAmount = Math.max(0, (sender.lockedAmount || 0) - deliveryFee);
                    sender.walletBalance = Math.max(0, (sender.walletBalance || 0) - deliveryFee);
                    await sender.save();

                    await Transaction.create({
                        userId: shipment.senderId,
                        type: 'delivery_fee',
                        amount: -deliveryFee,
                        description: `رسوم إرسالية ${shipment.shipmentId}`,
                        orderId: shipment._id,
                    });
                    console.log(`✅ Deducted ${deliveryFee} from sender ${shipment.senderId} for shipment ${shipment.shipmentId}`);
                }

                // إضافة المبلغ لمحفظة المندوب
                const courier = await User.findById(shipment.courierId);
                if (courier) {
                    courier.walletBalance = (courier.walletBalance || 0) + deliveryFee;
                    await courier.save();

                    await Transaction.create({
                        userId: shipment.courierId,
                        type: 'delivery_earning',
                        amount: deliveryFee,
                        description: `أجرة إرسالية ${shipment.shipmentId}`,
                        orderId: shipment._id,
                    });
                    console.log(`✅ Transferred ${deliveryFee} to courier ${shipment.courierId} for shipment ${shipment.shipmentId}`);
                }
            } catch (transferError) {
                console.error('Shipment transfer error (shipment still delivered):', transferError);
            }
        }

        // إشعار المرسل باكتمال التسليم
        try {
            const fee = shipment.agreedPrice || shipment.proposedPrice || 0;
            await notificationService.createNotification(
                shipment.senderId,
                'delivery_discount',
                'تم تسليم إرساليتك بنجاح! ✅',
                fee > 0
                    ? `تم تسليم إرساليتك #${shipment.shipmentId} بنجاح. تم خصم رسوم التوصيل ${fee} ج.س`
                    : `تم تسليم إرساليتك #${shipment.shipmentId} بنجاح.`,
                { shipmentId: shipment._id.toString(), amount: fee },
            );
        } catch (e) {
            console.log('Shipment delivery notification failed:', e.message);
        }

        res.json({ success: true, shipment });
    } catch (error) {
        console.error('verifyShipmentBarcode error:', error);
        res.status(500).json({ error: 'فشل التحقق من الباركود' });
    }
};

// تأكيد تسليم الإرسالية بواسطة رمز PIN
exports.verifyShipmentPin = async (req, res) => {
    try {
        const { pin, shipmentId } = req.body;
        if (!pin || !shipmentId) {
            return res.status(400).json({ error: 'رمز PIN ومعرف الإرسالية مطلوبان' });
        }

        const shipment = await Shipment.findById(shipmentId);
        if (!shipment) return res.status(404).json({ error: 'الإرسالية غير موجودة' });

        if (shipment.status !== 'picked_up') {
            return res.status(400).json({ error: 'الإرسالية ليست في حالة التوصيل' });
        }

        if (shipment.deliveryPin !== pin) {
            return res.status(400).json({ error: 'رمز PIN غير صحيح' });
        }

        shipment.status = 'delivered';
        shipment.deliveredAt = new Date();
        await shipment.save();

        // تسوية مالية
        try {
            const fee = shipment.agreedPrice || shipment.proposedPrice;
            if (shipment.courierId && fee > 0) {
                const sender = await User.findById(shipment.senderId);
                if (sender) {
                    sender.lockedAmount = Math.max(0, (sender.lockedAmount || 0) - fee);
                    sender.walletBalance = Math.max(0, (sender.walletBalance || 0) - fee);
                    await sender.save();
                    await Transaction.create({
                        userId: shipment.senderId, type: 'shipment_fee', amount: -fee,
                        description: `رسوم إرسالية ${shipment.shipmentId}`, shipmentId: shipment._id,
                    });
                }
                const courier = await User.findById(shipment.courierId);
                if (courier) {
                    courier.walletBalance = (courier.walletBalance || 0) + fee;
                    await courier.save();
                    await Transaction.create({
                        userId: shipment.courierId, type: 'delivery_earning', amount: fee,
                        description: `أجرة إرسالية ${shipment.shipmentId}`, shipmentId: shipment._id,
                    });
                }
            }
        } catch (e) { console.error('Shipment fee error:', e); }

        console.log(`✅ Shipment ${shipment.shipmentId} delivered via PIN`);

        // إشعار المرسل باكتمال التسليم
        try {
            const pinFee = shipment.agreedPrice || shipment.proposedPrice || 0;
            await notificationService.createNotification(
                shipment.senderId,
                'delivery_discount',
                'تم تسليم إرساليتك بنجاح! ✅',
                pinFee > 0
                    ? `تم تسليم إرساليتك #${shipment.shipmentId} بنجاح. تم خصم رسوم التوصيل ${pinFee} ج.س`
                    : `تم تسليم إرساليتك #${shipment.shipmentId} بنجاح.`,
                { shipmentId: shipment._id.toString(), amount: pinFee },
            );
        } catch (e) {
            console.log('Shipment PIN delivery notification failed:', e.message);
        }

        res.json({ success: true, shipment, message: 'تم تأكيد التسليم بنجاح' });
    } catch (error) {
        console.error('Verify shipment PIN error:', error);
        res.status(500).json({ error: 'فشل التحقق من رمز PIN' });
    }
};
