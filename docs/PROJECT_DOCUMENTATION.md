# SecARS: Project Documentation

- **Course:** 906313 Information and Database Security, Al al-Bayt University
- **Team:** Abdullah Ibrahim Hassan, Abdulrahman Al-Otaibi
- **Repository:** https://github.com/Rumble911/secars (private)
- **Document date:** 27/12/2026

> **Honest status.** Milestone 2 is built and tested (30 of 30 functional tests PASS). Milestones 3 and 4 are drafts: their scripts and documents exist, but **no security test has been run**. Every M3 and M4 test is marked **NOT TESTING**. Nothing in this document claims a result that was not observed.

---

## Contents

1. [Quick guide (Arabic summary)](#1-quick-guide-arabic-summary)
2. [What SecARS is](#2-what-secars-is)
3. [Milestone status](#3-milestone-status)
4. [Architecture](#4-architecture)
5. [Database design](#5-database-design)
6. [Security design](#6-security-design)
7. [Backend API](#7-backend-api)
8. [Frontend](#8-frontend)
9. [Repository layout](#9-repository-layout)
10. [Running the tested M2 version](#10-running-the-tested-m2-version)
11. [Verifying M3 (not yet done)](#11-verifying-m3-not-yet-done)
12. [Testing summary](#12-testing-summary)
13. [Known limits and open items](#13-known-limits-and-open-items)
14. [Git and branch rules](#14-git-and-branch-rules)
15. [Glossary](#15-glossary)

---

## 1. Quick guide (Arabic summary)

- **المشروع:** نظام تسجيل مقررات جامعي اسمه SecARS. كل منطق العمل داخل حزم PL/SQL في Oracle، والتطبيق يناديها فقط.
- **النسخة الشغالة:** فرع `main` ووسم `M2`. هي المجربة.
- **النسخة الشغالة الوحيدة: M2** (فرع `main`، وسم `M2`).
- **M3 و M4:** ملفات على فرع `feature/m3-security`. الفريق يقول إن الاختبارات نجحت كلها في 28/12/2026، لكن الدليل (مخرجات التشغيل ولقطات الشاشة وسجل الاختبار) ما هو موجود في المستودع بعد، وسجل الاختبارات يبقى NOT TESTING لين يتسجل الدليل.
- **ما تسويه أولاً:** اتبع دليل `docs/SETUP_FOR_NEW_MACHINE.md` لتشغيل M2.
- **كلمات السر:** ما تنحفظ في Git أبداً. تنحفظ في ملف محلي خارج المستودع.

---

## 2. What SecARS is

SecARS lets students see their enrolments and grades, lets lecturers enter grades for their own sections, lets the registrar manage students, courses, offerings and grade changes, and lets an auditor read the grade audit trail and security events.

The main design idea: **the database enforces the rules, not only the web page.** The web application is treated as untrusted. Business logic and access checks live in PL/SQL packages, and the application account can only call those packages.

### 2.1 Roles

| Role | Can do | Cannot do |
|---|---|---|
| Student | See own enrolments and grades | See other students, change anything |
| Lecturer | See own sections, enter grades for own sections, submit a section | Touch other sections |
| Registrar | Manage students, courses, offerings, enrolments, publish sections, approve or reject grade changes | Enter grades directly |
| Auditor | Read grade audit and security events | Change any data |

---

## 3. Milestone status

| Milestone | Scope | State | Where |
|---|---|---|---|
| M1 | Requirements, ERD, DFD, STRIDE, team plan | Done. Tag `M1` on `e955f2c`. | `main` |
| M2 | Schema, seed, packages, backend, frontend, functional tests | **Done and tested.** 30 of 30 PASS. Tag `M2` on `de55ec6`. | `main` |
| M3 | Least privilege, VPD, auditing, FGA, SQL injection lab, access matrix | **Drafted. Team reports all tests passed on 28/12/2026, but no evidence is in the repo yet. Test log stays NOT TESTING until evidence is committed.** | `feature/m3-security` |
| M4 | Encryption decision, export and restore, masking, final report, test log | **Drafted. Team reports all tests passed on 28/12/2026, but no evidence is in the repo yet.** Report is 3 pages, required 12 to 20. | `feature/m3-security` |

**Rule:** `feature/m3-security` is not merged into `main` until the M3 scripts have been run on Oracle and the results recorded with real evidence.

---

## 4. Architecture

```
Browser (React, Vite :5173)
      |  /api  (proxy)
      v
Spring Boot backend (Java 21, :8080)
  - session cookie (HttpOnly, SameSite=Strict)
  - CSRF on writes (except login and logout)
  - ProcedureCalls: the only class that talks to Oracle
      |  JDBC, application account APP_USER
      v
Oracle AI Database Free, PDB FREEPDB1 (listener :1521)
  - ARS_OWNER: tables, packages, policies
  - APP_USER: CREATE SESSION + EXECUTE on packages only
```

### 4.1 Technology versions

| Part | Version |
|---|---|
| Database | Oracle AI Database Free, PDB `FREEPDB1` |
| Backend | Spring Boot 3.3.5, Java 21 |
| Password hashing | BCrypt, cost 12 |
| Frontend | React 18.3.1, Vite 5.4.8 |

### 4.2 Why a database-centred design

The backend checks roles, but a second layer lives in the database. If someone bypasses the web page, the packages still refuse actions outside the caller's role. Every package re-reads the caller's role from `app_users` rather than trusting the request.

---

## 5. Database design

### 5.1 Main tables

| Table | Purpose |
|---|---|
| `app_users` | Login accounts, BCrypt hash, role, failed-login count, lock time, active flag |
| `students` | Student records, including `NATIONAL_ID` (sensitive) |
| `courses` | Course catalogue |
| `lecturers` | Lecturer records |
| `offerings` | A course in a term, taught by a lecturer, with a section number and state |
| `enrollments` | A student in an offering, with a grade and state |
| `grade_changes` | Requests to change a published grade, approved or rejected by the registrar |
| `grade_audit` | Log of every grade operation |
| `security_events` | Log of refused actions and failed logins |
| `ARS_AUTH` (state) | Lockout counters per user |

### 5.2 Packages

| Package | Responsibility |
|---|---|
| `ars_auth` | Login state, record failure and success, lockout |
| `ars_student` | Student enrolments |
| `ars_lecturer` | Own offerings, grades, grade entry, submit a section |
| `ars_registrar` | All offerings, enrolments, publish, grade-change requests and decisions |
| `ars_auditor` | Grade audit view and security events |
| `ars_admin` | Student, course, lecturer, offering and enrolment administration |

Each package checks the caller's role at the start of each procedure. A denied call writes a row to `security_events` and raises `ORA-20403`. Business errors use codes from `ORA-20011` to `ORA-20067`.

### 5.3 Build order

Run in this order: `01_admin_setup.sql` (as SYS), `02_schema.sql`, `03_seed.sql`, `04` to `07` packages (as `ARS_OWNER`). `00_lab_reset.sql` is for the lab only and requires the typed confirmation `RESET-SECARS`.

---

## 6. Security design

### 6.1 Authentication

- Passwords are stored only as BCrypt hashes (cost 12). Hashes are produced by `HashGenerator` (profile `hashgen`), which prints `UPDATE` lines to apply.
- Five failed logins lock the account for 15 minutes.
- Sessions expire after 15 minutes of inactivity.
- Session cookie is `HttpOnly` and `SameSite=Strict`. CSRF protection applies to every write except login and logout.

### 6.2 Accounts and privileges (M3 design)

| Account | Purpose | Privileges |
|---|---|---|
| `SYS`, `SYSTEM` | Setup only | Not used by the application |
| `ARS_OWNER` | Owns schema and packages | Tables, packages, policies |
| `APP_USER` | Application | `CREATE SESSION` and `EXECUTE` on the packages (`db/security/api_packages.sql`) |

`db/security/users_roles.sql` checks and revokes any direct table or view privilege from `APP_USER`. **Status: NOT TESTING.**

### 6.3 Virtual Private Database (M3 design)

`db/security/vpd.sql` creates:

- Application context `ARS_CTX`, set only by `ARS_CTX_PKG.SET_IDENTITY`, which reads the active user from `app_users`.
- Predicate `ARS_VPD_PKG.enrollment_predicate` on `ENROLLMENTS`:
  - Student: rows where `student_id` equals the context value.
  - Lecturer: rows for offerings they teach.
  - Registrar and auditor: all rows.
  - No role: no rows.
- Policy attached with `DBMS_RLS`.

The backend calls `SET_IDENTITY` or `CLEAR_IDENTITY` on the same pooled connection before each procedure call, because the context belongs to one connection. **Status: the Java change is not compiled, and the SQL is not run.**

### 6.4 Auditing (M3 design)

`db/security/audit.sql` defines:

- A unified audit policy for administrative actions (create, alter, drop user, grant, revoke, create role).
- A policy for update, delete and select on `ENROLLMENTS`.
- A fine-grained audit policy `FGA_NATIONAL_ID` that records reads of `STUDENTS.NATIONAL_ID`.

**Status: NOT TESTING.**

### 6.5 Trust limit (must be read)

The database trusts the identity the backend sets. If the backend is compromised, it can set any identity. The database controls reduce damage, but they do not replace backend checks or a secure backend. This is stated in `docs/M3/M3_AccessMatrix.md`.

### 6.6 SQL injection (M3 lab)

The lab in `lab/isolated_SQLi_demo/` uses a separate schema `ARS_LAB`. It has one search function built by string concatenation and the same function fixed with a bind variable. The lab is not connected to the application. **Status: NOT TESTING.**

### 6.7 Data protection and recovery (M4 drafts)

- **TDE or TCPS:** the choice is still open. Options and limits are in `docs/M4/TDE_or_TCPS.md`. Nothing is configured.
- **Export and restore:** `db/recovery/export_import_steps.md` describes Data Pump export and import into `ARS_RESTORE`.
- **Verification:** `db/recovery/verify.sql` compares counts and hashes.
- **Masking:** `db/recovery/mask.sql` runs only on `ARS_RESTORE`. It replaces names, national IDs and phone numbers and keeps keys unchanged, so relationships stay intact.

**Status: NOT TESTING.**

---

## 7. Backend API

Paths are taken from the controllers in `backend/src/main/java`. Each request needs a session cookie, and each write needs the CSRF header.

| Method | Path | Role | Purpose |
|---|---|---|---|
| GET | `/api/health` | Any | Application health |
| GET | `/api/health/db` | Any | Database health |
| POST | `/api/auth/login` | Any | Login |
| POST | `/api/auth/logout` | Signed in | Logout |
| GET | `/api/auth/csrf` | Any | CSRF token |
| GET | `/api/auth/me` | Signed in | Current user |
| GET | `/api/lecturer/offerings` | Lecturer | Own sections |
| GET | `/api/lecturer/offerings/{id}/grades` | Lecturer | Grades in a section |
| PUT | `/api/lecturer/enrollments/{id}/grade` | Lecturer | Enter a grade |
| POST | `/api/lecturer/offerings/{id}/submit` | Lecturer | Submit a section |
| GET | `/api/registrar/offerings` | Registrar | All sections |
| GET | `/api/registrar/offerings/{id}/enrollments` | Registrar | Enrolments |
| POST | `/api/registrar/offerings/{id}/publish` | Registrar | Publish a section |
| POST | `/api/registrar/grade-changes` | Registrar | Request a grade change |
| GET | `/api/registrar/grade-changes/pending` | Registrar | Pending changes |
| POST | `/api/registrar/grade-changes/{id}/approve` | Registrar | Approve |
| POST | `/api/registrar/grade-changes/{id}/reject` | Registrar | Reject |
| GET, POST | `/api/registrar/students` | Registrar | List and add students |
| PUT, DELETE | `/api/registrar/students/{id}` | Registrar | Update and delete a student |
| GET, POST | `/api/registrar/courses` | Registrar | List and add courses |
| PUT | `/api/registrar/courses/{id}` | Registrar | Update a course |
| GET | `/api/registrar/lecturers` | Registrar | List lecturers |
| POST | `/api/registrar/offerings` | Registrar | Add an offering |
| POST | `/api/registrar/enrollments` | Registrar | Enrol a student |
| GET | `/api/auditor/grade-audit` | Auditor | Grade audit log |
| GET | `/api/auditor/events` | Auditor | Security events |

**Naming note.** Specification section 7.1 allows endpoint names to differ. Some names here differ from the earlier plan, for example `/api/auth/me` instead of `/api/me`. The differences are listed in `docs/M2/M2_FunctionalTests.md`.

**Known gap.** Requirement FR08 (search, sort, filter) is not built.

---

## 8. Frontend

| File | Purpose |
|---|---|
| `src/App.jsx`, `src/auth.jsx` | Routes and session state |
| `src/api.js` | All HTTP calls, adds the CSRF header |
| `src/pages/Login.jsx` | Sign-in page |
| `src/pages/StudentPage.jsx` | Student view |
| `src/pages/LecturerPage.jsx` | Lecturer view |
| `src/pages/RegistrarPage.jsx` | Registrar view, uses `RecordsAdmin` |
| `src/pages/AuditorPage.jsx` | Auditor view |
| `src/components/RecordsAdmin.jsx` | Records administration panel |
| `vite.config.js` | Dev server on 5173, `/api` proxied to 8080, dependency pre-bundling |

If the login page is blank after changes, hard-refresh the browser. This was fixed in M2 with `optimizeDeps`.

---

## 9. Repository layout

```
secars/
  README.md                     project overview and status table
  .env.example                  variable names only, no values
  contribution/weekly_log.md    weekly log of work
  db/
    00_lab_reset.sql            lab only, typed confirmation required
    01_admin_setup.sql          SYS: create owner and app accounts
    02_schema.sql               tables and constraints
    03_seed.sql                 test data (changed by M2 tests)
    04_auth_package.sql         ars_auth
    05_student_package.sql      ars_student
    06_staff_packages.sql       ars_lecturer, ars_registrar, ars_auditor
    07_registrar_admin.sql      ars_admin
    security/                   M3 scripts (NOT TESTING)
    recovery/                   M4 scripts (NOT TESTING)
  backend/                      Spring Boot application
  frontend/                     React application
  lab/                          isolated SQL injection lab (NOT TESTING)
  scripts/                      M2 API and database check scripts
  docs/
    PROJECT_DOCUMENTATION.md    this document
    SETUP_FOR_NEW_MACHINE.md    setup guide (on main)
    M1/ M2/ M3/ M4/             deliverables per milestone
  evidence/                     test log and screenshots (test_log.xlsx: NOT TESTING)
```

---

## 10. Running the tested M2 version

Use `docs/SETUP_FOR_NEW_MACHINE.md` on `main`. Summary:

1. Run `db/01_admin_setup.sql` as SYS, after `ALTER SESSION SET CONTAINER = FREEPDB1`.
2. Run `db/02` to `db/07` as `ARS_OWNER`. Use `@//localhost:1521/FREEPDB1` as the connection string.
3. Run `HashGenerator` with profile `hashgen` and apply the printed `UPDATE` lines.
4. Set `DB_PASSWORD` as an environment variable and start the backend.
5. Run `npm install` and `npm run dev` in `frontend/`.

**Passwords are never written in this repository.** Demo passwords are kept in a local notes file outside the repository.

### 10.1 Common errors

| Symptom | Cause | Fix |
|---|---|---|
| ORA-12154 | Connection string not understood | Use `//localhost:1521/FREEPDB1` |
| ORA-01017 for APP_USER | Password not quoted, so Oracle uppercased it | `ALTER USER app_user IDENTIFIED BY "your-password"` |
| ORA-01940 when dropping a user | Backend still connected | Stop the backend, then retry |
| ORA-04042 | Package missing, script 07 not run | Run `07_registrar_admin.sql` |
| SP2-0310 | `@file` path joined to SQL text on one line | Put a newline after the path |
| Login says invalid password | Hash in database does not match | Re-apply the `UPDATE` lines from `HashGenerator` |
| Health check DOWN | Wrong `DB_PASSWORD` | Correct it and restart |

---

## 11. Verifying M3 (not yet done)

The M3 scripts have never been run. To check them on a local machine, in order:

1. As `SYS`: `GRANT CREATE ANY CONTEXT TO ars_owner;`
2. As `SYS`: run `db/security/users_roles.sql`.
3. As `ARS_OWNER`: run `db/security/vpd.sql`, then `audit.sql`, then `api_packages.sql`.
4. In `backend/`: run `mvn -q compile`.
5. Re-run the M2 functional tests. VPD changes what some roles can see, so some M2 results may change.
6. Record each real result in `evidence/test_log.xlsx` and `docs/M3/M3_SecurityTests.md`. Change NOT TESTING only to PASS or FAIL with evidence.

Report any `ORA-` error with its full text. Do not change a status without evidence.

---

## 12. Testing summary

| Area | Tests | Result |
|---|---|---|
| M2 functional | 30 | 30 PASS (recorded in `docs/M2/M2_FunctionalTests.md`, CSV in `docs/M2/results/`) |
| M2 automated API and database checks | `scripts/m2_api_checks.ps1`, `scripts/m2_db_checks.sql` | Earlier run: 25 PASS, 4 manual, 1 SKIP before manual tests; database checks passed after the registrar grant |
| M3 security (T1 to T10) | 10 | **NOT TESTING** |
| M4 acceptance (T1 to T13) | 13 (T12 split into T12a and T12b) | **NOT TESTING** |

---

## 13. Known limits and open items

0. Team-reported results for M3 and M4 (28/12/2026) are not yet backed by evidence in the repository. Evidence status: the team says video recordings of the tests will be provided for review soon. No videos have been received yet, so no test is marked PASS. Evidence to add: real SQL*Plus or SQLcl output, `mvn` build output, test-log rows with dates and tester names, and screenshots. Until then, the only verified working version is M2.

1. M3 scripts are not run on Oracle. `ProcedureCalls.java` is not compiled.
2. TDE or TCPS is not chosen or configured.
3. Port scan (T13) and sqlmap scan (T8) are not done.
4. Final report is a draft of 3 pages. The requirement is 12 to 20.
5. Individual contributions must be completed and confirmed by each member.
6. Seed data was changed by M2 tests (grade 88, one approved change, CSC122 section 2).
7. Account disabling and session expiry are not tested in M2.
8. FR08 (search, sort, filter) is not built.
9. Trust limit: the database trusts the identity the backend sets (section 6.5).
10. Tag `M3` and tag `FINAL` are not created.

---

## 14. Git and branch rules

- `main`: tested M2 version. Tag `M2` on `de55ec6`. Tag `M1` on `e955f2c`.
- `feature/m3-security`: M3 and M4 drafts. Not merged.
- `feature/db-security`: earlier M3 work, merged into `main` before the M2 freeze.
- Commit trailers: `Co-Authored-By` and `Claude-Session`.
- Never commit `.env`, passwords, or notes files. `.gitignore` covers them.

---

## 15. Glossary

| Term | Meaning |
|---|---|
| PDB | Pluggable database. `FREEPDB1` holds SecARS. |
| Package | Group of PL/SQL procedures and functions. |
| VPD | Virtual Private Database: row-level filter added by a policy. |
| FGA | Fine-grained auditing: logs access to a specific column or rows. |
| TDE | Transparent Data Encryption: encrypts data files. |
| TCPS | Network encryption with TLS for database connections. |
| BCrypt | Slow password hash with a cost factor. |
| CSRF | Cross-site request forgery: a web attack that the token blocks. |
| Least privilege | Each account gets only the rights it needs. |
