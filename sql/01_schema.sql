-- PL-DBMS: hardened schema (MySQL 8.0.18+)
CREATE DATABASE pl_dbms CHARACTER SET utf8mb4;
USE pl_dbms;

CREATE TABLE VEHICLE (
    License_plate VARCHAR(15) PRIMARY KEY,
    Vehicle_type  VARCHAR(20),
    Color         VARCHAR(20),
    CONSTRAINT chk_plate CHECK (REGEXP_LIKE(License_plate, '^[A-Z0-9-]{3,15}$', 'c'))
);

CREATE TABLE PARKING_SPACE (
    Space_ID   INT PRIMARY KEY,
    Level      VARCHAR(10) NOT NULL,
    Space_type VARCHAR(20) NOT NULL,
    Status     VARCHAR(10) NOT NULL DEFAULT 'Available',
    CONSTRAINT chk_space_type CHECK (Space_type IN ('Regular','Disabled','Reserved')),
    CONSTRAINT chk_status     CHECK (Status IN ('Available','Occupied'))
);

CREATE TABLE ANPR_CAMERA (
    Camera_ID INT PRIMARY KEY,
    Gate_Type VARCHAR(10) NOT NULL,
    Location  VARCHAR(30) NOT NULL,
    CONSTRAINT chk_gate CHECK (Gate_Type IN ('Entry','Exit'))
);

CREATE TABLE PARKING_SESSION (
    Session_id      INT AUTO_INCREMENT PRIMARY KEY,
    License_plate   VARCHAR(15) NOT NULL,
    Space_ID        INT NOT NULL,
    Entry_camera_id INT NOT NULL,
    Exit_camera_id  INT NULL,
    Entry_time      DATETIME NOT NULL,
    Exit_time       DATETIME NULL,
    -- computed by the database, nobody can type a fake duration
    Duration INT AS (TIMESTAMPDIFF(MINUTE, Entry_time, Exit_time)) STORED,
    -- non-NULL only while the session is open: blocks double entry
    Open_plate VARCHAR(15) AS (IF(Exit_time IS NULL, License_plate, NULL)) VIRTUAL,
    Open_space INT         AS (IF(Exit_time IS NULL, Space_ID, NULL)) VIRTUAL,
    UNIQUE KEY uq_open_plate (Open_plate),
    UNIQUE KEY uq_open_space (Open_space),
    CONSTRAINT chk_times CHECK (Exit_time IS NULL OR Exit_time >= Entry_time),
    CONSTRAINT chk_exit_pair CHECK ((Exit_time IS NULL) = (Exit_camera_id IS NULL)),
    FOREIGN KEY (License_plate)   REFERENCES VEHICLE(License_plate),
    FOREIGN KEY (Space_ID)        REFERENCES PARKING_SPACE(Space_ID),
    FOREIGN KEY (Entry_camera_id) REFERENCES ANPR_CAMERA(Camera_ID),
    FOREIGN KEY (Exit_camera_id)  REFERENCES ANPR_CAMERA(Camera_ID)
);

CREATE TABLE PAYMENT (
    Payment_id     INT AUTO_INCREMENT PRIMARY KEY,
    Session_id     INT NOT NULL UNIQUE,
    Amount         DECIMAL(8,2) NOT NULL,
    Payment_time   DATETIME NOT NULL,
    Payment_method VARCHAR(15) NOT NULL,
    CONSTRAINT chk_amount CHECK (Amount >= 0),
    CONSTRAINT chk_method CHECK (Payment_method IN ('Cash','Card')),
    FOREIGN KEY (Session_id) REFERENCES PARKING_SESSION(Session_id)
);

CREATE TABLE MANAGER (
    Manager_id INT PRIMARY KEY,
    Name       VARCHAR(60) NOT NULL,
    Db_user    VARCHAR(32) NOT NULL UNIQUE
);

CREATE TABLE REPORT (
    Report_id    INT AUTO_INCREMENT PRIMARY KEY,
    Manager_id   INT NOT NULL,
    Report_type  VARCHAR(30) NOT NULL,
    Generated_at DATETIME NOT NULL,
    CONSTRAINT chk_report CHECK (Report_type IN ('Daily revenue','Occupancy')),
    FOREIGN KEY (Manager_id) REFERENCES MANAGER(Manager_id)
);

-- which database login may see which vehicle (row-level access for customers)
CREATE TABLE CUSTOMER_VEHICLE (
    Db_user       VARCHAR(32) NOT NULL,
    License_plate VARCHAR(15) NOT NULL,
    PRIMARY KEY (Db_user, License_plate),
    FOREIGN KEY (License_plate) REFERENCES VEHICLE(License_plate)
);

CREATE TABLE AUDIT_LOG (
    Audit_id   BIGINT AUTO_INCREMENT PRIMARY KEY,
    Changed_at DATETIME(6)  NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Db_user    VARCHAR(128) NOT NULL,
    Action     VARCHAR(6)   NOT NULL,
    Table_name VARCHAR(40)  NOT NULL,
    Record_key VARCHAR(64)  NOT NULL,
    Old_values JSON NULL,
    New_values JSON NULL,
    Reason     VARCHAR(200) NULL,
    KEY idx_audit_record (Table_name, Record_key),
    KEY idx_audit_time (Changed_at)
);
