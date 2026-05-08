const mongoose = require('mongoose');

const transactionSchema = new mongoose.Schema({
    userId: { type: String, required: true },
    type: {
        type: String,
        enum: ['recharge', 'purchase', 'sale', 'saleIncoming', 'delivery', 'deliveryLock', 'deliveryEarning', 'withdraw', 'refund', 'deduction', 'delivery_fee', 'delivery_earning', 'shipment_fee'],
        required: true,
    },
    amount: { type: Number, required: true },
    description: { type: String, default: '' },
    orderId: { type: String, default: null },
    shipmentId: { type: String, default: null },
}, { timestamps: true });

transactionSchema.index({ userId: 1 });
transactionSchema.index({ orderId: 1 });

module.exports = mongoose.model('Transaction', transactionSchema);
