const twilio = require('twilio');
const config = require('../config/config');

// Twilio Client
const client = twilio(config.twilioAccountSid, config.twilioAuthToken);
const TWILIO_WHATSAPP_FROM = `whatsapp:${config.twilioWhatsappNumber}`;

/**
 * إرسال كود OTP عبر WhatsApp (Twilio)
 */
const sendOtp = async (phone, code) => {
    // Format phone for WhatsApp
    let formattedPhone = phone.replace(/[^0-9+]/g, '');
    if (!formattedPhone.startsWith('+')) {
        formattedPhone = `+${formattedPhone}`;
    }

    const message =
        `زول ماركت - كود التحقق\n` +
        `━━━━━━━━━━━━━━━\n\n` +
        `كود التحقق الخاص بك:\n\n` +
        `*${code}*\n\n` +
        `صالح لمدة 5 دقائق فقط.\n` +
        `لا تشارك هذا الكود مع أي شخص.\n\n` +
        `━━━━━━━━━━━━━━━\n` +
        `zoulmarket.com`;

    try {
        const result = await client.messages.create({
            body: message,
            from: TWILIO_WHATSAPP_FROM,
            to: `whatsapp:${formattedPhone}`,
        });
        console.log(`✅ Twilio WhatsApp OTP sent to ${formattedPhone} (SID: ${result.sid})`);
        return result;
    } catch (error) {
        console.error(`❌ Twilio WhatsApp error:`, error.message);
        throw error;
    }
};

/**
 * إرسال رسالة عامة عبر WhatsApp (Twilio)
 */
const sendWhatsApp = async (phone, message) => {
    let formattedPhone = phone.replace(/[^0-9+]/g, '');
    if (!formattedPhone.startsWith('+')) {
        formattedPhone = `+${formattedPhone}`;
    }

    try {
        const result = await client.messages.create({
            body: message,
            from: TWILIO_WHATSAPP_FROM,
            to: `whatsapp:${formattedPhone}`,
        });
        console.log(`✅ Twilio WhatsApp message sent to ${formattedPhone}`);
        return result;
    } catch (error) {
        console.error(`❌ Twilio WhatsApp send error:`, error.message);
        throw error;
    }
};

// رسالة ترحيب للمستخدم الجديد
const sendWelcome = async (phone, name) => {
    const greeting = name ? `أهلاً ${name}` : 'أهلاً بك';
    const message =
        `زول ماركت\n` +
        `━━━━━━━━━━━━━━━\n\n` +
        `${greeting} في زول ماركت! 🎉\n\n` +
        `حسابك جاهز الآن.\n` +
        `تصفّح المتجر واطلب منتجاتك المفضلة.\n\n` +
        `━━━━━━━━━━━━━━━\n` +
        `zoulmarket.com`;
    await sendWhatsApp(phone, message);
};

// رسالة للتاجر: حسابك قيد المراجعة
const sendMerchantPending = async (phone, storeName) => {
    const message =
        `زول ماركت - تسجيل تاجر\n` +
        `━━━━━━━━━━━━━━━\n\n` +
        `تم استلام طلب تسجيل متجرك` +
        (storeName ? ` "${storeName}"` : '') + `.\n\n` +
        `حسابك الآن قيد المراجعة من الإدارة.\n` +
        `يمكنك إضافة منتجاتك من الآن، لكنها لن تظهر\n` +
        `للمستخدمين حتى يتم توثيق حسابك.\n\n` +
        `سيتم إشعارك فور اكتمال المراجعة.\n\n` +
        `━━━━━━━━━━━━━━━\n` +
        `zoulmarket.com`;
    await sendWhatsApp(phone, message);
};

// رسالة للتاجر: تم توثيق حسابك
const sendMerchantApproved = async (phone, storeName) => {
    const message =
        `زول ماركت - توثيق ناجح ✅\n` +
        `━━━━━━━━━━━━━━━\n\n` +
        `تهانينا! تم توثيق متجرك` +
        (storeName ? ` "${storeName}"` : '') + ` بنجاح.\n\n` +
        `منتجاتك الآن مرئية لجميع المستخدمين.\n` +
        `ابدأ بإضافة منتجاتك واستقبال الطلبات!\n\n` +
        `━━━━━━━━━━━━━━━\n` +
        `zoulmarket.com`;
    await sendWhatsApp(phone, message);
};

// رسالة للتاجر: تم رفض حسابك
const sendMerchantRejected = async (phone, storeName, reason) => {
    const message =
        `زول ماركت - طلب التوثيق\n` +
        `━━━━━━━━━━━━━━━\n\n` +
        `نأسف، تم رفض طلب توثيق متجرك` +
        (storeName ? ` "${storeName}"` : '') + `.\n\n` +
        (reason ? `السبب: ${reason}\n\n` : '') +
        `يمكنك تعديل بياناتك وإعادة التقديم.\n` +
        `للاستفسار تواصل مع الدعم.\n\n` +
        `━━━━━━━━━━━━━━━\n` +
        `zoulmarket.com`;
    await sendWhatsApp(phone, message);
};

module.exports = {
    init: () => console.log('✅ Twilio WhatsApp Bot ready (no initialization needed)'),
    sendOtp,
    sendWelcome,
    sendMerchantPending,
    sendMerchantApproved,
    sendMerchantRejected,
};
