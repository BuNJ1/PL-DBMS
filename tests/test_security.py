"""Proves the security controls work. Needs a MySQL account that may create users (e.g. root).
Run after sql/01..04 on a fresh lab database (do NOT run 05 first). It writes test data:
reset the database afterwards."""
import getpass
import os
import secrets

import mysql.connector

HOST = os.getenv("PL_HOST", "localhost")
SOCKET = os.getenv("PL_SOCKET")
passed = failed = 0


def connect(user, password):
    args = dict(user=user, password=password, database="pl_dbms", autocommit=True)
    args.update({"unix_socket": SOCKET} if SOCKET else {"host": HOST})
    return mysql.connector.connect(**args)


def run(conn, sql, params=None):
    cur = conn.cursor(buffered=True)
    cur.execute(sql, params)
    rows = cur.fetchall() if cur.with_rows else []
    while cur.nextset():
        pass
    cur.close()
    return rows


def check(name, conn, sql, allowed):
    global passed, failed
    try:
        run(conn, sql)
        ok, detail = allowed, "allowed"
    except mysql.connector.Error as e:
        ok, detail = not allowed, f"blocked ({e.errno})"
    passed += ok
    failed += not ok
    print(f"{'PASS' if ok else 'FAIL'}  {name}: {detail}")


def expect(name, condition):
    global passed, failed
    passed += bool(condition)
    failed += not condition
    print(f"{'PASS' if condition else 'FAIL'}  {name}")


root_user = os.getenv("PL_ROOT_USER", "root")
root_pw = os.getenv("PL_ROOT_PASSWORD")
if root_pw is None:
    root_pw = getpass.getpass(f"{root_user} password: ")
root = connect(root_user, root_pw)

users = {"t_admin": "admin", "t_guard": "security_guard", "t_cust": "customer"}
conns = {}
try:
    for user, role in users.items():
        pw = secrets.token_urlsafe(24) + "aA1!"
        run(root, f"CREATE USER '{user}'@'localhost' IDENTIFIED BY '{pw}'")
        run(root, f"GRANT '{role}' TO '{user}'@'localhost'")
        run(root, f"SET DEFAULT ROLE ALL TO '{user}'@'localhost'")
        conns[user] = connect(user, pw)
    run(root, "INSERT INTO MANAGER VALUES (99, 'Test Manager', 't_admin')")
    run(root, "INSERT INTO CUSTOMER_VEHICLE VALUES ('t_cust', 'ABC-1234')")
    admin, guard, cust = conns["t_admin"], conns["t_guard"], conns["t_cust"]

    print("\n-- RBAC")
    check("guard reads PAYMENT", guard, "SELECT * FROM PAYMENT", False)
    check("guard edits a session directly", guard, "UPDATE PARKING_SESSION SET Entry_time = NOW()", False)
    check("guard reads audit log", guard, "SELECT * FROM AUDIT_LOG", False)
    check("customer reads all sessions", cust, "SELECT * FROM PARKING_SESSION", False)
    check("customer runs exit procedure", cust, "CALL sp_vehicle_exit('ABC-1234', 2, 'Cash')", False)
    plates = {r[0] for r in run(cust, "SELECT License_plate FROM v_my_sessions")}
    expect("customer sees only own vehicle", plates == {"ABC-1234"})
    check("admin reads audit log", admin, "SELECT * FROM AUDIT_LOG", True)
    check("admin deletes a payment", admin, "DELETE FROM PAYMENT", False)
    check("admin edits audit log", admin, "UPDATE AUDIT_LOG SET Db_user = 'x'", False)
    check("admin creates report", admin, "CALL sp_create_report('Occupancy')", True)

    print("\n-- Gate operations")
    check("guard registers entry", guard, "CALL sp_vehicle_entry('TST-0001','Sedan','White',8,1)", True)
    check("same plate enters twice", guard, "CALL sp_vehicle_entry('TST-0001','Sedan','White',7,1)", False)
    check("occupied space reused", guard, "CALL sp_vehicle_entry('TST-0002','SUV','Black',8,1)", False)
    check("exit camera used for entry", guard, "CALL sp_vehicle_entry('TST-0003','SUV','Black',7,2)", False)
    check("malformed plate", guard, "CALL sp_vehicle_entry('<script>','SUV','Black',7,1)", False)
    check("invalid payment method", guard, "CALL sp_vehicle_exit('TST-0001', 2, 'Free')", False)
    expect("failed exit was rolled back",
           run(root, "SELECT COUNT(*) FROM PARKING_SESSION WHERE Open_plate='TST-0001'")[0][0] == 1)
    sid = run(root, "SELECT Session_id FROM PARKING_SESSION WHERE Open_plate='TST-0001'")[0][0]
    check("plate fix without reason", guard, f"CALL sp_correct_plate({sid},'TST-0009','')", False)
    check("plate fix with reason", guard, f"CALL sp_correct_plate({sid},'TST-0009','camera misread')", True)
    check("guard registers exit", guard, "CALL sp_vehicle_exit('TST-0009', 2, 'Card')", True)

    print("\n-- Integrity and audit (even for root)")
    check("payment for open session", root,
          "INSERT INTO PAYMENT (Session_id,Amount,Payment_time,Payment_method) VALUES (4,1,NOW(),'Cash')", False)
    check("negative amount", root, "UPDATE PAYMENT SET Amount = -1 WHERE Payment_id = 1", False)
    check("exit before entry", root,
          "UPDATE PARKING_SESSION SET Exit_time='2000-01-01' WHERE Session_id=1", False)
    check("delete from audit log", root, "DELETE FROM AUDIT_LOG", False)
    row = run(root, "SELECT Db_user, Reason, Old_values, New_values FROM AUDIT_LOG "
                    "WHERE Table_name='PARKING_SESSION' AND Reason IS NOT NULL")
    expect("plate fix audited with user, reason, old and new",
           row and row[0][0].startswith("t_guard@") and row[0][1] == "camera misread"
           and "TST-0001" in row[0][2] and "TST-0009" in row[0][3])
finally:
    for c in conns.values():
        c.close()
    run(root, "DELETE FROM MANAGER WHERE Db_user='t_admin' AND Manager_id NOT IN (SELECT Manager_id FROM REPORT)")
    for user in users:
        run(root, f"DROP USER IF EXISTS '{user}'@'localhost'")

print(f"\n{passed} passed, {failed} failed")
raise SystemExit(1 if failed else 0)
