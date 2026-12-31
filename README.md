# PL-DBMS: Security-Hardened Parking Lot Database

A MySQL 8 parking management database (ANPR gates, sessions, payments, reports), hardened from a university schema into a security engineering lab: least-privilege access, a forensic audit trail and a SQL injection demo.

## Features
- Vehicle entry and exit through transactional stored procedures, with row locking
- Fee and duration calculated by the database
- Customer self-service limited to the customer's own vehicles
- Revenue, occupancy and audit queries

## Security Features & Hardening
| Control | What it does |
|---|---|
| RBAC | `admin`, `security_guard`, `customer` roles; the guard has no direct table access |
| Row-level view | Customers see only vehicles linked to their login |
| Audit log | Triggers record who, when, action, old and new values (JSON) |
| Append-only log | UPDATE and DELETE on the log are rejected; application roles have no write access |
| Integrity | CHECK constraints, foreign keys, one open session per car and per space |
| Anti-tampering | Guards cannot set the time or the amount |
| Injection defence | Parameterized queries, backed by least privilege |

Known limits: a database superuser can still bypass these controls. See [the security report](docs/SECURITY_REPORT.md).

## Screenshots
The audit log rejects deletion, even from the root account:

![DELETE on AUDIT_LOG rejected with error 1644](docs/img/audit-append-only.png)

## Data model
```mermaid
erDiagram
    VEHICLE ||--o{ PARKING_SESSION : has
    PARKING_SPACE ||--o{ PARKING_SESSION : hosts
    ANPR_CAMERA ||--o{ PARKING_SESSION : "records entry"
    ANPR_CAMERA |o--o{ PARKING_SESSION : "records exit"
    PARKING_SESSION ||--o| PAYMENT : "paid by"
    MANAGER ||--o{ REPORT : generates
    VEHICLE ||--o{ CUSTOMER_VEHICLE : "linked to login"
```
`AUDIT_LOG` is written by triggers and has no foreign keys, so history survives deletions.

## Setup (lab only)
Requires MySQL 8.0.18+ and Python 3.9+. From the repository folder, open the client with `mysql -u root -p`, then:

```sql
SOURCE sql/01_schema.sql
SOURCE sql/02_audit.sql
SOURCE sql/03_security.sql
SOURCE sql/04_seed.sql
```

`sql/00_reset.sql` **deletes** the database so you can start over.

### Run the security tests (25 checks)
Run on a fresh database, before creating the demo users:
```bash
pip install -r demo/requirements.txt
python tests/test_security.py
```

### Demo users and SQL injection
Reset and reload the four scripts, then:
```sql
SOURCE sql/05_demo_users.sql
```
MySQL prints a random password for each account.
```bash
python demo/sqli_demo.py
```

| Input `' OR '1'='1` | Result on the sample data |
|---|---|
| String-built query | leaks every open session |
| Parameterized query | returns nothing |

Sample queries: `sql/06_queries.sql`. All data is fictional.

*Developed with AI assistance.*
