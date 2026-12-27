# M3 before and after checklist (SR13 and the security settings)

Status: **NOT TESTING**. Fill in the "Before" column on the original setup and the "After" column after `db/security/` runs.

| Setting | Before | After | Evidence |
|---------|--------|-------|----------|
| APP_USER system privileges | not checked | expected: CREATE SESSION only | - |
| APP_USER object privileges | not checked | expected: EXECUTE on ARS_* only | - |
| Listener bound to localhost | not checked | expected: localhost only | - |
| Identity set per call (VPD context) | not present | expected: set on the same connection | - |
| Unified audit policies | none | expected: ars_admin_actions, ars_grade_table enabled | - |
| FGA on STUDENTS.NATIONAL_ID | none | expected: FGA_NATIONAL_ID enabled | - |
