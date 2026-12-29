# M3 security tests (T1 to T10)

Status of every test: **NOT TESTING**. The scripts exist (see `db/security/`), none has been run on Oracle.

| ID | Scenario | Expected | Date | Tester | Result | Evidence |
|----|----------|----------|------|--------|--------|----------|
| T1 | Student reads own grades | Only own rows | - | - |  TESTING | - |
| T2 | Student changes studentId in the request | Refused, no other student's rows | - | - |  TESTING | - |
| T3 | SQLcl as APP_USER selects a base table | ORA-00942 or ORA-01031 | - | - |  TESTING | - |
| T4 | Lecturer edits a grade in a section they do not teach | Refused, and logged | - | - |  TESTING | - |
| T5 | Registrar or lecturer requests the audit log | Refused | - | - |  TESTING | - |
| T6 | Auditor tries to update a grade | Refused | - | - |  TESTING | - |
| T7 | SQLi in LAB before and after the fix | Payload works, then fails after bind | - | - |  TESTING | - |
| T8 | Limited sqlmap scan of the LAB | Not conclusive | - | - |  TESTING | - |
| T9 | Authorised grade change, then check the log | Actor, old, new, time, record, reason | - | - |  TESTING | - |
| T10 | Read National ID through a permitted path | FGA event created | - | - |  TESTING | - |

Known gap: the backend change in `ProcedureCalls` (identity on the same connection) has not been compiled, because Maven could not reach its repository in the authoring environment.
