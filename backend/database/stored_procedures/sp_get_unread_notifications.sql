USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_get_unread_notifications;

DELIMITER $$

CREATE PROCEDURE sp_get_unread_notifications(
    IN p_user_id INT
)
BEGIN
    SELECT
        id,
        complaint_id,
        message,
        is_read,
        created_at
    FROM notifications
    WHERE user_id = p_user_id
      AND is_read = FALSE
    ORDER BY created_at DESC, id DESC;
END$$

DELIMITER ;
