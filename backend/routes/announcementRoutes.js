const express = require('express');
const router = express.Router();

const announcementController = require('../controllers/announcementController');
const verifyToken = require('../middleware/authMiddleware');
const verifyAdmin = require('../middleware/adminMiddleware');

router.get('/', verifyToken, announcementController.getAnnouncements);
router.post('/', verifyToken, verifyAdmin, announcementController.createAnnouncement);
router.put('/:id', verifyToken, verifyAdmin, announcementController.updateAnnouncement);
router.patch('/:id', verifyToken, verifyAdmin, announcementController.updateAnnouncement);
router.delete('/:id', verifyToken, verifyAdmin, announcementController.deleteAnnouncement);

module.exports = router;
