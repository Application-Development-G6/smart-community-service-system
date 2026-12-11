USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_mark_notification_read;

DELIMITER $$

CREATE PROCEDURE sp_mark_notification_read(
    IN p_id INT,
    IN p_user_id INT
)
BEGIN
    DECLARE v_affected_rows INT DEFAULT 0;

    UPDATE notifications
    SET is_read = TRUE
    WHERE id = p_id
      AND user_id = p_user_id;

    SET v_affected_rows = ROW_COUNT();

    SELECT IF(
        v_affected_rows > 0 OR EXISTS (
            SELECT 1
            FROM notifications
            WHERE id = p_id
              AND user_id = p_user_id
        ),
        1,
        0
    ) AS found;
END$$

DELIMITER ;
