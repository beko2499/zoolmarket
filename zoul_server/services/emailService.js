const nodemailer = require('nodemailer');
const config = require('../config/config');

// Gmail SMTP transport (port 587 + STARTTLS)
const transporter = nodemailer.createTransport({
    host: 'smtp.gmail.com',
    port: 587,
    secure: false, // STARTTLS
    auth: {
        user: config.gmailUser,
        pass: config.gmailAppPassword,
    },
    connectionTimeout: 10000,
    greetingTimeout: 10000,
    socketTimeout: 15000,
});

/**
 * إرسال كود OTP عبر البريد الإلكتروني
 */
const sendOtp = async (email, code) => {
    const mailOptions = {
        from: `"زول ماركت" <${config.gmailUser}>`,
        to: email,
        subject: `كود التحقق: ${code}`,
        html: `
            <div dir="rtl" style="font-family: Arial, sans-serif; max-width: 480px; margin: auto; padding: 30px; border: 1px solid #eee; border-radius: 16px;">
                <h2 style="color: #E8734A; text-align: center; margin-bottom: 8px;">زول ماركت</h2>
                <hr style="border: 1px solid #f0f0f0;">
                <p style="text-align: center; font-size: 16px; color: #333;">كود التحقق الخاص بك:</p>
                <div style="text-align: center; margin: 20px 0;">
                    <span style="font-size: 36px; font-weight: bold; letter-spacing: 8px; color: #E8734A; background: #FFF3ED; padding: 12px 24px; border-radius: 12px;">${code}</span>
                </div>
                <p style="text-align: center; color: #888; font-size: 14px;">صالح لمدة 5 دقائق فقط</p>
                <p style="text-align: center; color: #aaa; font-size: 12px;">لا تشارك هذا الكود مع أي شخص</p>
                <hr style="border: 1px solid #f0f0f0;">
                <p style="text-align: center; color: #ccc; font-size: 11px;">zoulmarket.com</p>
            </div>
        `,
    };

    try {
        const info = await transporter.sendMail(mailOptions);
        console.log(`✅ OTP email sent to ${email} (${info.messageId})`);
        return info;
    } catch (error) {
        console.error(`❌ Email send error:`, error.message);
        throw error;
    }
};

/**
 * إرسال رسالة ترحيب
 */
const sendWelcome = async (email, name) => {
    const greeting = name ? `أهلاً ${name}` : 'أهلاً بك';
    const mailOptions = {
        from: `"زول ماركت" <${config.gmailUser}>`,
        to: email,
        subject: `${greeting} في زول ماركت! 🎉`,
        html: `
            <div dir="rtl" style="font-family: Arial, sans-serif; max-width: 480px; margin: auto; padding: 30px; border: 1px solid #eee; border-radius: 16px;">
                <h2 style="color: #E8734A; text-align: center;">زول ماركت</h2>
                <p style="text-align: center; font-size: 18px;">${greeting} في زول ماركت! 🎉</p>
                <p style="text-align: center; color: #666;">حسابك جاهز الآن. تصفّح المتجر واطلب منتجاتك المفضلة.</p>
            </div>
        `,
    };

    try {
        await transporter.sendMail(mailOptions);
        console.log(`✅ Welcome email sent to ${email}`);
    } catch (error) {
        console.error(`❌ Welcome email error:`, error.message);
    }
};

// Verify connection
const init = () => {
    transporter.verify((error) => {
        if (error) {
            console.error('❌ Email service error:', error.message);
        } else {
            console.log('✅ Email service ready (Gmail)');
        }
    });
};

module.exports = {
    init,
    sendOtp,
    sendWelcome,
};
