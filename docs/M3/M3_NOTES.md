# M3 working notes (not final)

Status: **the SQL files in db/security/ are written but NOT run yet.** Every test in M3 must be run on the group's Oracle and recorded with date, tester and evidence (SR14).

## Open decisions and risks (read before running)

1. **Connection pool and session context (main risk).** Oracle session context lives on one connection. The pool reuses connections, so the identity must be set on the same connection that runs the query, for every request. Plan: each backend DB call first runs `ars_ctx_pkg.set_identity(username)` and the same connection then runs the query. Until this is wired into the backend, students and lecturers see no rows, which is the safe failure.
2. **Trust limit (SR04).** `set_identity` takes a username, not a role. Any code running as APP_USER can call it for any username, so VPD protects against the client, not against code that already has APP_USER. The backend must only call it after its own password check. This limit must be written in the report.
3. **Owner and VPD.** ARS_OWNER owns the tables, and VPD applies to the owner too (owner is not exempt). The packages run as ARS_OWNER, so their queries are filtered as well. This is intended, but it must be tested.
4. **Structural limits to report to the instructor before M3 (SR04):** Unified Auditing and FGA availability in Oracle AI Database Free must be checked. If a feature is missing, write it in the report, do not replace it without approval.
5. **TDE or TCPS (SR09, M4):** not decided. Needed before M4.

## Test plan T1 to T10

| ID | Scenario | Expected | Status |
|----|----------|----------|--------|
| T1 | Student reads own grades | Only own rows | not run |
| T2 | Student changes studentId in request | Refused, no rows of another student | not run |
| T3 | SQLcl as APP_USER selects a base table | ORA-00942 or ORA-01031 | not run |
| T4 | Lecturer edits grade in a section they don't teach | Refused and logged | not run |
| T5 | Registrar or lecturer requests audit log | Refused | not run |
| T6 | Auditor tries to update a grade | Refused | not run |
| T7 | SQL injection in LAB before and after fix | Payload works, then fails | not started (LAB) |
| T8 | Limited sqlmap scan of secure app in LAB | No indicator, not conclusive | not started (LAB) |
| T9 | Authorised grade change, check the log | Actor, old, new, time, record, reason | not run |
| T10 | Read National ID through a permitted path | FGA event created | not run |
