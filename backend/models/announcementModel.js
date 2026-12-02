const db = require('../db');

function getAnnouncements() {
    return new Promise((resolve, reject) => {
        db.query(
            `SELECT id, title, content, is_emergency, created_by,
                    created_at, updated_at
             FROM announcements
             ORDER BY is_emergency DESC, created_at DESC, id DESC`,
            (err, rows) => {
                if (err) return reject(err);
                resolve(rows);
            }
        );
    });
}

function createAnnouncement(title, content, isEmergency, createdBy) {
    return new Promise((resolve, reject) => {
        db.query(
            `INSERT INTO announcements
             (title, content, is_emergency, created_by)
             VALUES (?, ?, ?, ?)`,
            [title, content, isEmergency, createdBy],
            (err, result) => {
                if (err) return reject(err);
                resolve(result.insertId);
            }
        );
    });
}

function updateAnnouncement(id, title, content, isEmergency) {
    return new Promise((resolve, reject) => {
        db.query(
            `UPDATE announcements
             SET title = ?, content = ?, is_emergency = ?
             WHERE id = ?`,
            [title, content, isEmergency, id],
            (err, result) => {
                if (err) return reject(err);
                resolve(result.affectedRows);
            }
        );
    });
}

function deleteAnnouncement(id) {
    return new Promise((resolve, reject) => {
        db.query(
            'DELETE FROM announcements WHERE id = ?',
            [id],
            (err, result) => {
                if (err) return reject(err);
                resolve(result.affectedRows);
            }
        );
    });
}

module.exports = {
    getAnnouncements,
    createAnnouncement,
    updateAnnouncement,
    deleteAnnouncement
};
