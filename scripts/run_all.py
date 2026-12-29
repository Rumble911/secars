#!/usr/bin/env python3
"""SecARS: run the tested M2 version (branch main) end to end. Windows.

Steps, in order:
  1. Check tools (git, sqlplus, mvn, npm, java).
  2. Update the repo to branch main. Stops if there are local changes.
  3. Run db/01 as SYS, then db/02 to db/07 as ARS_OWNER.
  4. Run HashGenerator (profile hashgen) and apply its UPDATE lines as ARS_OWNER.
  5. Start the backend in a new window and wait until the database health check is UP.
  6. Install frontend packages and start Vite in a new window.

Does NOT reset the database. For a clean rebuild, follow the reset step in
docs/SETUP_FOR_NEW_MACHINE.md by hand.

Passwords: taken from SYS_PW, ARS_OWNER_PW, APP_USER_PW if set, otherwise asked
at run time. They are never saved.

Options:
  --repo PATH   folder of the project (cloned here if it does not exist)
  --skip-sql    skip steps 3 and 4 (database already built)
"""
import argparse
import getpass
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

HOST = "//localhost:1521/FREEPDB1"
REPO_URL = "https://github.com/Rumble911/secars.git"
ERR = re.compile(r"(ORA-\d{5}|SP2-\d{4})")
UPD = re.compile(r"(UPDATE\s+app_users.*?;)", re.I)


def say(msg):
    print(f"\n=== {msg}", flush=True)


def fail(msg):
    sys.exit(f"\nSTOPPED: {msg}")


def need(tool):
    if shutil.which(tool) is None:
        fail(f"'{tool}' not found. Install it, then open a NEW PowerShell window.")


def run(cmd, cwd=None):
    r = subprocess.run(cmd, cwd=cwd, shell=True, capture_output=True, text=True)
    out = (r.stdout or "") + (r.stderr or "")
    if r.returncode != 0:
        print(out)
        fail(f"command failed: {cmd}")
    return out


def secret(env_name, label):
    val = os.environ.get(env_name)
    return val if val else getpass.getpass(f"{label} (typed, not shown): ")


def run_sql(user, password, files, repo, sysdba=False):
    """Feed CONNECT and @file lines to SQL*Plus on stdin. Stops on any ORA-/SP2- error."""
    who = f'{user}/"{password}"@{HOST}' + (" AS SYSDBA" if sysdba else "")
    script = "\n".join([f"CONNECT {who}"] + [f"@{f}" for f in files] + ["EXIT"]) + "\n"
    r = subprocess.run(["sqlplus", "-L", "-S", "/nolog"], cwd=repo, input=script,
                       capture_output=True, text=True)
    out = (r.stdout or "") + (r.stderr or "")
    errors = ERR.findall(out)
    if errors or r.returncode != 0:
        print(out)
        fail(f"SQL errors {sorted(set(errors))} while running {files}. "
             "Fix the cause, then run again with --skip-sql only if the earlier steps finished.")
    return out


def update_repo(repo):
    say("Updating the project to branch main (tested M2)")
    if not (repo / ".git").exists():
        run(f'git clone "{REPO_URL}" "{repo}"')
    status = run("git status --porcelain", cwd=repo).strip()
    if status:
        fail("the folder has local changes. Save or discard them first:\n" + status)
    run("git fetch --all --tags", cwd=repo)
    run("git checkout main", cwd=repo)
    run("git pull --ff-only origin main", cwd=repo)
    print(run("git log --oneline -1", cwd=repo).strip())


def build_database(repo, sys_pw, owner_pw):
    say("Step 1: db/01 as SYS")
    run_sql("sys", sys_pw, ["db/01_admin_setup.sql"], repo, sysdba=True)
    say("Step 2: db/02 to db/07 as ARS_OWNER")
    run_sql("ars_owner", owner_pw,
            [f"db/{n}" for n in ["02_schema.sql", "03_seed.sql", "04_auth_package.sql",
                                 "05_student_package.sql", "06_staff_packages.sql",
                                 "07_registrar_admin.sql"]],
            repo)


def apply_hashes(repo, backend, owner_pw):
    say("Step 3: HashGenerator (profile hashgen), then apply the UPDATE lines")
    try:
        r = subprocess.run('mvn -q spring-boot:run "-Dspring-boot.run.profiles=hashgen"',
                           cwd=backend, shell=True, capture_output=True, text=True, timeout=300)
        out = (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or "")
    lines = UPD.findall(out)
    if not lines:
        print(out[-3000:])
        fail("no UPDATE app_users lines found in HashGenerator output")
    tmp = Path(tempfile.gettempdir()) / "secars_hashes.sql"
    tmp.write_text("\n".join(lines) + "\nCOMMIT;\n", encoding="utf-8")
    run_sql("ars_owner", owner_pw, [tmp.as_posix()], repo)
    print(f"Applied {len(lines)} password hash updates.")


def start_backend(backend, app_pw):
    say("Step 4: start the backend in a new window")
    env = os.environ.copy()
    env["DB_PASSWORD"] = app_pw
    subprocess.Popen('start "SecARS backend" cmd /k "mvn spring-boot:run"',
                     cwd=backend, env=env, shell=True)
    deadline = time.time() + 180
    while time.time() < deadline:
        try:
            with urllib.request.urlopen("http://localhost:8080/api/health/db", timeout=3) as resp:
                if json.loads(resp.read().decode()).get("database") == "UP":
                    print("Database health check: UP")
                    return
        except Exception:
            pass
        time.sleep(5)
    fail("backend did not report database UP within 3 minutes. Check the backend window "
         "and DB_PASSWORD.")


def start_frontend(frontend):
    say("Step 5: install frontend packages and start Vite in a new window")
    run("npm install", cwd=frontend)
    subprocess.Popen('start "SecARS frontend" cmd /k "npm run dev"', cwd=frontend, shell=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=os.getcwd())
    ap.add_argument("--skip-sql", action="store_true")
    args = ap.parse_args()
    repo = Path(args.repo).resolve()
    backend, frontend = repo / "backend", repo / "frontend"

    say("Checking tools")
    for t in ["git", "sqlplus", "mvn", "npm", "java"]:
        need(t)

    update_repo(repo)

    owner_pw = sys_pw = ""
    if not args.skip_sql:
        sys_pw = secret("SYS_PW", "SYS password")
        owner_pw = secret("ARS_OWNER_PW", "ARS_OWNER password")
        build_database(repo, sys_pw, owner_pw)
        apply_hashes(repo, backend, owner_pw)
    app_pw = secret("APP_USER_PW", "APP_USER password (for the backend)")

    start_backend(backend, app_pw)
    start_frontend(frontend)

    say("Done")
    print("Backend:  http://localhost:8080/api/health")
    print("Frontend: http://localhost:5173")
    print("Log in with a demo account from your local notes file (not stored in the repo).")


if __name__ == "__main__":
    main()
