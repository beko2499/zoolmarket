const mongoose = require('mongoose');
const Order = require('./models/Order');
const User = require('./models/User');

// Simulate what getAvailableDeliveryOrders does
mongoose.connect('mongodb://127.0.0.1:27017/zoul_market').then(async () => {
    const filter = {
        status: 'paid',
        courierId: null,
        'deliveryInfo.isPublished': true,
    };

    const orders = await Order.find(filter).sort({ createdAt: -1 }).lean();
    console.log('Found', orders.length, 'delivery orders');

    for (const order of orders) {
        // Enrich (same logic as getAvailableDeliveryOrders)
        if ((!order.merchantName || !order.merchantAddress) && order.merchantId) {
            try {
                const merchant = await User.findById(order.merchantId);
                if (merchant) {
                    order.merchantName = order.merchantName || merchant.merchantInfo?.storeName || merchant.name || '';
                    order.merchantPhone = order.merchantPhone || merchant.phone || '';
                    order.merchantAddress = order.merchantAddress || merchant.merchantInfo?.storeAddress || merchant.city || '';
                    console.log('ENRICHED merchantName:', order.merchantName);
                    console.log('ENRICHED merchantPhone:', order.merchantPhone);
                    console.log('ENRICHED merchantAddress:', order.merchantAddress);
                } else {
                    console.log('Merchant NOT FOUND for id:', order.merchantId);
                }
            } catch (e) {
                console.log('Enrich error:', e.message);
            }
        }

        console.log('Order:', order.orderId, '| merchantName:', order.merchantName || 'EMPTY');
    }

    // Also check all couriers
    const couriers = await User.find({ role: 'courier' }).lean();
    console.log('\n=== COURIERS ===');
    for (const c of couriers) {
        console.log('Name:', c.name, '| city:', c.city, '| workCity:', c.courierInfo?.workCity, '| status:', c.accountStatus);
    }

    process.exit();
});
