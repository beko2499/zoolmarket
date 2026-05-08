const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const userSchema = new mongoose.Schema({
    phone: { type: String, required: true, unique: true },
    password: { type: String, required: true },
    name: { type: String, default: '' },
    email: { type: String, default: '' },
    role: { type: String, enum: ['user', 'merchant', 'courier', 'admin'], default: 'user' },
    accountStatus: { type: String, enum: ['guest', 'pending', 'approved', 'rejected', 'banned'], default: 'approved' },
    city: { type: String, default: '' },
    walletBalance: { type: Number, default: 0 },
    lockedAmount: { type: Number, default: 0 },
    walletId: { type: String, default: '' },
    profileImage: { type: String, default: '' },
    isVerified: { type: Boolean, default: false },
    fcmToken: { type: String, default: '' },

    // Merchant specific
    merchantInfo: {
        storeName: { type: String, default: '' },
        storeDescription: { type: String, default: '' },
        storeAddress: { type: String, default: '' },
        idCardImage: { type: String, default: '' },
        businessType: { type: String, default: '' },
        latitude: { type: Number },
        longitude: { type: Number },
        rating: { type: Number, default: 0 },
        totalOrders: { type: Number, default: 0 },
        coverImage: { type: String, default: '' },
    },

    // Courier specific
    courierInfo: {
        vehicleType: { type: String, default: '' },
        vehiclePlate: { type: String, default: '' },
        vehicleColor: { type: String, default: '' },
        vehicleModel: { type: String, default: '' },
        licenseImage: { type: String, default: '' },
        licenseBackImage: { type: String, default: '' },
        vehicleImage: { type: String, default: '' },
        vehicleImage2: { type: String, default: '' },
        vehicleImage3: { type: String, default: '' },
        vehicleImage4: { type: String, default: '' },
        vehicleRegImage: { type: String, default: '' },
        idCardImage: { type: String, default: '' },
        idCardBackImage: { type: String, default: '' },
        selfieImage: { type: String, default: '' },
        workCity: { type: String, default: '' },
        address: { type: String, default: '' },
        rating: { type: Number, default: 0 },
        totalDeliveries: { type: Number, default: 0 },
        isAvailable: { type: Boolean, default: true },
        currentLatitude: { type: Number, default: null },
        currentLongitude: { type: Number, default: null },
        locationUpdatedAt: { type: Date, default: null },
    },
}, { timestamps: true });

// Hash password before save
userSchema.pre('save', async function (next) {
    if (!this.isModified('password')) return next();
    this.password = await bcrypt.hash(this.password, 12);
    next();
});

// Compare password
userSchema.methods.comparePassword = async function (candidatePassword) {
    return bcrypt.compare(candidatePassword, this.password);
};

// Generate wallet ID
userSchema.pre('save', function (next) {
    if (!this.walletId) {
        const code = (Date.now() % 1000000).toString().padStart(6, '0');
        this.walletId = `ZM${code}`;
    }
    next();
});

// Don't return password in JSON
userSchema.methods.toJSON = function () {
    const obj = this.toObject();
    delete obj.password;
    return obj;
};

module.exports = mongoose.model('User', userSchema);
