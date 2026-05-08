/**
 * Telegram Session Generator
 * ============================
 * شغّل هذا السكريبت على السيرفر لإنشاء session string
 * 
 * الخطوات:
 * 1. cd /opt/zoul_server
 * 2. npm install telegram input
 * 3. node telegram-login.js
 * 4. أدخل رقم هاتفك (مع رمز الدولة)
 * 5. أدخل الكود اللي يوصلك على تلجرام
 * 6. انسخ الـ session string واضفها في .env
 */

const { TelegramClient } = require('telegram');
const { StringSession } = require('telegram/sessions');
const input = require('input');

const API_ID = 35786146;
const API_HASH = '2006de1d8039592580413c0b70c52045';

(async () => {
    console.log('');
    console.log('🔐 Telegram Session Generator - Zoul Market');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('');

    const session = new StringSession('');
    const client = new TelegramClient(session, API_ID, API_HASH, {
        connectionRetries: 5,
    });

    await client.start({
        phoneNumber: async () => await input.text('📱 أدخل رقم هاتفك (مثال: +249123456789): '),
        password: async () => await input.text('🔑 كلمة مرور التحقق بخطوتين (اضغط Enter إذا ما في): '),
        phoneCode: async () => await input.text('📨 أدخل الكود من تلجرام: '),
        onError: (err) => console.log('❌ خطأ:', err.message),
    });

    console.log('');
    console.log('✅ تم تسجيل الدخول بنجاح!');
    console.log('');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('📋 Session String (انسخها وضعها في .env):');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('');
    console.log(client.session.save());
    console.log('');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('');
    console.log('أضف هذا السطر في /opt/zoul_server/.env:');
    console.log(`TELEGRAM_SESSION=${client.session.save()}`);
    console.log('');
    console.log('ثم أعد تشغيل السيرفر: pm2 restart zoul-server');

    await client.disconnect();
    process.exit(0);
})();
