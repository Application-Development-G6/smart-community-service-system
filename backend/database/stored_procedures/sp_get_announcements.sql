USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_get_announcements;

DELIMITER $$

CREATE PROCEDURE sp_get_announcements()
BEGIN
    SELECT
        id,
        title,
        content,
        is_emergency,
        created_by,
        created_at,
        updated_at
    FROM announcements
    ORDER BY is_emergency DESC, created_at DESC, id DESC;
END$$

DELIMITER ;
