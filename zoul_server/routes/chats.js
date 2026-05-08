const router = require('express').Router();
const chatController = require('../controllers/chatController');
const { auth } = require('../middleware/auth');

router.use(auth);

router.get('/', chatController.getChats);
router.post('/general', chatController.getOrCreateGeneralChat);
router.post('/', chatController.createChat);
router.get('/order/:orderId/:type?', chatController.getChatByOrder);
router.get('/:id/messages', chatController.getMessages);
router.post('/:id/messages', chatController.sendMessage);
router.put('/:id/messages/:messageId', chatController.updateMessage);
router.put('/:id/read', chatController.markAsRead);
router.put('/:id/delivered', chatController.markAsDelivered);
router.get('/:id', chatController.getChat);

module.exports = router;
