---
title: "SecARS - Final Report (Draft)"
subtitle: "Course 906313 Information and Database Security, Al al-Bayt University"
---

**Status: DRAFT. Test results are NOT TESTING. Not reviewed. Not merged to main.**

Team: Abdullah Ibrahim Hassan, Abdulrahman Al-Otaibi.

# 1. Introduction and scope

SecARS is a student registration system built on Oracle AI Database Free. Its business rules run inside PL/SQL packages, and the web application only calls those packages. The system has five roles: student, lecturer, registrar, auditor, and an administrative schema owner. The milestone 2 version works and is tested. This report covers the security work in milestones 3 and 4.

# 2. Requirements summary

The system requirements are FR01 to FR12 (functional) and SR01 to SR14 (security), as stated in the course specification v2.0. Milestone 2 covers the functional requirements that were tested (30 of 30 PASS). Requirement FR08 (search, sort and filter) was not built. The security requirements that milestone 3 and 4 address are summarised in `docs/M3/M3_AccessMatrix.md`.

# 3. Architecture and trust boundaries

- Browser to Spring Boot backend (port 8080). The session cookie is `HttpOnly` and `SameSite=Strict`, and CSRF protection applies to every write.
- Backend to Oracle through one application account, `APP_USER`, which has `CREATE SESSION` and `EXECUTE` on packages only.
- Business packages are owned by `ARS_OWNER`. The packages read the caller's role from `app_users`, not from the request.

**Trust limit.** The backend tells the database who the user is. If the backend is compromised, it can claim any identity. The database controls are therefore a second layer, not a replacement for the backend checks.

# 4. Database design and schema owner separation

Three kinds of account are used. `SYS` and `SYSTEM` are used only for setup. `ARS_OWNER` owns all tables, packages and policies. `APP_USER` is the application account. The script `db/security/users_roles.sql` checks and revokes table privileges from `APP_USER`. Its results are NOT TESTING.

# 5. Access control

## 5.1 Roles

Role-based access is enforced in each package (for example `require_registrar` and `require_auditor`). Each denied attempt writes a row to `SECURITY_EVENTS` and raises an application error (ORA-20403).

## 5.2 Virtual Private Database

`db/security/vpd.sql` creates the application context `ARS_CTX`, a package `ARS_CTX_PKG` that sets the identity from `app_users`, and a predicate `ARS_VPD_PKG.enrollment_predicate` on `ENROLLMENTS`:

- Student: rows where `student_id` equals the context value.
- Lecturer: rows for offerings the lecturer teaches.
- Registrar and auditor: all rows.
- No role: no rows.

The policy is attached with `DBMS_RLS`. The backend sets the identity on the same pooled connection before each call (`ProcedureCalls.applyIdentity`). This has not been compiled or run.

# 6. Auditing and fine-grained auditing

`db/security/audit.sql` defines a unified audit policy for administrative actions (user changes, grants, revokes, role creation) and a policy for updates, deletes and selects on `ENROLLMENTS`. A fine-grained audit policy `FGA_NATIONAL_ID` records reads of the `NATIONAL_ID` column in `STUDENTS`. None of these has been run.

# 7. SQL injection

The isolated lab (`lab/isolated_SQLi_demo/`) uses a separate schema `ARS_LAB`. It contains a search function built by string concatenation and the same function fixed with a bind variable. The lab is not connected to the application. Tests T7 and T8 are NOT TESTING.

# 8. Data protection: TDE or TCPS

The choice between Transparent Data Encryption and TCPS (encrypted network) is still open. Both options and their limits are described in `docs/M4/TDE_or_TCPS.md`. No option has been configured or tested. Test T11 is NOT TESTING.

# 9. Backup, restore and masking

`db/recovery/export_import_steps.md` describes a Data Pump export and an import into `ARS_RESTORE` with `REMAP_SCHEMA`. `db/recovery/verify.sql` compares row counts and hashes. `db/recovery/mask.sql` masks names, national IDs and phone numbers, and it runs only on `ARS_RESTORE`. Keys are not changed, so relationships remain intact. Tests T12a and T12b are NOT TESTING.

# 10. Test results

Every test status is recorded in `docs/M3/M3_SecurityTests.md` and `evidence/test_log.xlsx`. At the time of writing, **no security test has been run**, so no result can be reported as PASS. Milestone 2 results are in `docs/M2/M2_FunctionalTests.md` and are tested.

# 11. Limitations and open items

1. Milestone 3 scripts have not been run on Oracle. `ProcedureCalls.java` has not been compiled.
2. TDE or TCPS is not configured. The decision is open.
3. Port or connection scan (T13) is not done.
4. The final report is a draft.
5. Individual contributions must be completed by each member.
6. `main` is the tested M2 version. The M3 and M4 work is on `feature/m3-security` and has not been merged.

# 12. Rebuild steps

See `docs/SETUP_FOR_NEW_MACHINE.md` for the tested M2 build. The M3 steps are in `docs/PROJECT_DOCUMENTATION.md`, section 4.
