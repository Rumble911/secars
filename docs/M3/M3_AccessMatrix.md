# M3 access matrix (draft, to verify on Oracle)

## Database accounts

| Account | Purpose | Privileges | Used by |
|---------|---------|------------|---------|
| SYS / SYSTEM | Setup only | All | Never by the application |
| ARS_OWNER | Owns tables and packages | Owns everything in the schema | Scripts only, never the app |
| APP_USER | Application connection | CREATE SESSION, EXECUTE on ARS_AUTH, ARS_STUDENT, ARS_LECTURER, ARS_REGISTRAR, ARS_AUDITOR, ARS_ADMIN, ARS_CTX_PKG | Spring Boot |

APP_USER has no SELECT, INSERT, UPDATE or DELETE on any table or view.

## Application roles (VPD context ROLE)

| Role | Enrolment rows (VPD) | Grades | Changes | Audit log | Login |
|------|----------------------|--------|---------|-----------|-------|
| STUDENT | own rows only | read own published grades | none | none | yes |
| LECTURER | rows of sections they teach | enter/edit in OPEN sections | submit own sections | none | yes |
| REGISTRAR | all | publish; request and approve changes (not own) | records, enrolments | cannot erase (no table grant) | yes |
| AUDITOR | all (read) | read only | none (SR08) | read only | yes |

## Enforcement layers

1. Spring Security: URL role matchers (`/api/student/**` etc.).
2. Package check: each package re-reads the role from `app_users` (`role_of`) and refuses with ORA-20403.
3. VPD: the database filters rows by the identity set on the same connection (`ars_ctx_pkg.set_identity`).
4. Least privilege: APP_USER has no table privileges (`users_roles.sql`).

## Trust limit (for the report)

`set_identity` takes a username. The backend calls it with the authenticated name, but any code running as APP_USER could call it with another name. VPD protects against client-side tampering, not against code that already runs as APP_USER.

## Expected results (T1 to T6)

To be filled in after running: date, tester, steps, expected, actual, PASS/FAIL, evidence.
