const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

module.exports = {
  port: process.env.PORT || 3000,
  mongoUri: process.env.MONGODB_URI || 'mongodb://localhost:27017/zoul_market',
  jwtSecret: process.env.JWT_SECRET || 'zoul_market_default_secret',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '30d',
  telegramBotToken: process.env.TELEGRAM_BOT_TOKEN,
  telegramApiId: process.env.TELEGRAM_API_ID,
  telegramApiHash: process.env.TELEGRAM_API_HASH,
  telegramSession: process.env.TELEGRAM_SESSION,
  // Gmail for OTP emails
  gmailUser: process.env.GMAIL_USER || 'bekoabbas23@gmail.com',
  gmailAppPassword: process.env.GMAIL_APP_PASSWORD || 'umoi aapj dhvq dkif',
  maxFileSize: parseInt(process.env.MAX_FILE_SIZE) || 5 * 1024 * 1024,
  uploadDir: process.env.UPLOAD_DIR || './uploads',
  serverUrl: process.env.SERVER_URL || 'http://localhost:3000',
};
