# SecARS: setup on a new machine

This guide runs the **M2 version** (tag `M2`, branch `main`), which has been tested. It takes about 1 to 2 hours the first time, mostly for Oracle and downloads.

Do **not** use `feature/m3-security`. Its database scripts are not verified yet, and the backend expects them.

## 0. What you need

| Tool | Check with | Notes |
|------|------------|-------|
| JDK 21 | `java -version` | Must say 21 |
| Maven | `mvn -version` | Any 3.9+ |
| Node.js LTS | `node --version` | 18 or newer |
| Git | `git --version` | |
| Oracle AI Database Free 26ai | connect with SQL*Plus | Service name `FREEPDB1`, listener port 1521 |
| SQL*Plus or SQLcl | `sqlplus -v` | Comes with the Oracle client or the Oracle container |

Check the service name first. Connect as SYS and run `SHOW PDBS;`. You should see `FREEPDB1`. If the name is different, change `DB_URL` in step 5 and in the scripts.

## 1. Get the code

Ask the group owner for access to the repository (it is private), then:

```powershell
git clone https://github.com/Rumble911/secars.git
cd secars
git checkout main
```

## 2. Create the database (once)

Open SQL*Plus as SYS in the container:

```powershell
sqlplus / as sysdba
```
```sql
ALTER SESSION SET CONTAINER = FREEPDB1;
@db/01_admin_setup.sql
```

The script asks you for two passwords: one for `ARS_OWNER` and one for `APP_USER`. **Choose them yourself and write them down outside the project.** Use double quotes when you set them by hand (`IDENTIFIED BY "abc123"`), otherwise Oracle changes the letters to capitals and login fails.

Then run the rest as `ARS_OWNER`. Stay in the same folder, so the relative paths work:

```powershell
sqlplus ars_owner@//localhost:1521/FREEPDB1
```
```sql
@db/02_schema.sql
@db/03_seed.sql
@db/04_auth_package.sql
@db/05_student_package.sql
@db/06_staff_packages.sql
@db/07_registrar_admin.sql
```

**Check** (must print no rows):

```sql
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
```

**Check** (must show `EXECUTE`):

```sql
SELECT privilege FROM user_tab_privs WHERE table_name = 'ARS_ADMIN' AND grantee = 'APP_USER';
```

If `ARS_ADMIN` is missing, step 07 did not run. Run `@db/07_registrar_admin.sql` again.

## 3. Set the demo passwords (once)

The demo accounts (`student1`, `lecturer1`, `registrar1`, `registrar2`, `auditor1`) get their password hashes from a helper that reads the passwords from environment variables. The passwords are never stored in Git. Pick your own, at least 10 characters each:

```powershell
cd backend
$env:DEMO_STUDENT_PW = "<your password>"
$env:DEMO_LECTURER_PW = "<your password>"
$env:DEMO_REGISTRAR_PW = "<your password>"
$env:DEMO_REGISTRAR2_PW = "<your password>"
$env:DEMO_AUDITOR_PW = "<your password>"
mvn spring-boot:run "-Dspring-boot.run.profiles=hashgen"
```

The helper prints five `UPDATE` lines and `COMMIT;`. Copy them into SQL*Plus as `ARS_OWNER` and run them.

**Check** (each row must start with `$2a$12$`):

```sql
SELECT username, SUBSTR(password_hash, 1, 7) FROM app_users ORDER BY username;
```

## 4. Start the backend

Use the `APP_USER` password you set in step 2. Keep this window open.

```powershell
cd backend
$env:DB_PASSWORD = "<APP_USER password>"
mvn spring-boot:run
```

Wait for the line `Started SecarsApplication`. Then open `http://localhost:8080/api/health/db`. The answer must be `{"database":"UP"}`.

## 5. Start the frontend

In a second PowerShell window:

```powershell
cd frontend
npm install
npm run dev
```

Open `http://localhost:5173`, and sign in as `student1` with the password you chose in step 3.

## 6. Run the tests (optional, about 15 minutes)

Follow `docs/M2/M2_FunctionalTests.md`. The automated part is `scripts/m2_api_checks.ps1`. It asks for the passwords from step 3 if they are not set.

## Problems and fixes

| Message | Cause | Fix |
|---------|-------|-----|
| `ORA-12154` on connect | Oracle does not read `host:port/service` in this form | Use `sqlplus ars_owner@//localhost:1521/FREEPDB1` (two slashes) |
| `ORA-01017` on connect | Wrong password, or the password was set without quotes (capitals) | Set it again: `ALTER USER app_user IDENTIFIED BY "yourpass";` as SYS in `FREEPDB1` |
| `ORA-04042` on `ARS_ADMIN` | Step 07 did not run | Run `@db/07_registrar_admin.sql` as `ARS_OWNER` |
| `ORA-01940` when dropping a user | The user still has an open session | Close every SQL*Plus and stop the backend first |
| `Invalid username or password` in the browser | Hashes not written, or passwords differ from step 3 | Run the 5 `UPDATE` lines again, then `COMMIT;` |
| `Invalid username or password` after 5 wrong attempts | Account locked for 15 minutes | `UPDATE app_users SET failed_attempts = 0, locked_until = NULL WHERE username = 'student1'; COMMIT;` |
| `{"database":"DOWN"}` | Backend cannot connect with `DB_PASSWORD` | Check the password, then restart the backend |
| `mvn` not recognised | Maven is not in PATH | Install Maven and open a new PowerShell window |
| `SP2-0310: unable to open file` | Wrong folder, or the file name was typed with extra text | Run `cd` to the `secars` folder, then the `@db/...` command alone |

## Clean rebuild

To start the database again from nothing (lab only, it deletes the two SecARS users):

```powershell
sqlplus / as sysdba
```
```sql
@db/00_lab_reset.sql
```

Type `RESET-SECARS` when asked, then repeat steps 2 and 3. Close every other SQL*Plus window and stop the backend before this step, or the drop fails with `ORA-01940`.

## Never commit

Passwords, `.env` files, wallets and screenshots with real passwords. The repository only contains `.env.example` with placeholders.

## One-command runner (added after the tested run)

The script `scripts/run_all.py` runs the steps above in order: it updates the project to `main`, builds the database (01 as SYS, then 02 to 07 as ARS_OWNER), applies the hash updates, starts the backend and the frontend. It asks for passwords at run time and never saves them. It does not reset the database.

```powershell
python scripts\run_all.py --repo "C:\path\to\secars"
```

Use `--skip-sql` if the database is already built. This script was written after the manual run and has not been run end to end; report any error it shows.
