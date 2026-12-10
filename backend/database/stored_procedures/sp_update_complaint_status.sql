USE smart_community_db;

DROP PROCEDURE IF EXISTS sp_update_complaint_status;

DELIMITER $$

CREATE PROCEDURE sp_update_complaint_status(
    IN p_id INT,
    IN p_status VARCHAR(20),
    IN p_admin_remark VARCHAR(500)
)
BEGIN
    DECLARE v_user_id INT DEFAULT NULL;
    DECLARE v_current_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_complaint_exists BOOLEAN DEFAULT TRUE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_complaint_exists = FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT user_id, status
    INTO v_user_id, v_current_status
    FROM complaints
    WHERE id = p_id
    FOR UPDATE;

    IF v_complaint_exists = FALSE THEN
        ROLLBACK;
        SELECT 0 AS found;
    ELSE
        UPDATE complaints
        SET
            status = p_status,
            admin_remark = COALESCE(p_admin_remark, admin_remark)
        WHERE id = p_id;

        IF v_current_status <> p_status THEN
            INSERT INTO notifications (user_id, complaint_id, message)
            VALUES (
                v_user_id,
                p_id,
                CONCAT('Your complaint #', p_id, ' status changed to ', p_status, '.')
            );
        END IF;

        COMMIT;
        SELECT 1 AS found;
    END IF;
END$$

DELIMITER ;