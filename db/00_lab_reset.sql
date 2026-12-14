-- ==================================================================
-- LAB ONLY: drops the SecARS users (ARS_OWNER, APP_USER) and every
-- object they own in FREEPDB1. Do NOT run against any other database.
-- Run as SYS:   sqlplus / as sysdba   then   @db/00_lab_reset.sql
-- After this, run db/01 to db/07 again, then hashgen and m2_db_checks.
-- ==================================================================
SET ECHO OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE

ALTER SESSION SET CONTAINER = FREEPDB1;

ACCEPT confirm PROMPT 'Type RESET-SECARS to confirm: '
BEGIN
  IF '&confirm' <> 'RESET-SECARS' THEN
    RAISE_APPLICATION_ERROR(-20999, 'Confirmation did not match. Nothing was dropped.');
  END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP USER ars_owner CASCADE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE <> -1918 THEN RAISE; END IF;   -- ORA-01918: user does not exist
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP USER app_user CASCADE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE <> -1918 THEN RAISE; END IF;
END;
/

PROMPT SecARS users dropped. Now run db/01 to db/07 in order.
