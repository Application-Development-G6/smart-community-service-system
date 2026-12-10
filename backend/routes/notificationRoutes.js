const express = require('express');
const router = express.Router();

const notificationController = require('../controllers/notificationController');
const verifyToken = require('../middleware/authMiddleware');

router.get('/', verifyToken, notificationController.getUnreadNotifications);
router.patch('/:id/read', verifyToken, notificationController.markNotificationRead);

module.exports = router;
