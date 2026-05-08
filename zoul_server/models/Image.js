const mongoose = require('mongoose');

const imageSchema = new mongoose.Schema({
    data: { type: String, required: true }, // Base64 encoded image
    contentType: { type: String, default: 'image/jpeg' },
    filename: { type: String },
    uploadedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
}, { timestamps: true });

module.exports = mongoose.model('Image', imageSchema);
