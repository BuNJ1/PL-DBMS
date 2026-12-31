-- Lab accounts. MySQL prints a random password for each one: copy it, never commit it.
USE pl_dbms;
CREATE USER 'pl_admin'@'localhost'    IDENTIFIED BY RANDOM PASSWORD;
CREATE USER 'pl_guard'@'localhost'    IDENTIFIED BY RANDOM PASSWORD;
CREATE USER 'pl_customer'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
GRANT 'admin'          TO 'pl_admin'@'localhost';
GRANT 'security_guard' TO 'pl_guard'@'localhost';
GRANT 'customer'       TO 'pl_customer'@'localhost';
SET DEFAULT ROLE ALL TO 'pl_admin'@'localhost', 'pl_guard'@'localhost', 'pl_customer'@'localhost';
INSERT INTO MANAGER VALUES (1, 'Manager A', 'pl_admin');
INSERT INTO CUSTOMER_VEHICLE VALUES ('pl_customer', 'ABC-1234');
