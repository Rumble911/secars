# M3 security tests (T1 to T10)

Status of every test: **NOT TESTING**. The scripts exist (see `db/security/`), none has been run on Oracle.

| ID | Scenario | Expected | Date | Tester | Result | Evidence |
|----|----------|----------|------|--------|--------|----------|
| T1 | Student reads own grades | Only own rows | - | - | NOT TESTING | - |
| T2 | Student changes studentId in the request | Refused, no other student's rows | - | - | NOT TESTING | - |
| T3 | SQLcl as APP_USER selects a base table | ORA-00942 or ORA-01031 | - | - | NOT TESTING | - |
| T4 | Lecturer edits a grade in a section they do not teach | Refused, and logged | - | - | NOT TESTING | - |
| T5 | Registrar or lecturer requests the audit log | Refused | - | - | NOT TESTING | - |
| T6 | Auditor tries to update a grade | Refused | - | - | NOT TESTING | - |
| T7 | SQLi in LAB before and after the fix | Payload works, then fails after bind | - | - | NOT TESTING | - |
| T8 | Limited sqlmap scan of the LAB | Not conclusive | - | - | NOT TESTING | - |
| T9 | Authorised grade change, then check the log | Actor, old, new, time, record, reason | - | - | NOT TESTING | - |
| T10 | Read National ID through a permitted path | FGA event created | - | - | NOT TESTING | - |

Known gap: the backend change in `ProcedureCalls` (identity on the same connection) has not been compiled, because Maven could not reach its repository in the authoring environment.
