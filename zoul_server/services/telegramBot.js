const { TelegramClient } = require('telegram');
const { StringSession } = require('telegram/sessions');
const { Api } = require('telegram');
const config = require('../config/config');

let client = null;
let isReady = false;

/**
 * تهيئة Telegram Client (MTProto) لإرسال OTP مباشرة بالرقم
 * يحتاج: TELEGRAM_API_ID, TELEGRAM_API_HASH, TELEGRAM_SESSION
 */
const initTelegramBot = async () => {
    const apiId = parseInt(config.telegramApiId);
    const apiHash = config.telegramApiHash;
    const sessionString = config.telegramSession || '';

    if (!apiId || !apiHash) {
        console.log('⚠️ Telegram Client: Missing API_ID or API_HASH. OTP via Telegram disabled.');
        console.log('   Get them from https://my.telegram.org/apps');
        return;
    }

    if (!sessionString) {
        console.log('⚠️ Telegram Client: No session string. Run "node telegram-login.js" to generate one.');
        return;
    }

    try {
        const session = new StringSession(sessionString);
        client = new TelegramClient(session, apiId, apiHash, {
            connectionRetries: 5,
        });

        await client.connect();
        isReady = true;
        console.log('✅ Telegram Client connected! Can send OTP to any phone number.');
    } catch (error) {
        console.error('❌ Telegram Client error:', error.message);
    }
};

/**
 * إرسال كود OTP لرقم هاتف عبر تلجرام
 * @param {string} phone - رقم الهاتف (مثلاً +249116134260)
 * @param {string} code - كود التحقق
 */
const sendOtp = async (phone, code) => {
    if (!client || !isReady) {
        console.log(`📱 Telegram OTP for ${phone}: ${code} (Client not ready)`);
        throw new Error('Telegram Client not ready');
    }

    try {
        // البحث عن المستخدم بالرقم
        const result = await client.invoke(
            new Api.contacts.ImportContacts({
                contacts: [
                    new Api.InputPhoneContact({
                        clientId: BigInt(Math.floor(Math.random() * 1000000)),
                        phone: phone,
                        firstName: 'Zoul',
                        lastName: 'User',
                    }),
                ],
            })
        );

        if (result.users && result.users.length > 0) {
            const user = result.users[0];

            const message =
                `🔐 كود التحقق من زول ماركت:\n\n` +
                `${code}\n\n` +
                `⏰ ينتهي خلال 5 دقائق\n` +
                `لا تشارك هذا الكود مع أي شخص.`;

            await client.sendMessage(user.id, { message });
            console.log(`✅ OTP sent to ${phone} via Telegram`);

            // حذف جهة الاتصال بعد الإرسال
            try {
                await client.invoke(
                    new Api.contacts.DeleteContacts({
                        id: [new Api.InputUser({ userId: user.id, accessHash: user.accessHash })],
                    })
                );
            } catch (e) {
                // تجاهل خطأ الحذف
            }
        } else {
            console.log(`⚠️ Phone ${phone} not on Telegram`);
            throw new Error('هذا الرقم غير مسجل في تلجرام');
        }
    } catch (error) {
        console.error(`❌ Telegram send error for ${phone}:`, error.message);
        throw error;
    }
};

module.exports = { init: initTelegramBot, sendOtp };
