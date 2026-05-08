const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema({
    userId: { type: String, required: true, index: true },
    type: {
        type: String,
        enum: [
            'welcome',
            'order_created',
            'shipment_created',
            'order_status',
            'shipment_status',
            'delivery_discount',
            'chat_message',
            'price_proposal',
            'admin',
            // Merchant types
            'merchant_welcome',
            'registration_submitted',
            'product_purchased',
            'stock_depleted',
            'courier_assigned',
            'amount_released',
            'order_cancelled',
            'wallet_recharge',
            // Courier types
            'account_approved',
            'account_rejected',
            'new_order_available',
            'new_shipment_available',
            // Broadcast types
            'broadcast_offer',
            'broadcast_announcement',
        ],
        required: true,
    },
    title: { type: String, required: true },
    body: { type: String, required: true },
    data: {
        orderId: { type: String, default: null },
        shipmentId: { type: String, default: null },
        chatId: { type: String, default: null },
        amount: { type: Number, default: null },
    },
    isRead: { type: Boolean, default: false },
}, { timestamps: true });

notificationSchema.index({ userId: 1, isRead: 1 });
notificationSchema.index({ createdAt: -1 });

module.exports = mongoose.model('Notification', notificationSchema);
