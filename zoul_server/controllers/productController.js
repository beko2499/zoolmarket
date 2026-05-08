const Product = require('../models/Product');
const User = require('../models/User');

exports.getProducts = async (req, res) => {
    try {
        const { city, category, merchant, search, limit = 100 } = req.query;
        const filter = { isActive: true };

        if (city) {
            filter.city = { $regex: city, $options: 'i' };
        }
        if (category) {
            filter.categoryId = category;
        }
        if (merchant) {
            filter.merchantId = merchant;
        } else {
            // Only show products from verified merchants (for user-facing queries)
            const verifiedMerchants = await User.find(
                { role: 'merchant', accountStatus: 'approved' },
                { _id: 1 }
            ).lean();
            const verifiedIds = verifiedMerchants.map(m => m._id);
            filter.merchantId = { $in: verifiedIds };
        }

        let query;
        if (search) {
            filter.$text = { $search: search };
            query = Product.find(filter).limit(parseInt(limit));
        } else {
            query = Product.find(filter).sort({ createdAt: -1 }).limit(parseInt(limit));
        }

        const products = await query;
        res.json({ success: true, products });
    } catch (error) {
        console.error('Get products error:', error);
        res.status(500).json({ error: 'فشل جلب المنتجات' });
    }
};

exports.getProduct = async (req, res) => {
    try {
        const product = await Product.findById(req.params.id);
        if (!product) {
            return res.status(404).json({ error: 'المنتج غير موجود' });
        }
        res.json({ success: true, product });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب المنتج' });
    }
};

exports.getMerchantProducts = async (req, res) => {
    try {
        const products = await Product.find({ merchantId: req.params.merchantId })
            .sort({ createdAt: -1 });
        res.json({ success: true, products });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب منتجات التاجر' });
    }
};

exports.createProduct = async (req, res) => {
    try {
        const productData = {
            ...req.body,
            merchantId: req.userId,
        };
        const product = await Product.create(productData);
        res.status(201).json({ success: true, product });
    } catch (error) {
        console.error('Create product error:', error);
        res.status(500).json({ error: 'فشل إضافة المنتج' });
    }
};

exports.updateProduct = async (req, res) => {
    try {
        const product = await Product.findOneAndUpdate(
            { _id: req.params.id, merchantId: req.userId },
            req.body,
            { new: true }
        );
        if (!product) {
            return res.status(404).json({ error: 'المنتج غير موجود' });
        }
        res.json({ success: true, product });
    } catch (error) {
        res.status(500).json({ error: 'فشل تحديث المنتج' });
    }
};

exports.deleteProduct = async (req, res) => {
    try {
        const product = await Product.findOneAndDelete({
            _id: req.params.id,
            merchantId: req.userId,
        });
        if (!product) {
            return res.status(404).json({ error: 'المنتج غير موجود' });
        }
        res.json({ success: true, message: 'تم حذف المنتج' });
    } catch (error) {
        res.status(500).json({ error: 'فشل حذف المنتج' });
    }
};
