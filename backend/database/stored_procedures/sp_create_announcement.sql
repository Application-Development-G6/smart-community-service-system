USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_create_announcement;

DELIMITER $$

CREATE PROCEDURE sp_create_announcement(
    IN p_title VARCHAR(150),
    IN p_content TEXT,
    IN p_is_emergency BOOLEAN,
    IN p_created_by INT
)
BEGIN
    INSERT INTO announcements (
        title,
        content,
        is_emergency,
        created_by
    )
    VALUES (
        p_title,
        p_content,
        p_is_emergency,
        p_created_by
    );

    SELECT LAST_INSERT_ID() AS id;
END$$

DELIMITER ;
