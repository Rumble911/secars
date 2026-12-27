-- ============================================================
-- M3 - api_packages.sql (run as ARS_OWNER, after 04-07 and vpd.sql)
-- STATUS: DRAFT, NOT TESTING (not executed on Oracle yet)
-- Purpose: the application account APP_USER may only EXECUTE the
-- business packages. It has no table or view privileges (see users_roles.sql).
-- ============================================================
SET ECHO ON
ALTER SESSION SET CONTAINER = FREEPDB1;

GRANT CREATE SESSION TO app_user;

GRANT EXECUTE ON ars_owner.ars_auth      TO app_user;
GRANT EXECUTE ON ars_owner.ars_student   TO app_user;
GRANT EXECUTE ON ars_owner.ars_lecturer  TO app_user;
GRANT EXECUTE ON ars_owner.ars_registrar TO app_user;
GRANT EXECUTE ON ars_owner.ars_auditor   TO app_user;
GRANT EXECUTE ON ars_owner.ars_admin     TO app_user;
GRANT EXECUTE ON ars_owner.ars_ctx_pkg   TO app_user;

-- Check: APP_USER should show only EXECUTE on the packages above
SELECT table_name, privilege
  FROM dba_tab_privs
 WHERE grantee = 'APP_USER'
   AND owner = 'ARS_OWNER'
 ORDER BY table_name;
