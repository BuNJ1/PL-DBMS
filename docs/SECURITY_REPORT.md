# PL-DBMS Security Report

## 1. Executive summary
PL-DBMS stores vehicle movements and payments. The original schema modelled the business correctly but had no access control, no change history and few data rules. The hardened version adds role-based access, stored procedures, audit triggers and constraints. 25 automated checks pass on MySQL 8.0.46. This is a lab project, not a production system.

## 2. Architecture
`Gate / staff / customer -> database login -> role -> views and procedures -> tables -> triggers -> AUDIT_LOG`

| Table | Purpose |
|---|---|
| VEHICLE | Plate, type, colour |
| PARKING_SPACE | Level, type, current status |
| ANPR_CAMERA | Entry and exit cameras |
| PARKING_SESSION | One row per visit |
| PAYMENT | At most one per session |
| MANAGER, REPORT | Who generated which report |
| CUSTOMER_VEHICLE | Which login owns which plate |
| AUDIT_LOG | Change history |

## 3. Threat model
Assets: movement history (plates and times, to be treated as personal data), revenue, evidence.

| Threat (STRIDE) | Example | Mitigation | Residual risk |
|---|---|---|---|
| Spoofing | Cloned or misread plate | Audited manual correction | No image or camera authentication |
| Tampering | Guard lowers a fee | Server-side fee, no table access | Guard can move a session to another plate (audited, needs review) |
| Repudiation | "I did not change it" | Audit log with login name | Shared accounts would defeat it |
| Information disclosure | Customer reads others' visits | Roles, filtered view | No encryption configured |
| Denial of service | Lot filled with fake entries | Only staff can register entries | No rate limiting |
| Elevation of privilege | SQL injection in an app | Parameterized queries, least privilege | Superuser compromise bypasses all |

## 4. Review: before and after
| # | Finding | Severity | Before | After |
|---|---|---|---|---|
| 1 | No roles | High | Any connection shared full rights | 3 least-privilege roles |
| 2 | No audit trail | High | Changes untraceable | Triggers, append-only log |
| 3 | Manual duration and fee | High | Could be falsified | Generated column, procedure |
| 4 | Duplicate open sessions | Medium | Possible | Unique generated columns |
| 5 | Free-text status and types | Medium | Any value accepted | CHECK constraints |
| 6 | Exit camera not recorded | Medium | One Camera_ID | Entry and exit camera ids |
| 7 | Multi-step changes not atomic | Medium | Partial updates possible | Transactions |
| 8 | Payment for a car still inside | Medium | Possible | Trigger rejects it |
| 9 | Sample charge inconsistent with others | Low | 150 min charged 15.00 | 12.50 at an assumed 5.00/hour |

SQL injection is an application-layer flaw; the original had no application code. `demo/sqli_demo.py` shows the pattern and the fix.

## 5. Limitations and recommendations
- **Superuser:** can drop triggers or TRUNCATE the log. Ship logs to a separate server and hash-chain them.
- **Visibility:** only data changes are logged, not reads, denied attempts or failed logins. Enable server-side auditing.
- **Authentication:** one account per person, password policy, lockout, MFA in the application.
- **Encryption:** require TLS; encrypt data and backups at rest.
- **Definer:** procedures run as the installing account. Use a locked, minimal owner account.
- **Backups:** scheduled, off-host, with tested restores.
- **Privacy:** set a retention period for movement data.
