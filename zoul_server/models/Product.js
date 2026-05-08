const mongoose = require('mongoose');

const productSchema = new mongoose.Schema({
    name: { type: String, required: true },
    description: { type: String, default: '' },
    price: { type: Number, required: true },
    images: [{ type: String }],
    categoryId: { type: String, default: '' },
    merchantId: { type: String, required: true },
    merchantName: { type: String, default: '' },
    city: { type: String, default: '' },
    rating: { type: Number, default: 0 },
    stock: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
    isNegotiable: { type: Boolean, default: true },
    merchantVerified: { type: Boolean, default: false },
}, { timestamps: true });

// Index for searching
productSchema.index({ name: 'text', description: 'text' });
productSchema.index({ merchantId: 1 });
productSchema.index({ categoryId: 1 });
productSchema.index({ isActive: 1 });

module.exports = mongoose.model('Product', productSchema);
