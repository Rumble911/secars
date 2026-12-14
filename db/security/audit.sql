-- ==================================================================
-- M3 / SR07: Unified Auditing and FGA. Run as ARS_OWNER after vpd.sql.
-- Unified audit policies need AUDIT_ADMIN rights: run the AUDIT lines as SYS
-- if ARS_OWNER gets "insufficient privileges". NOT YET RUN.
-- The grade_change log is the existing GRADE_AUDIT table (grade_audit).
-- ==================================================================

-- 1) Unified Auditing: administrative actions and grade-table access attempts.
CREATE AUDIT POLICY ars_admin_actions
  ACTIONS CREATE USER, ALTER USER, DROP USER, GRANT, REVOKE, CREATE ROLE;
AUDIT POLICY ars_admin_actions;

CREATE AUDIT POLICY ars_grade_table
  ACTIONS UPDATE ON ars_owner.enrollments, DELETE ON ars_owner.enrollments,
          SELECT ON ars_owner.enrollments;
AUDIT POLICY ars_grade_table;

-- 2) FGA: reads of the National ID column, recorded only when rows are returned.
BEGIN
  BEGIN
    DBMS_FGA.DROP_POLICY('ARS_OWNER', 'STUDENTS', 'FGA_NATIONAL_ID');
  EXCEPTION WHEN OTHERS THEN NULL;
  END;
  DBMS_FGA.ADD_POLICY(
    object_schema   => 'ARS_OWNER',
    object_name     => 'STUDENTS',
    policy_name     => 'FGA_NATIONAL_ID',
    audit_column    => 'NATIONAL_ID',
    statement_types => 'SELECT',
    audit_condition => NULL,          -- every read of the column
    enable          => TRUE);
END;
/
