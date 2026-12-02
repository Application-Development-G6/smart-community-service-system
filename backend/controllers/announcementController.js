const announcementModel = require('../models/announcementModel');

function validateAnnouncement(body) {
    const title = body && typeof body.title === 'string'
        ? body.title.trim()
        : '';
    const content = body && typeof body.content === 'string'
        ? body.content.trim()
        : '';
    const isEmergency = body && (body.is_emergency === true ||
        body.is_emergency === 1 ||
        body.is_emergency === 'true');

    if (!title || title.length > 150) {
        return {
            error: 'Title is required and must be 150 characters or fewer.'
        };
    }
    if (!content) {
        return { error: 'Announcement content is required.' };
    }
    if (content.length > 5000) {
        return { error: 'Announcement content must be 5000 characters or fewer.' };
    }
    return { title, content, isEmergency: isEmergency ? 1 : 0 };
}

async function getAnnouncements(req, res) {
    try {
        const announcements = await announcementModel.getAnnouncements();
        return res.json(announcements);
    } catch (err) {
        console.error('Get announcements error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to retrieve announcements.'
        });
    }
}

async function createAnnouncement(req, res) {
    const validation = validateAnnouncement(req.body);
    if (validation.error) {
        return res.status(400).json({ success: false, message: validation.error });
    }

    try {
        const createdBy = Number(req.user && req.user.id);
        const id = await announcementModel.createAnnouncement(
            validation.title,
            validation.content,
            validation.isEmergency,
            Number.isSafeInteger(createdBy) ? createdBy : null
        );
        return res.status(201).json({
            success: true,
            message: 'Announcement published successfully.',
            id
        });
    } catch (err) {
        console.error('Create announcement error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to publish announcement.'
        });
    }
}

async function updateAnnouncement(req, res) {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) {
        return res.status(400).json({ success: false, message: 'Invalid announcement ID.' });
    }

    const validation = validateAnnouncement(req.body);
    if (validation.error) {
        return res.status(400).json({ success: false, message: validation.error });
    }

    try {
        const affectedRows = await announcementModel.updateAnnouncement(
            id,
            validation.title,
            validation.content,
            validation.isEmergency
        );
        if (affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: 'Announcement not found.'
            });
        }
        return res.json({
            success: true,
            message: 'Announcement updated successfully.'
        });
    } catch (err) {
        console.error('Update announcement error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to update announcement.'
        });
    }
}

async function deleteAnnouncement(req, res) {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) {
        return res.status(400).json({ success: false, message: 'Invalid announcement ID.' });
    }

    try {
        const affectedRows = await announcementModel.deleteAnnouncement(id);
        if (affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: 'Announcement not found.'
            });
        }
        return res.json({
            success: true,
            message: 'Announcement deleted successfully.'
        });
    } catch (err) {
        console.error('Delete announcement error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to delete announcement.'
        });
    }
}

module.exports = {
    getAnnouncements,
    createAnnouncement,
    updateAnnouncement,
    deleteAnnouncement
};
