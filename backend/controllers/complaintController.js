
const complaintModel = require('../models/complaintModel');
const fs = require('fs');
const { categorizeComplaint } = require('../services/aiCategorizationService');

function removeUploadedPhoto(file) {
    if (!file) {
        return;
    }

    fs.unlink(file.path, (err) => {
        if (err && err.code !== 'ENOENT') {
            console.error('Failed to remove uploaded complaint photo:', err.message);
        }
    });
}

// Handle complaint submission
async function createComplaint(req, res) {
    const { title, category, description, location } = req.body || {};
    const userId = Number(req.user && req.user.id);

    if (!Number.isSafeInteger(userId) || userId <= 0) {
        removeUploadedPhoto(req.file);
        return res.status(401).json({
            success: false,
            message: 'Authenticated user information is missing.'
        });
    }

    if (
        typeof title !== 'string' || !title.trim() ||
        typeof category !== 'string' || !category.trim() ||
        typeof description !== 'string' || !description.trim() ||
        typeof location !== 'string' || !location.trim()
    ) {
        removeUploadedPhoto(req.file);
        return res.status(400).json({
            success: false,
            message: 'Please provide all required complaint details.'
        });
    }

    try {
        const photoUrl = req.file
            ? `/uploads/${req.file.filename}`
            : null;
        const suggestions = await categorizeComplaint(title.trim(), description.trim());

        const result = await complaintModel.createComplaint(
            title.trim(),
            category.trim(),
            description.trim(),
            location.trim(),
            userId,
            photoUrl,
            suggestions.suggested_category,
            suggestions.suggested_priority
        );

        if (!result || result.complaintId == null) {
            throw new Error('The create complaint procedure returned no reference number.');
        }

        return res.status(201).json({
            success: true,
            message: 'Complaint submitted successfully!',
            complaintId: result.complaintId,
            referenceNumber: result.complaintId,
            photoUrl,
            ...suggestions
        });

    } catch (err) {
        removeUploadedPhoto(req.file);
        console.error('Create complaint error:', err.message);

        return res.status(500).json({
            success: false,
            message: 'Failed to save complaint.'
        });
    }
}

async function suggestComplaintCategories(req, res) {
    const { title = '', description } = req.body || {};
    if (
        typeof title !== 'string' ||
        title.length > 150 ||
        typeof description !== 'string' ||
        !description.trim()
    ) {
        return res.status(400).json({
            success: false,
            message: 'Provide a description and a title no longer than 150 characters.'
        });
    }

    try {
        const suggestions = await categorizeComplaint(title.trim(), description.trim());
        return res.json(suggestions);
    } catch (err) {
        console.error('Suggest complaint category error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to suggest complaint tags.'
        });
    }
}

async function updateComplaintSuggestions(req, res) {
    const id = Number(req.params.id);
    const { suggested_category: category, suggested_priority: priority } = req.body || {};
    const allowedCategories = [
        'General/Uncategorized',
        'Roads and sidewalks',
        'Waste management',
        'Water and drainage',
        'Street lighting',
        'Public safety',
        'Other'
    ];
    const allowedPriorities = ['Low', 'Medium', 'High', 'Critical'];

    if (!Number.isSafeInteger(id) || id <= 0) {
        return res.status(400).json({
            success: false,
            message: 'Invalid complaint ID.'
        });
    }

    if (!allowedCategories.includes(category) || !allowedPriorities.includes(priority)) {
        return res.status(400).json({
            success: false,
            message: 'Choose a supported suggested category and priority.'
        });
    }

    try {
        const found = await complaintModel.updateComplaintSuggestions(id, category, priority);
        if (found === 0) {
            return res.status(404).json({
                success: false,
                message: 'Complaint not found.'
            });
        }

        return res.status(200).json({
            success: true,
            message: 'Complaint suggestions updated successfully.'
        });
    } catch (err) {
        console.error('Update complaint suggestions error:', err.message);
        return res.status(500).json({
            success: false,
            message: 'Failed to update complaint suggestions.'
        });
    }
}

// Handle retrieving complaints
async function getComplaints(req, res) {
    try {
        const userId = Number(req.user && req.user.id);
        if (!Number.isSafeInteger(userId) || userId <= 0) {
            return res.status(401).json({
                success: false,
                message: 'Authenticated user information is missing.'
            });
        }

        const complaints = req.user.role === 'admin'
            ? await complaintModel.getComplaints()
            : await complaintModel.getUserComplaints(userId);

        return res.json(complaints);
    } catch (err) {
        console.error('Get complaints error:', err.message);

        return res.status(500).json({
            success: false,
            message: 'Failed to retrieve complaints.'
        });
    }
}

async function getAdminComplaints(req, res) {
    try {
        const complaints = await complaintModel.getComplaints();
        return res.json(complaints);
    } catch (err) {
        console.error('Get admin complaints error:', err.message);

        return res.status(500).json({
            success: false,
            message: 'Failed to retrieve complaints.'
        });
    }
}

// Handle updating complaint status
async function updateComplaintStatus(req, res) {
    const id = Number(req.params.id);
    const { status, remark } = req.body || {};

    const allowedStatuses = ['Pending', 'Ongoing', 'Resolved'];

    if (!Number.isInteger(id) || id <= 0) {
        return res.status(400).json({
            success: false,
            message: 'Invalid complaint ID.'
        });
    }

    if (
        typeof status !== 'string' ||
        !allowedStatuses.includes(status)
    ) {
        return res.status(400).json({
            success: false,
            message: 'Status must be Pending, Ongoing, or Resolved.'
        });
    }

    if (
        remark !== undefined &&
        remark !== null &&
        (typeof remark !== 'string' || remark.length > 500)
    ) {
        return res.status(400).json({
            success: false,
            message: 'The admin remark must be text no longer than 500 characters.'
        });
    }

    try {
        const affectedRows =
            await complaintModel.updateComplaintStatus(
                id,
                status,
                typeof remark === 'string' && remark.trim()
                    ? remark.trim()
                    : null
            );

        if (affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: 'Complaint not found.'
            });
        }

        return res.status(200).json({
            success: true,
            message: 'Complaint status updated successfully!'
        });
    } catch (err) {
        console.error('Update complaint status error:', err.message);

        return res.status(500).json({
            success: false,
            message: 'Failed to update complaint status.'
        });
    }
}

module.exports = {
    createComplaint,
    suggestComplaintCategories,
    getComplaints,
    getAdminComplaints,
    updateComplaintStatus,
    updateComplaintSuggestions
};
