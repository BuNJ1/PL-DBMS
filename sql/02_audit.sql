-- Audit triggers (DFIR): who, when, what, old value, new value
USE pl_dbms;
DELIMITER $$

CREATE TRIGGER trg_parking_session_ai AFTER INSERT ON PARKING_SESSION FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'PARKING_SESSION', NEW.Session_id,
            NULL,
            JSON_OBJECT('License_plate', NEW.License_plate, 'Space_ID', NEW.Space_ID, 'Entry_camera_id', NEW.Entry_camera_id, 'Exit_camera_id', NEW.Exit_camera_id, 'Entry_time', NEW.Entry_time, 'Exit_time', NEW.Exit_time),
            @audit_reason)$$

CREATE TRIGGER trg_parking_session_au AFTER UPDATE ON PARKING_SESSION FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'PARKING_SESSION', NEW.Session_id,
            JSON_OBJECT('License_plate', OLD.License_plate, 'Space_ID', OLD.Space_ID, 'Entry_camera_id', OLD.Entry_camera_id, 'Exit_camera_id', OLD.Exit_camera_id, 'Entry_time', OLD.Entry_time, 'Exit_time', OLD.Exit_time),
            JSON_OBJECT('License_plate', NEW.License_plate, 'Space_ID', NEW.Space_ID, 'Entry_camera_id', NEW.Entry_camera_id, 'Exit_camera_id', NEW.Exit_camera_id, 'Entry_time', NEW.Entry_time, 'Exit_time', NEW.Exit_time),
            @audit_reason)$$

CREATE TRIGGER trg_parking_session_ad AFTER DELETE ON PARKING_SESSION FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'PARKING_SESSION', OLD.Session_id,
            JSON_OBJECT('License_plate', OLD.License_plate, 'Space_ID', OLD.Space_ID, 'Entry_camera_id', OLD.Entry_camera_id, 'Exit_camera_id', OLD.Exit_camera_id, 'Entry_time', OLD.Entry_time, 'Exit_time', OLD.Exit_time),
            NULL,
            @audit_reason)$$

CREATE TRIGGER trg_payment_ai AFTER INSERT ON PAYMENT FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'PAYMENT', NEW.Payment_id,
            NULL,
            JSON_OBJECT('Session_id', NEW.Session_id, 'Amount', NEW.Amount, 'Payment_time', NEW.Payment_time, 'Payment_method', NEW.Payment_method),
            @audit_reason)$$

CREATE TRIGGER trg_payment_au AFTER UPDATE ON PAYMENT FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'PAYMENT', NEW.Payment_id,
            JSON_OBJECT('Session_id', OLD.Session_id, 'Amount', OLD.Amount, 'Payment_time', OLD.Payment_time, 'Payment_method', OLD.Payment_method),
            JSON_OBJECT('Session_id', NEW.Session_id, 'Amount', NEW.Amount, 'Payment_time', NEW.Payment_time, 'Payment_method', NEW.Payment_method),
            @audit_reason)$$

CREATE TRIGGER trg_payment_ad AFTER DELETE ON PAYMENT FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'PAYMENT', OLD.Payment_id,
            JSON_OBJECT('Session_id', OLD.Session_id, 'Amount', OLD.Amount, 'Payment_time', OLD.Payment_time, 'Payment_method', OLD.Payment_method),
            NULL,
            @audit_reason)$$

CREATE TRIGGER trg_parking_space_ai AFTER INSERT ON PARKING_SPACE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'PARKING_SPACE', NEW.Space_ID,
            NULL,
            JSON_OBJECT('Level', NEW.Level, 'Space_type', NEW.Space_type, 'Status', NEW.Status),
            @audit_reason)$$

CREATE TRIGGER trg_parking_space_au AFTER UPDATE ON PARKING_SPACE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'PARKING_SPACE', NEW.Space_ID,
            JSON_OBJECT('Level', OLD.Level, 'Space_type', OLD.Space_type, 'Status', OLD.Status),
            JSON_OBJECT('Level', NEW.Level, 'Space_type', NEW.Space_type, 'Status', NEW.Status),
            @audit_reason)$$

CREATE TRIGGER trg_parking_space_ad AFTER DELETE ON PARKING_SPACE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'PARKING_SPACE', OLD.Space_ID,
            JSON_OBJECT('Level', OLD.Level, 'Space_type', OLD.Space_type, 'Status', OLD.Status),
            NULL,
            @audit_reason)$$

CREATE TRIGGER trg_anpr_camera_ai AFTER INSERT ON ANPR_CAMERA FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'ANPR_CAMERA', NEW.Camera_ID,
            NULL,
            JSON_OBJECT('Gate_Type', NEW.Gate_Type, 'Location', NEW.Location),
            @audit_reason)$$

CREATE TRIGGER trg_anpr_camera_au AFTER UPDATE ON ANPR_CAMERA FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'ANPR_CAMERA', NEW.Camera_ID,
            JSON_OBJECT('Gate_Type', OLD.Gate_Type, 'Location', OLD.Location),
            JSON_OBJECT('Gate_Type', NEW.Gate_Type, 'Location', NEW.Location),
            @audit_reason)$$

CREATE TRIGGER trg_anpr_camera_ad AFTER DELETE ON ANPR_CAMERA FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'ANPR_CAMERA', OLD.Camera_ID,
            JSON_OBJECT('Gate_Type', OLD.Gate_Type, 'Location', OLD.Location),
            NULL,
            @audit_reason)$$

CREATE TRIGGER trg_customer_vehicle_ai AFTER INSERT ON CUSTOMER_VEHICLE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'CUSTOMER_VEHICLE', NEW.License_plate,
            NULL,
            JSON_OBJECT('Db_user', NEW.Db_user, 'License_plate', NEW.License_plate),
            @audit_reason)$$

CREATE TRIGGER trg_customer_vehicle_au AFTER UPDATE ON CUSTOMER_VEHICLE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'CUSTOMER_VEHICLE', NEW.License_plate,
            JSON_OBJECT('Db_user', OLD.Db_user, 'License_plate', OLD.License_plate),
            JSON_OBJECT('Db_user', NEW.Db_user, 'License_plate', NEW.License_plate),
            @audit_reason)$$

CREATE TRIGGER trg_customer_vehicle_ad AFTER DELETE ON CUSTOMER_VEHICLE FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'CUSTOMER_VEHICLE', OLD.License_plate,
            JSON_OBJECT('Db_user', OLD.Db_user, 'License_plate', OLD.License_plate),
            NULL,
            @audit_reason)$$

CREATE TRIGGER trg_manager_ai AFTER INSERT ON MANAGER FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'INSERT', 'MANAGER', NEW.Manager_id,
            NULL,
            JSON_OBJECT('Name', NEW.Name, 'Db_user', NEW.Db_user),
            @audit_reason)$$

CREATE TRIGGER trg_manager_au AFTER UPDATE ON MANAGER FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'UPDATE', 'MANAGER', NEW.Manager_id,
            JSON_OBJECT('Name', OLD.Name, 'Db_user', OLD.Db_user),
            JSON_OBJECT('Name', NEW.Name, 'Db_user', NEW.Db_user),
            @audit_reason)$$

CREATE TRIGGER trg_manager_ad AFTER DELETE ON MANAGER FOR EACH ROW
    INSERT INTO AUDIT_LOG (Db_user, Action, Table_name, Record_key, Old_values, New_values, Reason)
    VALUES (USER(), 'DELETE', 'MANAGER', OLD.Manager_id,
            JSON_OBJECT('Name', OLD.Name, 'Db_user', OLD.Db_user),
            NULL,
            @audit_reason)$$

-- the log is append-only
CREATE TRIGGER trg_audit_no_update BEFORE UPDATE ON AUDIT_LOG FOR EACH ROW
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'AUDIT_LOG is append-only'$$

-- the log is append-only
CREATE TRIGGER trg_audit_no_delete BEFORE DELETE ON AUDIT_LOG FOR EACH ROW
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'AUDIT_LOG is append-only'$$

-- no payment for a car that is still inside
CREATE TRIGGER trg_payment_bi BEFORE INSERT ON PAYMENT FOR EACH ROW
BEGIN
    IF (SELECT Exit_time FROM PARKING_SESSION WHERE Session_id = NEW.Session_id) IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Session is still open';
    END IF;
END$$

DELIMITER ;
