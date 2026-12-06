USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_delete_announcement;

DELIMITER $$

CREATE PROCEDURE sp_delete_announcement(
    IN p_id INT
)
BEGIN
    DECLARE v_affected_rows INT DEFAULT 0;

    DELETE FROM announcements
    WHERE id = p_id;

    SET v_affected_rows = ROW_COUNT();

    SELECT v_affected_rows AS affectedRows;
END$$

DELIMITER ;
