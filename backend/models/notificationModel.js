const db = require('../db');
const { findProcedureRow, findProcedureRows } = require('./procedureResults');

function getUnreadNotifications(userId) {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_get_unread_notifications(?)',
            [userId],
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const notifications = findProcedureRows(results, 'id');
                if (!notifications) {
                    return reject(
                        new Error('The unread notifications procedure returned no result set.')
                    );
                }

                resolve(notifications);
            }
        );
    });
}

function markNotificationRead(id, userId) {
    return new Promise((resolve, reject) => {
        db.query(
            'CALL sp_mark_notification_read(?, ?)',
            [id, userId],
            (err, results) => {
                if (err) {
                    return reject(err);
                }

                const result = findProcedureRow(results, 'found');
                const found = result ? Number(result.found) : NaN;
                if (found !== 0 && found !== 1) {
                    return reject(
                        new Error('Could not read the notification update result.')
                    );
                }

                resolve(found);
            }
        );
    });
}

module.exports = { getUnreadNotifications, markNotificationRead };
