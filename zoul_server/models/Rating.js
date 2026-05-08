const mongoose = require('mongoose');

const ratingSchema = new mongoose.Schema({
    merchantId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    userId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    rating: {
        type: Number,
        required: true,
        min: 1,
        max: 5,
    },
    createdAt: {
        type: Date,
        default: Date.now,
    },
});

// One rating per user per merchant
ratingSchema.index({ merchantId: 1, userId: 1 }, { unique: true });

module.exports = mongoose.model('Rating', ratingSchema);
