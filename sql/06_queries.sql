-- Reporting queries (run as admin)
USE pl_dbms;
SELECT * FROM v_active_sessions;
SELECT * FROM v_free_spaces;
SELECT DATE(Payment_time) AS Day, COUNT(*) AS Payments, SUM(Amount) AS Revenue
FROM PAYMENT GROUP BY DATE(Payment_time) ORDER BY Day;
SELECT Payment_method, COUNT(*) AS Payments, SUM(Amount) AS Total
FROM PAYMENT GROUP BY Payment_method;

-- Prepared statement: the value travels separately from the SQL text
PREPARE find_sessions FROM
  'SELECT Session_id, Entry_time, Exit_time FROM PARKING_SESSION WHERE License_plate = ?';
SET @plate = 'ABC-1234';
EXECUTE find_sessions USING @plate;
DEALLOCATE PREPARE find_sessions;

-- DFIR: full timeline of one session
SELECT Changed_at, Db_user, Action, Old_values, New_values, Reason
FROM AUDIT_LOG WHERE Table_name = 'PARKING_SESSION' AND Record_key = '1'
ORDER BY Audit_id;
