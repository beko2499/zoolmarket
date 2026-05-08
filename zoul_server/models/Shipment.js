const mongoose = require('mongoose');

const shipmentSchema = new mongoose.Schema({
    shipmentId: { type: String, required: true, unique: true },
    senderId: { type: String, required: true },
    senderName: { type: String, default: '' },
    senderPhone: { type: String, default: '' },

    // موقع الاستلام
    pickupAddress: { type: String, required: true },
    pickupCity: { type: String, default: '' },
    pickupLatitude: { type: Number, default: null },
    pickupLongitude: { type: Number, default: null },

    // موقع التوصيل
    deliveryAddress: { type: String, required: true },
    deliveryCity: { type: String, default: '' },
    deliveryLatitude: { type: Number, default: null },
    deliveryLongitude: { type: Number, default: null },

    // تفاصيل الشحنة
    description: { type: String, required: true },
    image: { type: String, default: '' },
    size: {
        type: String,
        enum: ['small', 'medium', 'large'],
        default: 'small',
    },

    // الأسعار
    proposedPrice: { type: Number, required: true },
    agreedPrice: { type: Number, default: null },

    // رقم هاتف المرسل للتواصل
    phone: { type: String, default: '' },

    // المندوب
    courierId: { type: String, default: null },
    courierName: { type: String, default: '' },
    courierPhone: { type: String, default: '' },

    // الحالة
    status: {
        type: String,
        enum: ['pending', 'accepted', 'picked_up', 'delivered', 'cancelled'],
        default: 'pending',
    },

    pickedUpAt: { type: Date, default: null },
    deliveredAt: { type: Date, default: null },
    deliveryPin: { type: String, default: '' },
}, { timestamps: true });

shipmentSchema.index({ senderId: 1 });
shipmentSchema.index({ courierId: 1 });
shipmentSchema.index({ status: 1 });
shipmentSchema.index({ shipmentId: 1 });

module.exports = mongoose.model('Shipment', shipmentSchema);
