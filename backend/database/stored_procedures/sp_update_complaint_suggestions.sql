USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_update_complaint_suggestions;

DELIMITER $$

CREATE PROCEDURE sp_update_complaint_suggestions(
    IN p_id INT,
    IN p_suggested_category VARCHAR(50),
    IN p_suggested_priority VARCHAR(20)
)
BEGIN
    DECLARE v_affected_rows INT DEFAULT 0;

    UPDATE complaints
    SET
        suggested_category = p_suggested_category,
        suggested_priority = p_suggested_priority
    WHERE id = p_id;

    SET v_affected_rows = ROW_COUNT();

    SELECT IF(
        v_affected_rows > 0 OR EXISTS (
            SELECT 1
            FROM complaints
            WHERE id = p_id
        ),
        1,
        0
    ) AS found;
END$$

DELIMITER ;
