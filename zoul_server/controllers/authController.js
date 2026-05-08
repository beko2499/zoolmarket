const jwt = require('jsonwebtoken');
const config = require('../config/config');
const User = require('../models/User');
const Otp = require('../models/Otp');
const emailService = require('../services/emailService');
const notificationService = require('../services/notificationService');

// Generate JWT token
const generateToken = (userId) => {
    return jwt.sign({ userId }, config.jwtSecret, { expiresIn: config.jwtExpiresIn });
};

// Generate 6-digit OTP
const generateOtp = () => {
    return Math.floor(100000 + Math.random() * 900000).toString();
};

// Generate wallet ID
const generateWalletId = () => {
    const code = (Date.now() % 1000000).toString().padStart(6, '0');
    return `ZM${code}`;
};

exports.sendOtp = async (req, res) => {
    try {
        const { phone, email } = req.body;

        if (!phone || !email) {
            return res.status(400).json({ error: 'رقم الهاتف والبريد الإلكتروني مطلوبين' });
        }

        // Generate OTP
        const code = generateOtp();
        const expiresAt = new Date(Date.now() + 5 * 60 * 1000); // 5 minutes

        // Delete any existing OTP for this phone
        await Otp.deleteMany({ phone });

        // Save new OTP
        await Otp.create({ phone, code, channel: 'email', expiresAt });

        // Send OTP via email
        await emailService.sendOtp(email, code);

        res.json({
            success: true,
            message: 'تم إرسال كود التحقق على بريدك الإلكتروني',
        });
    } catch (error) {
        console.error('Send OTP error:', error.message);
        res.status(500).json({ error: 'فشل إرسال كود التحقق: ' + error.message });
    }
};

exports.verifyOtp = async (req, res) => {
    try {
        const { phone, code, password, name, email } = req.body;

        if (!phone || !code || !password) {
            return res.status(400).json({ error: 'جميع الحقول مطلوبة' });
        }

        // Find valid OTP
        const otp = await Otp.findOne({
            phone,
            code,
            expiresAt: { $gt: new Date() },
            verified: false,
        });

        if (!otp) {
            return res.status(400).json({ error: 'كود التحقق غير صحيح أو منتهي الصلاحية' });
        }

        // Mark OTP as verified
        otp.verified = true;
        await otp.save();

        // Check if user already exists
        let user = await User.findOne({ phone });
        let isNewUser = false;

        // expectedRole from client (user/merchant/courier)
        const expectedRole = req.body.expectedRole;

        if (user) {
            // User exists - check role match
            if (expectedRole && user.role !== expectedRole) {
                const roleNames = { user: 'المتجر', merchant: 'التاجر', courier: 'المندوب' };
                return res.status(403).json({
                    error: `هذا الحساب مسجل كـ ${roleNames[user.role] || user.role}. لا يمكنك استخدامه في تطبيق ${roleNames[expectedRole] || expectedRole}. يرجى إنشاء حساب جديد.`,
                    code: 'ROLE_MISMATCH',
                });
            }
            // User exists - update password if needed
            user.password = password;
            if (name) user.name = name;
            if (email) user.email = email;
            await user.save();
        } else {
            // New user
            isNewUser = true;
            const walletId = generateWalletId();
            user = await User.create({
                phone,
                password,
                name: name || '',
                email: email || '',
                walletId,
                isVerified: expectedRole === 'courier' ? false : true,
                role: expectedRole || 'user',
                accountStatus: expectedRole === 'courier' ? 'pending' : 'approved',
            });
        }

        const token = generateToken(user._id);
        const userData = user.toJSON();

        // Send welcome email for new users
        if (isNewUser && email) {
            try {
                await emailService.sendWelcome(email, name);
            } catch (e) {
                console.log('Welcome email failed:', e.message);
            }
        }

        // Send welcome notification for new users
        if (isNewUser) {
            try {
                if (user.role === 'merchant') {
                    await notificationService.createNotification(
                        user._id.toString(),
                        'merchant_welcome',
                        'مرحباً بك كتاجر في زول ماركت! 🏪',
                        `أهلاً ${name || 'بك'}! حسابك كتاجر تم إنشاؤه بنجاح. أكمل بيانات متجرك للبدء.`,
                    );
                } else if (user.role === 'courier') {
                    await notificationService.createNotification(
                        user._id.toString(),
                        'welcome',
                        'مرحباً بك في زول كوريير! 🚚',
                        `أهلاً ${name || 'بك'}! حسابك كمندوب تم إنشاؤه. أكمل بياناتك للبدء بالتوصيل.`,
                    );
                } else {
                    await notificationService.createNotification(
                        user._id.toString(),
                        'welcome',
                        'مرحباً بك في زول ماركت! 🎉',
                        `أهلاً ${name || 'بك'}! حسابك جاهز للاستخدام. استمتع بالتسوق والخدمات المميزة.`,
                    );
                }
            } catch (e) {
                console.log('Welcome notification failed:', e.message);
            }
        }

        res.json({
            success: true,
            token,
            user: userData,
            isNewUser,
        });
    } catch (error) {
        console.error('Verify OTP error:', error);
        res.status(500).json({ error: 'فشل التحقق' });
    }
};

exports.login = async (req, res) => {
    try {
        const { phone, password, expectedRole } = req.body;

        if (!phone || !password) {
            return res.status(400).json({ error: 'رقم الهاتف وكلمة المرور مطلوبين' });
        }

        const user = await User.findOne({ phone });
        if (!user) {
            return res.status(401).json({ error: 'رقم الهاتف غير مسجل' });
        }

        // Role validation - prevent cross-app login
        if (expectedRole && user.role !== expectedRole) {
            const roleNames = { user: 'المتجر', merchant: 'التاجر', courier: 'المندوب' };
            return res.status(403).json({
                error: `هذا الحساب مسجل كـ ${roleNames[user.role] || user.role}. لا يمكنك استخدامه في تطبيق ${roleNames[expectedRole] || expectedRole}. يرجى إنشاء حساب جديد.`,
                code: 'ROLE_MISMATCH',
            });
        }

        const isMatch = await user.comparePassword(password);
        if (!isMatch) {
            return res.status(401).json({ error: 'كلمة المرور غير صحيحة' });
        }

        const token = generateToken(user._id);
        const userData = user.toJSON();

        res.json({
            success: true,
            token,
            user: userData,
        });
    } catch (error) {
        console.error('Login error:', error);
        res.status(500).json({ error: 'فشل تسجيل الدخول' });
    }
};

exports.getMe = async (req, res) => {
    try {
        const user = await User.findById(req.userId);
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        res.json({
            success: true,
            user: user.toJSON(),
        });
    } catch (error) {
        console.error('Get me error:', error);
        res.status(500).json({ error: 'فشل جلب البيانات' });
    }
};

exports.updateProfile = async (req, res) => {
    try {
        const userId = req.userId;
        const updates = req.body;

        // Only allow role upgrade to merchant/courier, never to admin
        if (updates.role && !['merchant', 'courier'].includes(updates.role)) {
            delete updates.role;
        }

        // When upgrading to courier/merchant (role change), set status to pending for admin review
        // But do NOT reset status if user is already that role (just editing info)
        if (updates.role === 'courier' || updates.role === 'merchant') {
            const currentUser = await User.findById(userId);
            if (currentUser && currentUser.role !== updates.role) {
                updates.accountStatus = 'pending';
            } else {
                // Already same role, don't change status - just remove role from updates
                delete updates.role;
            }
        }

        delete updates.walletBalance;
        delete updates.lockedAmount;

        const user = await User.findByIdAndUpdate(
            userId,
            { $set: updates },
            { new: true, runValidators: true }
        );

        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        // إشعار التاجر/المندوب بعد إرسال معلومات التسجيل لأول مرة فقط
        if (updates.accountStatus === 'pending') {
            try {
                if (updates.role === 'merchant' || updates.merchantInfo) {
                    await notificationService.createNotification(
                        userId,
                        'registration_submitted',
                        'تم إرسال بيانات متجرك بنجاح! 📋',
                        'بيانات متجرك قيد المراجعة. سيتم إشعارك عند الموافقة على حسابك.',
                    );
                } else if (updates.role === 'courier' || updates.courierInfo) {
                    await notificationService.createNotification(
                        userId,
                        'registration_submitted',
                        'تم إرسال بياناتك بنجاح! 📋',
                        'بياناتك كمندوب قيد المراجعة. سيتم إشعارك عند الموافقة على حسابك.',
                    );
                }
            } catch (e) {
                console.log('Registration notification failed:', e.message);
            }
        }

        res.json({
            success: true,
            user: user.toJSON(),
        });
    } catch (error) {
        console.error('Update profile error:', error);
        res.status(500).json({ error: 'فشل تحديث البيانات' });
    }
};

exports.getUser = async (req, res) => {
    try {
        const user = await User.findById(req.params.id).select('-password');
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }
        res.json({ success: true, user: user.toJSON() });
    } catch (error) {
        console.error('Get user error:', error);
        res.status(500).json({ error: 'فشل جلب بيانات المستخدم' });
    }
};

// نسيت كلمة المرور - إرسال OTP على البريد
exports.forgotPassword = async (req, res) => {
    try {
        const { email } = req.body;
        if (!email) {
            return res.status(400).json({ error: 'البريد الإلكتروني مطلوب' });
        }

        // البحث عن مستخدم بهذا البريد
        const user = await User.findOne({ email: email.toLowerCase().trim() });
        if (!user) {
            return res.status(404).json({ error: 'لا يوجد حساب مسجل بهذا البريد الإلكتروني' });
        }

        // إنشاء وإرسال OTP
        const code = generateOtp();
        const expiresAt = new Date(Date.now() + 5 * 60 * 1000);

        await Otp.deleteMany({ phone: user.phone });
        await Otp.create({ phone: user.phone, code, channel: 'email', expiresAt });

        await emailService.sendOtp(email, code);

        res.json({
            success: true,
            message: 'تم إرسال كود التحقق على بريدك الإلكتروني',
            phone: user.phone, // نحتاجه للخطوة التالية
        });
    } catch (error) {
        console.error('Forgot password error:', error.message);
        res.status(500).json({ error: 'فشل إرسال كود التحقق: ' + error.message });
    }
};

// إعادة تعيين كلمة المرور
exports.resetPassword = async (req, res) => {
    try {
        const { email, code, newPassword } = req.body;

        if (!email || !code || !newPassword) {
            return res.status(400).json({ error: 'جميع الحقول مطلوبة' });
        }

        if (newPassword.length < 6) {
            return res.status(400).json({ error: 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' });
        }

        // البحث عن المستخدم
        const user = await User.findOne({ email: email.toLowerCase().trim() });
        if (!user) {
            return res.status(404).json({ error: 'لا يوجد حساب مسجل بهذا البريد' });
        }

        // التحقق من OTP
        const otp = await Otp.findOne({
            phone: user.phone,
            code,
            expiresAt: { $gt: new Date() },
            verified: false,
        });

        if (!otp) {
            return res.status(400).json({ error: 'كود التحقق غير صحيح أو منتهي الصلاحية' });
        }

        // تحديث كلمة المرور
        otp.verified = true;
        await otp.save();

        user.password = newPassword;
        await user.save();

        res.json({ success: true, message: 'تم تغيير كلمة المرور بنجاح' });
    } catch (error) {
        console.error('Reset password error:', error.message);
        res.status(500).json({ error: 'فشل تغيير كلمة المرور' });
    }
};

// التحقق بـ OTP ثم تحديث بيانات الحساب (هاتف/بريد/كلمة مرور)
exports.verifyAndUpdate = async (req, res) => {
    try {
        const { email, code, field, value } = req.body;

        if (!email || !code || !field || !value) {
            return res.status(400).json({ error: 'جميع الحقول مطلوبة' });
        }

        const allowedFields = ['phone', 'email', 'password'];
        if (!allowedFields.includes(field)) {
            return res.status(400).json({ error: 'حقل غير مسموح' });
        }

        // البحث عن المستخدم أولاً
        const user = await User.findOne({ email: email.toLowerCase().trim() });
        if (!user) {
            return res.status(404).json({ error: 'المستخدم غير موجود' });
        }

        // التحقق من OTP (مخزن بحقل phone)
        const otp = await Otp.findOne({ phone: user.phone, code, channel: 'email' });
        if (!otp) {
            return res.status(400).json({ error: 'كود التحقق غير صحيح أو منتهي' });
        }

        // حذف OTP بعد الاستخدام
        await Otp.deleteMany({ phone: user.phone });

        // التحقق من عدم تكرار البريد أو الهاتف
        if (field === 'email') {
            const exists = await User.findOne({ email: value, _id: { $ne: user._id } });
            if (exists) return res.status(400).json({ error: 'البريد مستخدم بالفعل' });
            user.email = value;
        } else if (field === 'phone') {
            const exists = await User.findOne({ phone: value, _id: { $ne: user._id } });
            if (exists) return res.status(400).json({ error: 'رقم الهاتف مستخدم بالفعل' });
            user.phone = value;
        } else if (field === 'password') {
            if (value.length < 6) return res.status(400).json({ error: 'كلمة المرور قصيرة جداً' });
            user.password = value;
        }

        await user.save();

        res.json({ success: true, message: 'تم التحديث بنجاح', user: user.toJSON() });
    } catch (error) {
        console.error('Verify and update error:', error.message);
        res.status(500).json({ error: 'فشل التحديث' });
    }
};

// تحديث موقع المندوب الحالي
exports.updateCourierLocation = async (req, res) => {
    try {
        const { latitude, longitude } = req.body;

        if (latitude == null || longitude == null) {
            return res.status(400).json({ error: 'الإحداثيات مطلوبة' });
        }

        await User.findByIdAndUpdate(req.userId, {
            'courierInfo.currentLatitude': latitude,
            'courierInfo.currentLongitude': longitude,
            'courierInfo.locationUpdatedAt': new Date(),
        });

        res.json({ success: true });
    } catch (error) {
        console.error('Update courier location error:', error.message);
        res.status(500).json({ error: 'فشل تحديث الموقع' });
    }
};

// Search merchants by store name or user name
exports.searchMerchants = async (req, res) => {
    try {
        const { q } = req.query;
        if (!q || q.trim().length === 0) {
            return res.json({ success: true, merchants: [] });
        }

        const regex = new RegExp(q.trim(), 'i');
        const merchants = await User.find({
            role: 'merchant',
            accountStatus: 'approved',
            $or: [
                { 'merchantInfo.storeName': regex },
                { name: regex },
            ],
        })
            .select('_id name profileImage city isVerified merchantInfo.storeName merchantInfo.rating merchantInfo.totalOrders merchantInfo.coverImage')
            .limit(20)
            .lean();

        const results = merchants.map(m => ({
            id: m._id,
            name: m.name,
            storeName: m.merchantInfo?.storeName || m.name,
            city: m.city || '',
            profileImage: m.profileImage || '',
            coverImage: m.merchantInfo?.coverImage || '',
            rating: m.merchantInfo?.rating || 0,
            totalOrders: m.merchantInfo?.totalOrders || 0,
            verified: m.isVerified || false,
        }));

        res.json({ success: true, merchants: results });
    } catch (error) {
        console.error('Search merchants error:', error.message);
        res.status(500).json({ error: 'فشل البحث عن المتاجر' });
    }
};
