# Weekly log

Short written status per week: who did what, decisions, problems, next steps. Commit history is the primary evidence of each member's contribution.

## Week of 02/11/2026 (M1)
- Group formed; name SecARS agreed.
- M1 documents drafted (requirements, ERD, architecture/DFD, STRIDE, team plan); to be reviewed by the second member of each deliverable.
- Repository created with the mandatory structure; tag `M1` planned for 06/11/2026.

## Week of 09/11/2026 (M2)
- Built the database packages (login, student, lecturer, registrar, auditor), the Spring Boot API and the four role screens; merged to `main` at `4a97d17`, tag `M2` pushed.
- Added the functional test plan (30 tests, `docs/M2/M2_FunctionalTests.md`) and the test runner `scripts/m2_api_checks.ps1` with DB checks in `scripts/m2_db_checks.sql`.
- Fixed: `registrar2` was missing from the seed and the hash tool (M1 needs two registrars for the four-eyes rule).
- FR05 record management built on `feature/db-security` (`638b16f`): package `ARS_ADMIN` (`db/07_registrar_admin.sql`), registrar API for students, courses, sections and enrolments, and a records panel in the registrar screen. Not yet run against Oracle.
- Endpoint names that differ from the suggested table in spec 7.1 are listed in `docs/M2/M2_FunctionalTests.md`. The spec allows this when every function is covered.
- Removed demo passwords from the test plan. The plan now names the environment variables only.
- M2 tests run on a clean rebuild (`db/00_lab_reset.sql`, then `01`-`07`, then `hashgen`): 30 of 30 PASS (T09 done with a new CSC122 section 2 for student1). Results in `docs/M2/M2_FunctionalTests.md`, CSV in `docs/M2/results/`. Tag `M2` moved to `de55ec6`.
- Open for the team: tag `M2` points to the M1 documents commit (`e955f2c`), not to the M2 code commit (`4a97d17`). Decide whether to move it.
- Merged `feature/db-security` into `main`. Endpoint names that differ from the spec's suggested table are documented in the test plan.
- Next: M3 (VPD, auditing, least privilege, SQL injection lab).
