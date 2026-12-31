"""SQL injection: vulnerable vs. safe. Lab use only, against your own local database."""
import getpass
import os

import mysql.connector


def vulnerable(cur, plate):
    # BAD: user input becomes part of the SQL code
    cur.execute(f"SELECT Session_id, License_plate, Space_ID FROM v_active_sessions "
                f"WHERE License_plate = '{plate}'")
    return cur.fetchall()


def safe(cur, plate):
    # GOOD: the SQL text is fixed, the input is sent as data only
    cur.execute("SELECT Session_id, License_plate, Space_ID FROM v_active_sessions "
                "WHERE License_plate = %s", (plate,))
    return cur.fetchall()


def main():
    conn = mysql.connector.connect(
        host=os.getenv("PL_HOST", "localhost"),
        user=os.getenv("PL_USER", "pl_guard"),
        password=os.getenv("PL_PASSWORD") or getpass.getpass("pl_guard password: "),
        database="pl_dbms",
    )
    payload = "' OR '1'='1"
    plain = conn.cursor()
    prepared = conn.cursor(prepared=True)
    print("Input:", payload)
    print("Vulnerable query returned:", len(vulnerable(plain, payload)), "rows")
    print("Safe query returned:      ", len(safe(prepared, payload)), "rows")

    # second line of defence: even injected SQL is limited by the role
    try:
        vulnerable(plain, "' UNION SELECT Payment_id, Payment_method, Amount FROM PAYMENT -- ")
        print("UNION attack: SUCCEEDED")
    except mysql.connector.Error as e:
        print("UNION attack blocked by least privilege:", e.msg)
    conn.close()


if __name__ == "__main__":
    main()
