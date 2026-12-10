USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_update_announcement;

DELIMITER $$

CREATE PROCEDURE sp_update_announcement(
    IN p_id INT,
    IN p_title VARCHAR(150),
    IN p_content TEXT,
    IN p_is_emergency BOOLEAN
)
BEGIN
    DECLARE v_affected_rows INT DEFAULT 0;

    UPDATE announcements
    SET
        title = p_title,
        content = p_content,
        is_emergency = p_is_emergency
    WHERE id = p_id;

    SET v_affected_rows = ROW_COUNT();

    SELECT v_affected_rows AS affectedRows;
END$$

DELIMITER ;
