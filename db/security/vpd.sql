-- ==================================================================
-- M3 / SR04: Row-Level Security (VPD) on ENROLLMENTS (holds grades).
-- Run as SYS first (only once):  GRANT CREATE ANY CONTEXT TO ars_owner;
-- Then run as ARS_OWNER. NOT YET RUN: see docs/M3/M3_NOTES.md (open decisions).
-- ==================================================================

-- Context that only the ars_ctx_pkg package may set (USING clause).
CREATE OR REPLACE CONTEXT ars_ctx USING ars_owner.ars_ctx_pkg;

-- Sets and clears the identity. Identity comes from app_users, not from the client.
CREATE OR REPLACE PACKAGE ars_ctx_pkg AUTHID DEFINER AS
  PROCEDURE set_identity(p_username IN VARCHAR2);
  PROCEDURE clear_identity;
END ars_ctx_pkg;
/
CREATE OR REPLACE PACKAGE BODY ars_ctx_pkg AS
  PROCEDURE set_identity(p_username IN VARCHAR2) IS
    v_uid     app_users.user_id%TYPE;
    v_role    app_users.app_role%TYPE;
    v_student app_users.student_id%TYPE;
    v_lect    app_users.lecturer_id%TYPE;
  BEGIN
    SELECT user_id, app_role, student_id, lecturer_id
      INTO v_uid, v_role, v_student, v_lect
      FROM app_users
     WHERE username = p_username AND active = 1;

    DBMS_SESSION.SET_CONTEXT('ARS_CTX', 'USER_ID',     TO_CHAR(v_uid));
    DBMS_SESSION.SET_CONTEXT('ARS_CTX', 'ROLE',        v_role);
    DBMS_SESSION.SET_CONTEXT('ARS_CTX', 'STUDENT_ID',  NVL(TO_CHAR(v_student), ''));
    DBMS_SESSION.SET_CONTEXT('ARS_CTX', 'LECTURER_ID', NVL(TO_CHAR(v_lect), ''));
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      DBMS_SESSION.CLEAR_ALL_CONTEXT('ARS_CTX');   -- unknown or disabled user: no identity
  END set_identity;

  PROCEDURE clear_identity IS
  BEGIN
    DBMS_SESSION.CLEAR_ALL_CONTEXT('ARS_CTX');
  END clear_identity;
END ars_ctx_pkg;
/

-- Predicate function. No identity -> no rows.
CREATE OR REPLACE PACKAGE ars_vpd_pkg AUTHID DEFINER AS
  FUNCTION enrollment_predicate(p_schema IN VARCHAR2, p_object IN VARCHAR2) RETURN VARCHAR2;
END ars_vpd_pkg;
/
CREATE OR REPLACE PACKAGE BODY ars_vpd_pkg AS
  FUNCTION enrollment_predicate(p_schema IN VARCHAR2, p_object IN VARCHAR2) RETURN VARCHAR2 IS
    v_role VARCHAR2(20) := SYS_CONTEXT('ARS_CTX', 'ROLE');
  BEGIN
    IF v_role IS NULL THEN
      RETURN '1=0';
    ELSIF v_role = 'STUDENT' THEN
      RETURN 'student_id = SYS_CONTEXT(''ARS_CTX'', ''STUDENT_ID'')';
    ELSIF v_role = 'LECTURER' THEN
      RETURN 'offering_id IN (SELECT o.offering_id FROM course_offerings o '
          || 'WHERE o.lecturer_id = SYS_CONTEXT(''ARS_CTX'', ''LECTURER_ID''))';
    ELSIF v_role IN ('REGISTRAR', 'AUDITOR') THEN
      RETURN '1=1';
    ELSE
      RETURN '1=0';
    END IF;
  END enrollment_predicate;
END ars_vpd_pkg;
/

-- Attach the policy (re-runnable: drops an old one first).
BEGIN
  BEGIN
    DBMS_RLS.DROP_POLICY('ARS_OWNER', 'ENROLLMENTS', 'ENROLLMENT_VPD');
  EXCEPTION WHEN OTHERS THEN NULL;  -- policy did not exist
  END;
  DBMS_RLS.ADD_POLICY(
    object_schema   => 'ARS_OWNER',
    object_name     => 'ENROLLMENTS',
    policy_name     => 'ENROLLMENT_VPD',
    function_schema => 'ARS_OWNER',
    policy_function => 'ARS_VPD_PKG.ENROLLMENT_PREDICATE',
    statement_types => 'SELECT, INSERT, UPDATE, DELETE',
    update_check    => TRUE);
END;
/

GRANT EXECUTE ON ars_ctx_pkg TO app_user;
