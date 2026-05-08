const Rating = require('../models/Rating');
const User = require('../models/User');

exports.getRating = async (req, res) => {
    try {
        const { merchantId, userId } = req.params;
        const rating = await Rating.findOne({ merchantId, userId });

        if (!rating) {
            return res.json({ success: true, rating: null });
        }

        res.json({ success: true, rating });
    } catch (error) {
        console.error('Get rating error:', error);
        res.status(500).json({ error: 'فشل جلب التقييم' });
    }
};

exports.submitRating = async (req, res) => {
    try {
        const { merchantId, userId, rating } = req.body;

        if (!merchantId || !userId || !rating) {
            return res.status(400).json({ error: 'جميع الحقول مطلوبة' });
        }

        // Upsert the rating
        await Rating.findOneAndUpdate(
            { merchantId, userId },
            { merchantId, userId, rating, createdAt: new Date() },
            { upsert: true, new: true }
        );

        // Calculate new average
        const allRatings = await Rating.find({ merchantId });
        const totalRating = allRatings.reduce((sum, r) => sum + r.rating, 0);
        const averageRating = totalRating / allRatings.length;
        const ratingCount = allRatings.length;

        // Update merchant's rating in their profile
        try {
            await User.findByIdAndUpdate(merchantId, {
                'merchantInfo.rating': averageRating,
                'merchantInfo.ratingCount': ratingCount,
            });
        } catch (e) {
            console.log('Could not update merchant rating:', e.message);
        }

        res.json({
            success: true,
            averageRating,
            ratingCount,
        });
    } catch (error) {
        console.error('Submit rating error:', error);
        res.status(500).json({ error: 'فشل إرسال التقييم' });
    }
};
