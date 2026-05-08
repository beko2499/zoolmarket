const Chat = require('../models/Chat');
const notificationService = require('../services/notificationService');

exports.getChats = async (req, res) => {
    try {
        const chats = await Chat.find({ participants: req.userId })
            .sort({ lastMessageTime: -1 });

        // جلب بيانات المشاركين (الاسم، الصورة) + عدد الرسائل غير المقروءة
        const User = require('../models/User');
        const chatsWithInfo = await Promise.all(chats.map(async (chat) => {
            const chatObj = chat.toObject();
            const participantsInfo = await Promise.all(
                (chatObj.participants || []).map(async (pid) => {
                    const u = await User.findById(pid).select('name profileImage role').lean();
                    return u ? { _id: pid, name: u.name, profileImage: u.profileImage || '', role: u.role || '' } : { _id: pid, name: '', profileImage: '', role: '' };
                })
            );
            // حساب الرسائل غير المقروءة
            const unreadCount = (chatObj.messages || []).filter(
                m => m.senderId !== req.userId && !m.isRead
            ).length;
            return { ...chatObj, participantsInfo, unreadCount };
        }));

        // إزالة الرسائل من النتيجة لتقليل حجم البيانات
        const result = chatsWithInfo.map(c => {
            const { messages, ...rest } = c;
            return rest;
        });

        res.json({ success: true, chats: result });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب المحادثات' });
    }
};

exports.getChat = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) {
            return res.status(404).json({ error: 'المحادثة غير موجودة' });
        }
        res.json({ success: true, chat });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب المحادثة' });
    }
};

exports.getChatByOrder = async (req, res) => {
    try {
        const { orderId } = req.params;
        const chats = await Chat.find({ orderId }).select('-messages').sort({ lastMessageTime: -1 });
        res.json({ success: true, chats });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب المحادثة' });
    }
};

exports.createChat = async (req, res) => {
    try {
        // التحقق من وجود محادثة مسبقة بنفس orderId والنوع
        if (req.body.orderId && req.body.type) {
            const existing = await Chat.findOne({
                orderId: req.body.orderId,
                type: req.body.type,
            });
            if (existing) {
                return res.json({ success: true, chat: existing });
            }
        }

        const chat = await Chat.create({
            orderId: req.body.orderId,
            participants: req.body.participants || [],
            type: req.body.type || 'negotiation',
        });
        res.status(201).json({ success: true, chat });
    } catch (error) {
        console.error('Create chat error:', error);
        res.status(500).json({ error: 'فشل إنشاء المحادثة' });
    }
};

exports.sendMessage = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) {
            return res.status(404).json({ error: 'المحادثة غير موجودة' });
        }

        const message = {
            senderId: req.userId,
            senderName: req.body.senderName || req.user.name,
            text: req.body.text || '',
            type: req.body.type || 'text',
            imageUrl: req.body.imageUrl || '',
            priceProposal: req.body.priceProposal || null,
        };

        chat.messages.push(message);
        chat.lastMessage = message.type === 'image'
            ? '📷 صورة'
            : (message.text || (message.type === 'priceProposal' ? 'عرض سعر' : ''));
        chat.lastMessageTime = new Date();
        await chat.save();

        const savedMessage = chat.messages[chat.messages.length - 1];

        // Emit real-time message via Socket.io
        const io = req.app.get('io');
        if (io) {
            io.to(`chat_${chat._id}`).emit('newMessage', {
                chatId: chat._id,
                message: savedMessage,
            });
        }

        // إشعار المشاركين (عدا المرسل)
        try {
            const otherParticipants = chat.participants.filter(p => p !== req.userId);
            for (const participantId of otherParticipants) {
                if (message.type === 'priceProposal' && message.priceProposal) {
                    await notificationService.createNotification(
                        participantId,
                        'price_proposal',
                        'عرض سعر جديد 💰',
                        `عرض سعر جديد من ${message.senderName || 'مستخدم'}: ${message.priceProposal.amount} ج.س`,
                        { chatId: chat._id.toString(), orderId: (chat.orderId || '').toString() },
                    );
                } else {
                    const bodyText = message.type === 'image'
                        ? `📷 صورة من ${message.senderName || 'مستخدم'}`
                        : `${message.senderName || 'مستخدم'}: ${(message.text || '').substring(0, 100)}`;
                    await notificationService.createNotification(
                        participantId,
                        'chat_message',
                        'رسالة جديدة 💬',
                        bodyText,
                        { chatId: chat._id.toString(), orderId: (chat.orderId || '').toString() },
                    );
                }
            }
        } catch (e) {
            console.log('Chat notification failed:', e.message);
        }

        res.status(201).json({ success: true, message: savedMessage });
    } catch (error) {
        console.error('Send message error:', error);
        res.status(500).json({ error: 'فشل إرسال الرسالة' });
    }
};

exports.getMessages = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) {
            return res.status(404).json({ error: 'المحادثة غير موجودة' });
        }
        res.json({ success: true, messages: chat.messages });
    } catch (error) {
        res.status(500).json({ error: 'فشل جلب الرسائل' });
    }
};

exports.updateMessage = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) {
            return res.status(404).json({ error: 'المحادثة غير موجودة' });
        }

        const message = chat.messages.id(req.params.messageId);
        if (!message) {
            return res.status(404).json({ error: 'الرسالة غير موجودة' });
        }

        // Update message fields
        const updates = req.body;
        if (updates['priceProposal.status'] && message.priceProposal) {
            message.priceProposal.status = updates['priceProposal.status'];
        }

        await chat.save();

        // إشعار الطرف الآخر عند قبول أو رفض عرض السعر
        if (updates['priceProposal.status'] && message.priceProposal) {
            try {
                const newStatus = updates['priceProposal.status'];
                // إشعار صاحب العرض (المرسل الأصلي)
                const recipientId = message.senderId;
                const amount = message.priceProposal.amount;

                if (newStatus === 'accepted') {
                    await notificationService.createNotification(
                        recipientId,
                        'price_proposal',
                        'تم قبول عرض السعر! ✅',
                        `تم قبول عرض السعر الخاص بك (${amount} ج.س)`,
                        { chatId: chat._id.toString(), orderId: chat.orderId?.toString() },
                    );

                    // Emit via Socket.io
                    const io = req.app.get('io');
                    if (io) {
                        io.to(`chat_${chat._id}`).emit('proposalUpdated', {
                            chatId: chat._id,
                            messageId: message._id,
                            status: newStatus,
                        });
                    }
                } else if (newStatus === 'rejected') {
                    await notificationService.createNotification(
                        recipientId,
                        'price_proposal',
                        'تم رفض عرض السعر ❌',
                        `تم رفض عرض السعر الخاص بك (${amount} ج.س)`,
                        { chatId: chat._id.toString(), orderId: chat.orderId?.toString() },
                    );
                }
            } catch (e) {
                console.log('Proposal status notification failed:', e.message);
            }
        }

        res.json({ success: true, message });
    } catch (error) {
        console.error('Update message error:', error);
        res.status(500).json({ error: 'فشل تحديث الرسالة' });
    }
};

// إنشاء أو جلب محادثة عادية بين مستخدم وتاجر
exports.getOrCreateGeneralChat = async (req, res) => {
    try {
        const { merchantId } = req.body;
        const userId = req.userId;

        if (!merchantId || !userId) {
            return res.status(400).json({ error: 'معرف التاجر والمستخدم مطلوبان' });
        }

        // البحث عن محادثة عادية موجودة بين الطرفين
        let chat = await Chat.findOne({
            type: 'general',
            participants: { $all: [userId, merchantId] },
        }).select('-messages');

        if (chat) {
            return res.json({ success: true, chat, isNew: false });
        }

        // إنشاء محادثة جديدة
        chat = await Chat.create({
            merchantId: merchantId,
            participants: [userId, merchantId],
            type: 'general',
        });

        res.status(201).json({ success: true, chat, isNew: true });
    } catch (error) {
        console.error('getOrCreateGeneralChat error:', error);
        res.status(500).json({ error: 'فشل إنشاء/جلب المحادثة' });
    }
};

// تعليم الرسائل كمقروءة
exports.markAsRead = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) return res.status(404).json({ error: 'المحادثة غير موجودة' });

        let updated = false;
        chat.messages.forEach(msg => {
            if (msg.senderId !== req.userId && !msg.isRead) {
                msg.isRead = true;
                msg.isDelivered = true;
                updated = true;
            }
        });

        if (updated) await chat.save();
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: 'فشل تحديث حالة القراءة' });
    }
};

// تعليم الرسائل كمُوصَلة
exports.markAsDelivered = async (req, res) => {
    try {
        const chat = await Chat.findById(req.params.id);
        if (!chat) return res.status(404).json({ error: 'المحادثة غير موجودة' });

        let updated = false;
        chat.messages.forEach(msg => {
            if (msg.senderId !== req.userId && !msg.isDelivered) {
                msg.isDelivered = true;
                updated = true;
            }
        });

        if (updated) await chat.save();
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: 'فشل تحديث حالة التوصيل' });
    }
};
