-- ==================================================================
-- LAB ONLY. Run as SYS. Creates ARS_LAB, isolated from the SecARS schema.
-- Status: NOT TESTING.
-- ==================================================================
ALTER SESSION SET CONTAINER = FREEPDB1;
-- CREATE USER ars_lab IDENTIFIED BY "<lab password>" QUOTA 20M ON users;
-- GRANT CREATE SESSION, CREATE TABLE, CREATE PROCEDURE TO ars_lab;

CONNECT ars_lab/<lab password>@//localhost:1521/FREEPDB1

CREATE TABLE lab_students (
  id        NUMBER PRIMARY KEY,
  full_name VARCHAR2(100),
  major     VARCHAR2(60)
);
INSERT INTO lab_students VALUES (1, 'Lab Student One', 'CS');
INSERT INTO lab_students VALUES (2, 'Lab Student Two', 'IT');
COMMIT;

-- VULNERABLE: builds SQL by concatenating user input.
CREATE OR REPLACE PROCEDURE search_vulnerable(p_term IN VARCHAR2, p_out OUT SYS_REFCURSOR) IS
  v_sql VARCHAR2(4000);
BEGIN
  v_sql := 'SELECT id, full_name, major FROM lab_students WHERE full_name LIKE ''%' || p_term || '%''';
  OPEN p_out FOR v_sql;
END;
/

-- FIXED: bind variable, no concatenation.
CREATE OR REPLACE PROCEDURE search_fixed(p_term IN VARCHAR2, p_out OUT SYS_REFCURSOR) IS
BEGIN
  OPEN p_out FOR
    SELECT id, full_name, major FROM lab_students
     WHERE full_name LIKE '%' || :t || '%'
    USING p_term;
END;
/
