-- ==================================================================
-- M3 / SR03: least privilege. Run as SYS, then check as ARS_OWNER.
-- APP_USER: CREATE SESSION + EXECUTE on the API packages only.
-- No table privileges, no roles, no SYS/SYSTEM use by the application.
-- NOT YET RUN.
-- ==================================================================
ALTER SESSION SET CONTAINER = FREEPDB1;

-- Remove anything that was granted directly on tables or views (defensive).
BEGIN
  FOR r IN (SELECT owner, table_name, privilege
              FROM dba_tab_privs
             WHERE grantee = 'APP_USER' AND owner = 'ARS_OWNER') LOOP
    EXECUTE IMMEDIATE 'REVOKE ' || r.privilege || ' ON ' || r.owner || '.' || r.table_name || ' FROM app_user';
  END LOOP;
  FOR r IN (SELECT granted_role FROM dba_role_privs WHERE grantee = 'APP_USER') LOOP
    EXECUTE IMMEDIATE 'REVOKE ' || r.granted_role || ' FROM app_user';
  END LOOP;
END;
/

-- Checks (expected results in docs/M3/M3_AccessMatrix.md):
-- 1) system privileges: only CREATE SESSION
SELECT privilege FROM dba_sys_privs WHERE grantee = 'APP_USER';
-- 2) object privileges: only EXECUTE on ARS_* packages
SELECT owner, table_name, privilege FROM dba_tab_privs WHERE grantee = 'APP_USER';
-- 3) roles: none
SELECT granted_role FROM dba_role_privs WHERE grantee = 'APP_USER';
