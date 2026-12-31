-- Views, stored procedures and RBAC
USE pl_dbms;

CREATE SQL SECURITY DEFINER VIEW v_active_sessions AS
    SELECT Session_id, License_plate, Space_ID, Entry_time
    FROM PARKING_SESSION WHERE Exit_time IS NULL;

CREATE SQL SECURITY DEFINER VIEW v_free_spaces AS
    SELECT Space_ID, Level, Space_type FROM PARKING_SPACE WHERE Status = 'Available';

-- a customer sees only rows of vehicles linked to their own login
CREATE SQL SECURITY DEFINER VIEW v_my_sessions AS
    SELECT s.Session_id, s.License_plate, s.Entry_time, s.Exit_time, s.Duration,
           p.Amount, p.Payment_method
    FROM PARKING_SESSION s
    JOIN CUSTOMER_VEHICLE cv ON cv.License_plate = s.License_plate
    LEFT JOIN PAYMENT p ON p.Session_id = s.Session_id
    WHERE cv.Db_user = SUBSTRING_INDEX(USER(), '@', 1);

DELIMITER $$

CREATE PROCEDURE sp_vehicle_entry(
    IN p_plate VARCHAR(15), IN p_type VARCHAR(20), IN p_color VARCHAR(20),
    IN p_space INT, IN p_camera INT)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    SET @audit_reason = NULL;
    START TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM ANPR_CAMERA WHERE Camera_ID = p_camera AND Gate_Type = 'Entry') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not an entry camera';
    END IF;
    -- row lock: two cars cannot take the same space at the same moment
    SELECT Status INTO v_status FROM PARKING_SPACE WHERE Space_ID = p_space FOR UPDATE;
    IF v_status IS NULL OR v_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Space is not available';
    END IF;
    INSERT INTO VEHICLE (License_plate, Vehicle_type, Color) VALUES (p_plate, p_type, p_color)
        ON DUPLICATE KEY UPDATE License_plate = License_plate;
    INSERT INTO PARKING_SESSION (License_plate, Space_ID, Entry_camera_id, Entry_time)
        VALUES (p_plate, p_space, p_camera, NOW());
    UPDATE PARKING_SPACE SET Status = 'Occupied' WHERE Space_ID = p_space;
    COMMIT;
END$$

-- the server calculates time and price (5.00 per hour); the guard cannot choose them
CREATE PROCEDURE sp_vehicle_exit(IN p_plate VARCHAR(15), IN p_camera INT, IN p_method VARCHAR(15))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_session INT;
    DECLARE v_space INT;
    DECLARE v_amount DECIMAL(8,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    SET @audit_reason = NULL;
    START TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM ANPR_CAMERA WHERE Camera_ID = p_camera AND Gate_Type = 'Exit') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not an exit camera';
    END IF;
    SELECT Session_id, Space_ID INTO v_session, v_space
        FROM PARKING_SESSION WHERE Open_plate = p_plate FOR UPDATE;
    IF v_session IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No open session for this plate';
    END IF;
    UPDATE PARKING_SESSION SET Exit_time = NOW(), Exit_camera_id = p_camera
        WHERE Session_id = v_session;
    SELECT ROUND(Duration * 5 / 60, 2) INTO v_amount
        FROM PARKING_SESSION WHERE Session_id = v_session;
    INSERT INTO PAYMENT (Session_id, Amount, Payment_time, Payment_method)
        VALUES (v_session, v_amount, NOW(), p_method);
    UPDATE PARKING_SPACE SET Status = 'Available' WHERE Space_ID = v_space;
    COMMIT;
    SELECT v_session AS Session_id, v_amount AS Amount;
END$$

-- manual fix for a wrong ANPR reading: a reason is mandatory and is audited
CREATE PROCEDURE sp_correct_plate(IN p_session INT, IN p_new_plate VARCHAR(15), IN p_reason VARCHAR(200))
SQL SECURITY DEFINER
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN SET @audit_reason = NULL; ROLLBACK; RESIGNAL; END;
    IF p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason)) < 5 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A reason is required';
    END IF;
    START TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM PARKING_SESSION WHERE Session_id = p_session) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Session not found';
    END IF;
    INSERT INTO VEHICLE (License_plate) VALUES (p_new_plate)
        ON DUPLICATE KEY UPDATE License_plate = License_plate;
    SET @audit_reason = p_reason;
    UPDATE PARKING_SESSION SET License_plate = p_new_plate WHERE Session_id = p_session;
    SET @audit_reason = NULL;
    COMMIT;
END$$

-- the manager is taken from the login, so nobody can sign a report as someone else
CREATE PROCEDURE sp_create_report(IN p_type VARCHAR(30))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_manager INT;
    SELECT Manager_id INTO v_manager FROM MANAGER
        WHERE Db_user = SUBSTRING_INDEX(USER(), '@', 1);
    IF v_manager IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Login is not a registered manager';
    END IF;
    INSERT INTO REPORT (Manager_id, Report_type, Generated_at) VALUES (v_manager, p_type, NOW());
END$$

DELIMITER ;

-- ---------- Roles (least privilege) ----------
CREATE ROLE IF NOT EXISTS 'admin', 'security_guard', 'customer';

-- admin: reads everything, manages setup data, cannot delete or rewrite history
GRANT SELECT ON pl_dbms.* TO 'admin';
GRANT INSERT, UPDATE (Level, Space_type) ON pl_dbms.PARKING_SPACE TO 'admin';
GRANT INSERT, UPDATE ON pl_dbms.ANPR_CAMERA TO 'admin';
GRANT INSERT, UPDATE ON pl_dbms.MANAGER TO 'admin';
GRANT INSERT, DELETE ON pl_dbms.CUSTOMER_VEHICLE TO 'admin';
GRANT EXECUTE ON PROCEDURE pl_dbms.sp_correct_plate TO 'admin';
GRANT EXECUTE ON PROCEDURE pl_dbms.sp_create_report TO 'admin';

-- guard: no direct table access, only gate operations
GRANT SELECT ON pl_dbms.v_active_sessions TO 'security_guard';
GRANT SELECT ON pl_dbms.v_free_spaces     TO 'security_guard';
GRANT EXECUTE ON PROCEDURE pl_dbms.sp_vehicle_entry TO 'security_guard';
GRANT EXECUTE ON PROCEDURE pl_dbms.sp_vehicle_exit  TO 'security_guard';
GRANT EXECUTE ON PROCEDURE pl_dbms.sp_correct_plate TO 'security_guard';

-- customer: own history and free spaces only
GRANT SELECT ON pl_dbms.v_my_sessions TO 'customer';
GRANT SELECT ON pl_dbms.v_free_spaces TO 'customer';
