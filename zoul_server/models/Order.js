const mongoose = require('mongoose');

const orderItemSchema = new mongoose.Schema({
    productId: { type: String, required: true },
    productName: { type: String, required: true },
    productImage: { type: String, default: '' },
    price: { type: Number, required: true },
    quantity: { type: Number, required: true, default: 1 },
    note: { type: String, default: '' },
}, { _id: false });

const deliveryInfoSchema = new mongoose.Schema({
    city: { type: String, default: '' },
    address: { type: String, default: '' },
    description: { type: String, default: '' },
    phone: { type: String, default: '' },
    latitude: { type: Number },
    longitude: { type: Number },
    merchantLatitude: { type: Number },
    merchantLongitude: { type: Number },
    distance: { type: Number },
    proposedPrice: { type: Number },
    agreedPrice: { type: Number },
    isPublished: { type: Boolean, default: false },
}, { _id: false });

const orderSchema = new mongoose.Schema({
    orderId: { type: String, required: true, unique: true },
    userId: { type: String, required: true },
    userName: { type: String, default: '' },
    userPhone: { type: String, default: '' },
    merchantId: { type: String, required: true },
    merchantName: { type: String, default: '' },
    merchantPhone: { type: String, default: '' },
    merchantAddress: { type: String, default: '' },
    courierId: { type: String, default: null },
    items: [orderItemSchema],
    totalPrice: { type: Number, required: true },
    negotiatedPrice: { type: Number, default: null },
    deliveryPrice: { type: Number, default: null },
    status: {
        type: String,
        enum: ['pending', 'paid', 'pickup', 'delivering', 'delivered', 'cancelled'],
        default: 'pending',
    },
    deliveryInfo: { type: deliveryInfoSchema, default: null },
    pickupBarcode: { type: String, default: '' },
    deliveryBarcode: { type: String, default: '' },
    deliveryPin: { type: String, default: '' },
    courierRating: { type: Number, default: null, min: 1, max: 5 },
    isPrepared: { type: Boolean, default: false },
    paidAt: { type: Date, default: null },
    deliveredAt: { type: Date, default: null },
}, { timestamps: true });

orderSchema.index({ userId: 1 });
orderSchema.index({ merchantId: 1 });
orderSchema.index({ courierId: 1 });
orderSchema.index({ orderId: 1 });
orderSchema.index({ status: 1 });

module.exports = mongoose.model('Order', orderSchema);
