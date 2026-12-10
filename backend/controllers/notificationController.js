const notificationModel = require('../models/notificationModel');

async function getUnreadNotifications(req, res) {
    const userId = Number(req.user && req.user.id);
    if (!Number.isSafeInteger(userId) || userId <= 0) {
        return res.status(401).json({
            success: false,
            message: 'Authenticated user information is missing.'
        });
    }

    try {
        const notifications = await notificationModel.getUnreadNotifications(userId);
        return res.json(notifications);
    } catch (err) {
        console.error('Get unread notifications error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to retrieve notifications.'
        });
    }
}

async function markNotificationRead(req, res) {
    const id = Number(req.params.id);
    const userId = Number(req.user && req.user.id);
    if (!Number.isSafeInteger(userId) || userId <= 0) {
        return res.status(401).json({
            success: false,
            message: 'Authenticated user information is missing.'
        });
    }
    if (!Number.isSafeInteger(id) || id <= 0) {
        return res.status(400).json({
            success: false,
            message: 'Invalid notification ID.'
        });
    }

    try {
        const found = await notificationModel.markNotificationRead(id, userId);
        if (found === 0) {
            return res.status(404).json({
                success: false,
                message: 'Notification not found.'
            });
        }

        return res.json({
            success: true,
            message: 'Notification marked as read.'
        });
    } catch (err) {
        console.error('Mark notification read error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to update notification.'
        });
    }
}

module.exports = { getUnreadNotifications, markNotificationRead };
