-- Fictional sample data
USE pl_dbms;
INSERT INTO VEHICLE VALUES
    ('ABC-1234','Sedan','White'), ('XYZ-5678','SUV','Black'), ('KSA-1111','Sedan','Silver'),
    ('DEF-9012','Hatchback','Red'), ('GHI-3456','Pickup','Grey'), ('JKL-7788','Sedan','Blue');
INSERT INTO PARKING_SPACE VALUES
    (1,'L1','Regular','Available'), (2,'L1','Regular','Available'), (3,'L1','Disabled','Available'),
    (4,'L1','Regular','Occupied'),  (5,'L2','Regular','Occupied'),  (6,'L2','Regular','Available'),
    (7,'L2','Reserved','Available'),(8,'L2','Regular','Available');
INSERT INTO ANPR_CAMERA VALUES
    (1,'Entry','North gate'), (2,'Exit','North gate'), (3,'Entry','South gate'), (4,'Exit','South gate');
INSERT INTO PARKING_SESSION
    (Session_id, License_plate, Space_ID, Entry_camera_id, Exit_camera_id, Entry_time, Exit_time) VALUES
    (1,'ABC-1234',1,1,2,'2026-11-10 08:00','2026-11-10 10:30'),
    (2,'XYZ-5678',2,1,2,'2026-11-10 09:00','2026-11-10 17:00'),
    (3,'KSA-1111',3,3,4,'2026-11-10 12:00','2026-11-10 13:00'),
    (4,'DEF-9012',4,1,NULL,'2026-11-11 07:30',NULL),
    (5,'GHI-3456',5,3,NULL,'2026-11-11 08:15',NULL),
    (6,'ABC-1234',1,1,2,'2026-11-11 06:00','2026-11-11 08:00'),
    (7,'JKL-7788',6,3,4,'2026-11-11 08:00','2026-11-11 09:30');
INSERT INTO PAYMENT VALUES
    (1,1,12.50,'2026-11-10 10:30','Cash'), (2,2,40.00,'2026-11-10 17:00','Card'),
    (3,3,5.00,'2026-11-10 13:00','Cash'),  (4,6,10.00,'2026-11-11 08:00','Card'),
    (5,7,7.50,'2026-11-11 09:30','Cash');
