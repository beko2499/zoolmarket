const Category = require('../models/Category');

exports.getCategories = async (req, res) => {
    try {
        const categories = await Category.find().sort({ name: 1 });
        res.json({ success: true, categories });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب التصنيفات' });
    }
};

exports.createCategory = async (req, res) => {
    try {
        const category = await Category.create(req.body);
        res.status(201).json({ success: true, category });
    } catch (error) {
        res.status(500).json({ error: 'فشل إنشاء التصنيف' });
    }
};

exports.updateCategory = async (req, res) => {
    try {
        const category = await Category.findByIdAndUpdate(req.params.id, req.body, { new: true });
        if (!category) return res.status(404).json({ error: 'التصنيف غير موجود' });
        res.json({ success: true, category });
    } catch (error) {
        res.status(500).json({ error: 'فشل تحديث التصنيف' });
    }
};

exports.deleteCategory = async (req, res) => {
    try {
        await Category.findByIdAndDelete(req.params.id);
        res.json({ success: true, message: 'تم حذف التصنيف' });
    } catch (error) {
        res.status(500).json({ error: 'فشل حذف التصنيف' });
    }
};
