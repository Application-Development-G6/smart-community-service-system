const db = require('../db');
const { findProcedureRow, findProcedureRows } = require('./procedureResults');

function getAnnouncements() {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_get_announcements()',
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const announcements = findProcedureRows(results, 'id');
                if (!announcements) {
                    return reject(
                        new Error('The get announcements procedure returned no result set.')
                    );
                }

                resolve(announcements);
            }
        );
    });
}

function createAnnouncement(title, content, isEmergency, createdBy) {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_create_announcement(?, ?, ?, ?)',
            [title, content, isEmergency, createdBy],
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const announcement = findProcedureRow(results, 'id');
                if (!announcement) {
                    return reject(
                        new Error('The create announcement procedure returned no ID.')
                    );
                }

                resolve(announcement.id);
            }
        );
    });
}

function updateAnnouncement(id, title, content, isEmergency) {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_update_announcement(?, ?, ?, ?)',
            [id, title, content, isEmergency],
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const result = findProcedureRow(results, 'affectedRows');
                const affectedRows = result ? Number(result.affectedRows) : NaN;
                if (!Number.isSafeInteger(affectedRows) || affectedRows < 0) {
                    return reject(
                        new Error('Could not read the announcement update result.')
                    );
                }

                resolve(affectedRows);
            }
        );
    });
}

function deleteAnnouncement(id) {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_delete_announcement(?)',
            [id],
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const result = findProcedureRow(results, 'affectedRows');
                const affectedRows = result ? Number(result.affectedRows) : NaN;
                if (!Number.isSafeInteger(affectedRows) || affectedRows < 0) {
                    return reject(
                        new Error('Could not read the announcement deletion result.')
                    );
                }

                resolve(affectedRows);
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
