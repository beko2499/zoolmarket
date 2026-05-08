const mongoose = require('mongoose');

const broadcastNotificationSchema = new mongoose.Schema({
    title: { type: String, required: true },
    body: { type: String, required: true },
    type: {
        type: String,
        enum: ['offer', 'announcement', 'scheduled'],
        default: 'announcement',
    },
    targetRoles: [{
        type: String,
        enum: ['user', 'merchant', 'courier'],
    }],
    imageUrl: { type: String, default: '' },
    scheduledAt: { type: Date, default: null },
    status: {
        type: String,
        enum: ['pending', 'sent', 'cancelled'],
        default: 'pending',
    },
    sentAt: { type: Date, default: null },
    recipientCount: { type: Number, default: 0 },
    createdBy: { type: String, default: '' },
}, { timestamps: true });

broadcastNotificationSchema.index({ status: 1, scheduledAt: 1 });
broadcastNotificationSchema.index({ createdAt: -1 });

module.exports = mongoose.model('BroadcastNotification', broadcastNotificationSchema);
