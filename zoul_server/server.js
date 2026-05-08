const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const cors = require('cors');
const path = require('path');
const config = require('./config/config');
const connectDB = require('./config/db');

// Initialize Express
const app = express();
const server = http.createServer(app);

// Socket.io
const io = new Server(server, {
    cors: { origin: '*', methods: ['GET', 'POST'] },
});
app.set('io', io);

// Middleware
app.use(cors());
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ extended: true }));

// Static files (uploaded images)
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Admin dashboard (built Vite app)
const adminPath = path.join(__dirname, '..', 'zoul_admin', 'dist');
app.use('/admin', express.static(adminPath));
// SPA fallback for React Router
app.get('/admin/*', (req, res) => {
    res.sendFile(path.join(adminPath, 'index.html'));
});

// Landing page
const landingPath = path.join(__dirname, 'landing');
app.use('/landing', express.static(landingPath));
app.get('/landing/*', (req, res) => {
    res.sendFile(path.join(landingPath, 'index.html'));
});

// API Routes
app.use('/api/auth', require('./routes/auth'));
app.use('/api/products', require('./routes/products'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/chats', require('./routes/chats'));
app.use('/api/wallet', require('./routes/wallet'));
app.use('/api/upload', require('./routes/upload'));
app.use('/api/categories', require('./routes/categories'));
app.use('/api/ratings', require('./routes/ratings'));
app.use('/api/admin', require('./routes/admin'));
app.use('/api/shipments', require('./routes/shipments'));
app.use('/api/notifications', require('./routes/notifications'));

// Serve images from MongoDB
const uploadController = require('./controllers/uploadController');
app.get('/api/images/:id', uploadController.serveImage);

// Landing page feedback -> Telegram
app.post('/api/landing-feedback', async (req, res) => {
    try {
        const { name, rating, usability, liked, issues, suggestions, wouldUse } = req.body;

        const usabilityMap = { very_easy: 'سهل جداً 😍', easy: 'سهل 😊', medium: 'متوسط 😐', hard: 'صعب 😕' };
        const wouldUseMap = { definitely: 'أكيد! 🔥', probably: 'غالباً 👍', maybe: 'ممكن 🤔', no: 'لا 👎' };

        const stars = '⭐'.repeat(parseInt(rating) || 0) + '☆'.repeat(5 - (parseInt(rating) || 0));

        let msg = `📝 *رأي جديد من صفحة الهبوط*\n`;
        msg += `━━━━━━━━━━━━━━━━━━━━\n`;
        if (name) msg += `👤 *الاسم:* ${name}\n`;
        msg += `⭐ *التقييم:* ${stars} (${rating}/5)\n`;
        if (usability) msg += `📱 *سهولة الاستخدام:* ${usabilityMap[usability] || usability}\n`;
        if (liked) msg += `💚 *أكثر شي عجبه:*\n${liked}\n`;
        if (issues) msg += `🐛 *مشاكل واجهها:*\n${issues}\n`;
        if (suggestions) msg += `💡 *اقتراحات:*\n${suggestions}\n`;
        if (wouldUse) msg += `🎯 *يستخدمه لو نزل رسمياً:* ${wouldUseMap[wouldUse] || wouldUse}\n`;
        msg += `━━━━━━━━━━━━━━━━━━━━\n`;
        msg += `🕐 ${new Date().toLocaleString('ar-SD', { timeZone: 'Africa/Khartoum' })}`;

        const botToken = '8668997345:AAEy03EG8dregnd6xRy_3nvy3H0cGUyqVQE';
        const chatId = '6872053034';

        await fetch(`https://api.telegram.org/bot${botToken}/sendMessage`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ chat_id: chatId, text: msg, parse_mode: 'Markdown' }),
        });

        res.json({ success: true });
    } catch (err) {
        console.error('Landing feedback error:', err.message);
        res.status(500).json({ error: 'فشل إرسال الملاحظات' });
    }
});

// Health check
app.get('/api/health', (req, res) => {
    res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Socket.io connection handling
io.on('connection', (socket) => {
    console.log(`🔌 Socket connected: ${socket.id}`);

    // Join user room (for real-time notifications)
    socket.on('joinUser', (userId) => {
        socket.join(`user_${userId}`);
        console.log(`🔔 Socket ${socket.id} joined user_${userId}`);
    });

    // Join chat room
    socket.on('joinChat', (chatId) => {
        socket.join(`chat_${chatId}`);
        console.log(`💬 Socket ${socket.id} joined chat_${chatId}`);
    });

    // Join order room (for real-time order updates)
    socket.on('joinOrder', (orderId) => {
        socket.join(`order_${orderId}`);
    });

    // Leave rooms
    socket.on('leaveChat', (chatId) => {
        socket.leave(`chat_${chatId}`);
    });

    socket.on('disconnect', () => {
        console.log(`🔌 Socket disconnected: ${socket.id}`);
    });
});

// Error handling
app.use((err, req, res, next) => {
    console.error('Server error:', err.message, err.stack);
    if (err.name === 'MulterError') {
        return res.status(400).json({ error: 'خطأ في رفع الملف: ' + err.message });
    }
    res.status(500).json({ error: 'خطأ في السيرفر: ' + err.message });
});

// Start server
const start = async () => {
    await connectDB();

    // Initialize notification service
    try {
        const notificationService = require('./services/notificationService');
        notificationService.init(io);

        // Process scheduled broadcast notifications every minute
        setInterval(async () => {
            try {
                await notificationService.processScheduledNotifications();
            } catch (e) {
                console.log('⚠️ Scheduled notification check failed:', e.message);
            }
        }, 60 * 1000); // every 60 seconds
        console.log('⏰ Scheduled notification processor started');
    } catch (e) {
        console.log('⚠️ Notification service not available:', e.message);
    }

    // Initialize bots
    try {
        const telegramBot = require('./services/telegramBot');
        await telegramBot.init();
    } catch (e) {
        console.log('⚠️ Telegram Bot not available:', e.message);
    }

    try {
        const emailService = require('./services/emailService');
        emailService.init();
    } catch (e) {
        console.log('⚠️ Email service not available:', e.message);
    }

    server.listen(config.port, () => {
        console.log(`\n🚀 Zoul Market Server running on port ${config.port}`);
        console.log(`📡 API: http://localhost:${config.port}/api`);
        console.log(`🖥️  Admin: http://localhost:${config.port}/admin`);
        console.log(`🌐 Landing: http://localhost:${config.port}/landing`);
        console.log(`📁 Uploads: http://localhost:${config.port}/uploads\n`);
    });
};

start();
