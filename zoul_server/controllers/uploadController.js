const Image = require('../models/Image');
const config = require('../config/config');

// Upload single image via Base64
exports.uploadSingle = async (req, res) => {
    try {
        const { image, contentType } = req.body;

        if (!image) {
            return res.status(400).json({ error: 'لم يتم رفع أي صورة' });
        }

        // Save to MongoDB
        const img = await Image.create({
            data: image, // Base64 string
            contentType: contentType || 'image/jpeg',
            filename: `img_${Date.now()}`,
            uploadedBy: req.user?.id,
        });

        const url = `${config.serverUrl}/api/images/${img._id}`;
        res.json({ success: true, url });
    } catch (error) {
        console.error('Upload error:', error);
        res.status(500).json({ error: 'فشل رفع الصورة: ' + error.message });
    }
};

// Upload multiple images via Base64
exports.uploadMultiple = async (req, res) => {
    try {
        const { images } = req.body;

        if (!images || !Array.isArray(images) || images.length === 0) {
            return res.status(400).json({ error: 'لم يتم رفع أي صور' });
        }

        const urls = [];
        for (const imgData of images) {
            const img = await Image.create({
                data: imgData.data || imgData,
                contentType: imgData.contentType || 'image/jpeg',
                filename: `img_${Date.now()}_${Math.random().toString(36).slice(2)}`,
                uploadedBy: req.user?.id,
            });
            urls.push(`${config.serverUrl}/api/images/${img._id}`);
        }

        res.json({ success: true, urls });
    } catch (error) {
        console.error('Upload error:', error);
        res.status(500).json({ error: 'فشل رفع الصور: ' + error.message });
    }
};

// Serve image from MongoDB
exports.serveImage = async (req, res) => {
    try {
        const img = await Image.findById(req.params.id);
        if (!img) {
            return res.status(404).json({ error: 'الصورة غير موجودة' });
        }

        const buffer = Buffer.from(img.data, 'base64');
        res.set('Content-Type', img.contentType);
        res.set('Cache-Control', 'public, max-age=31536000'); // Cache 1 year
        res.send(buffer);
    } catch (error) {
        console.error('Serve image error:', error);
        res.status(500).json({ error: 'فشل تحميل الصورة' });
    }
};
