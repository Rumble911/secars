# SecARS - Project Documentation

Course 906313 Information and Database Security, Al al-Bayt University.
Team: Abdullah Ibrahim Hassan, Abdulrahman Al-Otaibi.

**Status summary (as of 27/12/2026)**

| Milestone | State | Where |
|---|---|---|
| M1 Requirements and design | Done, tag `M1` (e955f2c) | `main` |
| M2 System development | Done and tested, 30 of 30 functional tests PASS, tag `M2` (de55ec6) | `main` |
| M3 Security implementation | Scripts and documents drafted. NOT TESTING. Not merged. | `feature/m3-security` |
| M4 Final | Drafts only. NOT TESTING. Not merged. No `FINAL` tag. | `feature/m3-security` |

`main` is the working, tested M2 version. Do not merge `feature/m3-security` into `main` until the M3 scripts have been run on Oracle and the results are recorded.

## 1. Architecture

- Database: Oracle AI Database Free, pluggable database `FREEPDB1`, listener `localhost:1521`.
- Schemas: `ARS_OWNER` (tables, packages, policies), `APP_USER` (application account, `CREATE SESSION` plus `EXECUTE` on packages only).
- Backend: Spring Boot 3.3.5 on Java 21, port 8080. All database calls go through `ProcedureCalls`.
- Frontend: React 18.3.1 with Vite 5.4.8, port 5173, `/api` proxied to 8080.
- Authentication: BCrypt (cost 12) password hashes in `app_users`, session cookie `HttpOnly` and `SameSite=Strict`, CSRF protection except on login and logout, 15-minute session timeout, account locked for 15 minutes after 5 failed logins.

## 2. Repository layout

| Path | Content |
|---|---|
| `db/00_lab_reset.sql` | Lab-only reset. Requires the typed confirmation `RESET-SECARS`. |
| `db/01_admin_setup.sql` to `db/07_registrar_admin.sql` | M2 schema, seed data, and packages, run in order as `SYS` or `ARS_OWNER` as noted in the file. |
| `db/security/users_roles.sql` | M3. Least-privilege check and revocation for `APP_USER`. NOT TESTING. |
| `db/security/vpd.sql` | M3. Application context and Virtual Private Database policy on `ENROLLMENTS`. NOT TESTING. |
| `db/security/audit.sql` | M3. Unified audit policies and fine-grained audit on `STUDENTS.NATIONAL_ID`. NOT TESTING. |
| `db/security/api_packages.sql` | M3. Grants that let `APP_USER` run only the packages. NOT TESTING. |
| `db/recovery/` | M4. Export and import steps, verification, and masking on the restored copy only. NOT TESTING. |
| `backend/`, `frontend/` | Application code. |
| `lab/` | Isolated SQL injection demo (`ARS_LAB` schema) and safety rules. NOT TESTING. |
| `docs/M2/` | Functional test plan, PDF, and CSV run result. |
| `docs/M3/` | Notes, access matrix, security tests, before-and-after comparison. |
| `docs/M4/` | TDE or TCPS decision, test log, final report. |
| `scripts/` | M2 API and database check scripts. |
| `contribution/weekly_log.md` | Weekly log. |

## 3. Running the M2 version (tested)

See `docs/SETUP_FOR_NEW_MACHINE.md`. Summary:

1. Run `db/01_admin_setup.sql` as SYS (`ALTER SESSION SET CONTAINER = FREEPDB1` first).
2. Run `db/02` to `db/07` as `ARS_OWNER`.
3. Run `HashGenerator` with the `hashgen` profile and apply the printed `UPDATE` lines.
4. Start the backend with `DB_PASSWORD` set as an environment variable. Never write the password in a file in the repo.
5. Start the frontend with `npm install` and `npm run dev`.

Passwords are never stored in Git. Demo passwords are kept in a local file outside the repository.

## 4. M3 - what is written and what is not verified

- The M3 scripts have not been executed on Oracle.
- `ProcedureCalls.java` now sets the identity on the pooled connection before each call (`SET_IDENTITY` or `CLEAR_IDENTITY`). It has not been compiled, because Maven could not reach Maven Central from the drafting environment.
- Expected test outcomes are in `docs/M3/M3_SecurityTests.md`. Every row says NOT TESTING.

**To verify M3 on a local machine (in order):**

1. As `SYS`: `GRANT CREATE ANY CONTEXT TO ars_owner;`
2. As `SYS`: `@db/security/users_roles.sql`
3. As `ARS_OWNER`: `@db/security/vpd.sql`, then `@db/security/audit.sql`, then `@db/security/api_packages.sql`
4. In `backend/`: `mvn -q compile`
5. Re-run the M2 functional tests. VPD changes what a student or lecturer can see, so some M2 results may change.
6. Record each result in `docs/M3/M3_SecurityTests.md` and `evidence/test_log.xlsx` with the real output. Change NOT TESTING only to PASS or FAIL with evidence.

## 5. Known limits

- TDE or TCPS is not configured yet. The choice is still open (`docs/M4/TDE_or_TCPS.md`).
- FR08 (search, sort, filter) is not built.
- Account disabling and session expiry are not tested in M2.
- The seed data was changed by the M2 tests (grade 88, one approved change, CSC122 section 2).
- Trust limit: the application identity is set by the backend. A user who controls the backend can set any identity. This is documented in `docs/M3/M3_AccessMatrix.md`.

## 6. Git rules used

- Commit trailers: `Co-Authored-By` for the assistant and `Claude-Session` URL.
- No secrets in Git (`.env`, passwords, notes files are in `.gitignore`).
- Tags: `M1` on e955f2c, `M2` on de55ec6. `M3` and `FINAL` are not created.
