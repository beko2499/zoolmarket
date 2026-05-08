const mongoose = require('mongoose');

const messageSchema = new mongoose.Schema({
    senderId: { type: String, required: true },
    senderName: { type: String, default: '' },
    text: { type: String, default: '' },
    type: { type: String, enum: ['text', 'priceProposal', 'system', 'image', 'confirmationRequest'], default: 'text' },
    imageUrl: { type: String, default: '' },
    priceProposal: {
        amount: { type: Number },
        status: { type: String, enum: ['pending', 'accepted', 'rejected', 'expired'], default: 'pending' },
        expiresAt: { type: Date },
    },
    isDelivered: { type: Boolean, default: false },
    isRead: { type: Boolean, default: false },
}, { timestamps: true });

const chatSchema = new mongoose.Schema({
    orderId: { type: String, default: '' },
    merchantId: { type: String, default: '' },
    participants: [{ type: String }],
    type: { type: String, enum: ['negotiation', 'delivery', 'general'], default: 'negotiation' },
    lastMessage: { type: String, default: '' },
    lastMessageTime: { type: Date, default: null },
    messages: [messageSchema],
}, { timestamps: true });

chatSchema.index({ orderId: 1 });
chatSchema.index({ participants: 1 });
chatSchema.index({ merchantId: 1, type: 1 });

module.exports = mongoose.model('Chat', chatSchema);
