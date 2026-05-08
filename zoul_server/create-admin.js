const connectDB = require('./config/db');
const User = require('./models/User');

async function main() {
    await connectDB();
    console.log('Connected to DB');

    try {
        await User.create({
            name: 'beko',
            email: 'admin@zoul.com',
            password: '249123',
            phone: '+249116134260',
            role: 'admin',
            accountStatus: 'approved',
            walletBalance: 0,
            lockedAmount: 0,
            walletId: 'ZM000000'
        });
        console.log('Admin created! Email: admin@zoul.com / Pass: 249123');
    } catch (err) {
        console.error('Error:', err.message);
    }
    process.exit(0);
}

main();
