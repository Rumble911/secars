-- =====================================================================
-- SecARS - FR05 registrar record management (run as ARS_OWNER, after 06)
-- Creates and edits students, courses, sections and enrolments.
-- Only REGISTRAR accounts may call it (role re-checked here, refusals logged).
-- The registrar has no access to audit tables (SR08).
-- Business errors use ORA-20041..20062; the backend shows only those messages.
-- =====================================================================

CREATE OR REPLACE PACKAGE ars_admin AS
  PROCEDURE list_students(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR);
  PROCEDURE add_student(p_username IN VARCHAR2, p_full_name IN VARCHAR2, p_national_id IN VARCHAR2,
                        p_dob IN VARCHAR2, p_major IN VARCHAR2, p_admission_year IN NUMBER);
  PROCEDURE update_student(p_username IN VARCHAR2, p_student_id IN NUMBER,
                           p_full_name IN VARCHAR2, p_major IN VARCHAR2);
  PROCEDURE delete_student(p_username IN VARCHAR2, p_student_id IN NUMBER);

  PROCEDURE list_courses(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR);
  PROCEDURE add_course(p_username IN VARCHAR2, p_code IN VARCHAR2, p_title IN VARCHAR2,
                       p_credit_hours IN NUMBER);
  PROCEDURE update_course(p_username IN VARCHAR2, p_course_id IN NUMBER,
                          p_title IN VARCHAR2, p_credit_hours IN NUMBER);

  PROCEDURE list_lecturers(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR);

  PROCEDURE add_offering(p_username IN VARCHAR2, p_course_id IN NUMBER, p_lecturer_id IN NUMBER,
                         p_term IN VARCHAR2, p_section_no IN NUMBER, p_capacity IN NUMBER);
  PROCEDURE enroll_student(p_username IN VARCHAR2, p_student_id IN NUMBER, p_offering_id IN NUMBER);
END ars_admin;
/

CREATE OR REPLACE PACKAGE BODY ars_admin AS

  FUNCTION role_of(p_username IN VARCHAR2) RETURN VARCHAR2 IS
    v_role VARCHAR2(20);
  BEGIN
    SELECT app_role INTO v_role FROM app_users WHERE username = p_username;
    RETURN v_role;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END role_of;

  -- Logs the refusal in its own committed transaction, then raises.
  PROCEDURE deny(p_username IN VARCHAR2, p_detail IN VARCHAR2) IS
  BEGIN
    INSERT INTO security_events (actor, event_type, outcome, details)
    VALUES (p_username, 'ACCESS_DENIED', 'DENIED', SUBSTR(p_detail, 1, 400));
    COMMIT;
    raise_application_error(-20403, 'Not allowed');
  END deny;

  PROCEDURE require_registrar(p_username IN VARCHAR2) IS
  BEGIN
    IF NVL(role_of(p_username), 'NONE') <> 'REGISTRAR' THEN
      deny(p_username, 'Record management attempted by a non-registrar account');
    END IF;
  END require_registrar;

  -- ------------------------------------------------------------ students

  PROCEDURE list_students(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR) IS
  BEGIN
    require_registrar(p_username);
    OPEN p_cursor FOR
      SELECT student_id, full_name, national_id, major, admission_year,
             TO_CHAR(dob, 'YYYY-MM-DD') AS dob
        FROM students
       ORDER BY student_id
       FETCH FIRST 500 ROWS ONLY;
  END list_students;

  PROCEDURE add_student(p_username IN VARCHAR2, p_full_name IN VARCHAR2, p_national_id IN VARCHAR2,
                        p_dob IN VARCHAR2, p_major IN VARCHAR2, p_admission_year IN NUMBER) IS
    v_dob DATE;
    v_count NUMBER;
  BEGIN
    require_registrar(p_username);

    IF p_full_name IS NULL OR LENGTH(TRIM(p_full_name)) < 3 THEN
      raise_application_error(-20051, 'Full name must be at least 3 characters');
    END IF;
    IF p_national_id IS NULL OR NOT REGEXP_LIKE(p_national_id, '^[0-9]{10}$') THEN
      raise_application_error(-20052, 'National ID must be exactly 10 digits');
    END IF;
    IF p_major IS NULL OR LENGTH(TRIM(p_major)) = 0 THEN
      raise_application_error(-20053, 'Major is required');
    END IF;
    IF p_admission_year IS NULL OR p_admission_year NOT BETWEEN 2015 AND 2030 THEN
      raise_application_error(-20054, 'Admission year must be between 2015 and 2030');
    END IF;
    BEGIN
      v_dob := TO_DATE(p_dob, 'YYYY-MM-DD');
    EXCEPTION
      WHEN OTHERS THEN
        raise_application_error(-20055, 'Date of birth must be in the form YYYY-MM-DD');
    END;

    SELECT COUNT(*) INTO v_count FROM students WHERE national_id = p_national_id;
    IF v_count > 0 THEN
      raise_application_error(-20056, 'Record already exists');
    END IF;

    INSERT INTO students (full_name, national_id, dob, major, admission_year)
    VALUES (TRIM(p_full_name), p_national_id, v_dob, TRIM(p_major), p_admission_year);
    COMMIT;
  END add_student;

  PROCEDURE update_student(p_username IN VARCHAR2, p_student_id IN NUMBER,
                           p_full_name IN VARCHAR2, p_major IN VARCHAR2) IS
  BEGIN
    require_registrar(p_username);
    IF p_full_name IS NULL OR LENGTH(TRIM(p_full_name)) < 3 THEN
      raise_application_error(-20051, 'Full name must be at least 3 characters');
    END IF;
    IF p_major IS NULL OR LENGTH(TRIM(p_major)) = 0 THEN
      raise_application_error(-20053, 'Major is required');
    END IF;

    UPDATE students
       SET full_name = TRIM(p_full_name),
           major     = TRIM(p_major)
     WHERE student_id = p_student_id;
    IF SQL%ROWCOUNT = 0 THEN
      raise_application_error(-20057, 'Student not found');
    END IF;
    COMMIT;
  END update_student;

  PROCEDURE delete_student(p_username IN VARCHAR2, p_student_id IN NUMBER) IS
    v_count NUMBER;
  BEGIN
    require_registrar(p_username);

    SELECT COUNT(*) INTO v_count FROM students WHERE student_id = p_student_id;
    IF v_count = 0 THEN
      raise_application_error(-20057, 'Student not found');
    END IF;

    SELECT COUNT(*) INTO v_count FROM enrollments WHERE student_id = p_student_id;
    IF v_count > 0 THEN
      raise_application_error(-20058, 'Student has enrolments and cannot be deleted');
    END IF;

    DELETE FROM students WHERE student_id = p_student_id;
    COMMIT;
  END delete_student;

  -- ------------------------------------------------------------ courses

  PROCEDURE list_courses(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR) IS
  BEGIN
    require_registrar(p_username);
    OPEN p_cursor FOR
      SELECT course_id, code, title, credit_hours
        FROM courses
       ORDER BY code
       FETCH FIRST 500 ROWS ONLY;
  END list_courses;

  PROCEDURE add_course(p_username IN VARCHAR2, p_code IN VARCHAR2, p_title IN VARCHAR2,
                       p_credit_hours IN NUMBER) IS
    v_count NUMBER;
  BEGIN
    require_registrar(p_username);

    IF p_code IS NULL OR NOT REGEXP_LIKE(p_code, '^[A-Z]{2,4}[0-9]{3}$') THEN
      raise_application_error(-20059, 'Course code must look like CSC104');
    END IF;
    IF p_title IS NULL OR LENGTH(TRIM(p_title)) < 3 THEN
      raise_application_error(-20060, 'Course title must be at least 3 characters');
    END IF;
    IF p_credit_hours IS NULL OR p_credit_hours NOT BETWEEN 1 AND 4 THEN
      raise_application_error(-20061, 'Credit hours must be between 1 and 4');
    END IF;

    SELECT COUNT(*) INTO v_count FROM courses WHERE code = p_code;
    IF v_count > 0 THEN
      raise_application_error(-20056, 'Record already exists');
    END IF;

    INSERT INTO courses (code, title, credit_hours)
    VALUES (p_code, TRIM(p_title), p_credit_hours);
    COMMIT;
  END add_course;

  PROCEDURE update_course(p_username IN VARCHAR2, p_course_id IN NUMBER,
                          p_title IN VARCHAR2, p_credit_hours IN NUMBER) IS
  BEGIN
    require_registrar(p_username);
    IF p_title IS NULL OR LENGTH(TRIM(p_title)) < 3 THEN
      raise_application_error(-20060, 'Course title must be at least 3 characters');
    END IF;
    IF p_credit_hours IS NULL OR p_credit_hours NOT BETWEEN 1 AND 4 THEN
      raise_application_error(-20061, 'Credit hours must be between 1 and 4');
    END IF;

    UPDATE courses
       SET title        = TRIM(p_title),
           credit_hours = p_credit_hours
     WHERE course_id = p_course_id;
    IF SQL%ROWCOUNT = 0 THEN
      raise_application_error(-20062, 'Course not found');
    END IF;
    COMMIT;
  END update_course;

  -- ------------------------------------------------------------ lecturers

  PROCEDURE list_lecturers(p_username IN VARCHAR2, p_cursor OUT SYS_REFCURSOR) IS
  BEGIN
    require_registrar(p_username);
    OPEN p_cursor FOR
      SELECT lecturer_id, full_name, department
        FROM lecturers
       ORDER BY full_name;
  END list_lecturers;

  -- ------------------------------------------------------------ sections

  PROCEDURE add_offering(p_username IN VARCHAR2, p_course_id IN NUMBER, p_lecturer_id IN NUMBER,
                         p_term IN VARCHAR2, p_section_no IN NUMBER, p_capacity IN NUMBER) IS
    v_count NUMBER;
  BEGIN
    require_registrar(p_username);

    IF p_term IS NULL OR NOT REGEXP_LIKE(p_term, '^[0-9]{4}-[0-9]$') THEN
      raise_application_error(-20063, 'Term must look like 2026-1');
    END IF;
    IF p_section_no IS NULL OR p_section_no NOT BETWEEN 1 AND 99 THEN
      raise_application_error(-20064, 'Section number must be between 1 and 99');
    END IF;
    IF p_capacity IS NULL OR p_capacity NOT BETWEEN 1 AND 200 THEN
      raise_application_error(-20065, 'Capacity must be between 1 and 200');
    END IF;

    SELECT COUNT(*) INTO v_count FROM courses WHERE course_id = p_course_id;
    IF v_count = 0 THEN
      raise_application_error(-20062, 'Course not found');
    END IF;
    SELECT COUNT(*) INTO v_count FROM lecturers WHERE lecturer_id = p_lecturer_id;
    IF v_count = 0 THEN
      raise_application_error(-20066, 'Lecturer not found');
    END IF;

    SELECT COUNT(*) INTO v_count
      FROM course_offerings
     WHERE course_id = p_course_id AND term = p_term AND section_no = p_section_no;
    IF v_count > 0 THEN
      raise_application_error(-20056, 'Record already exists');
    END IF;

    INSERT INTO course_offerings (course_id, lecturer_id, term, section_no, capacity)
    VALUES (p_course_id, p_lecturer_id, p_term, p_section_no, p_capacity);
    COMMIT;
  END add_offering;

  PROCEDURE enroll_student(p_username IN VARCHAR2, p_student_id IN NUMBER, p_offering_id IN NUMBER) IS
    v_count    NUMBER;
    v_status   VARCHAR2(10);
    v_capacity NUMBER;
    v_enrolled NUMBER;
  BEGIN
    require_registrar(p_username);

    SELECT COUNT(*) INTO v_count FROM students WHERE student_id = p_student_id;
    IF v_count = 0 THEN
      raise_application_error(-20057, 'Student not found');
    END IF;

    SELECT COUNT(*) INTO v_count FROM course_offerings WHERE offering_id = p_offering_id;
    IF v_count = 0 THEN
      raise_application_error(-20067, 'Section not found');
    END IF;

    SELECT status, capacity INTO v_status, v_capacity
      FROM course_offerings
     WHERE offering_id = p_offering_id;
    IF v_status <> 'OPEN' THEN
      raise_application_error(-20041, 'Section is not open for enrolment');
    END IF;

    SELECT COUNT(*) INTO v_count
      FROM enrollments
     WHERE student_id = p_student_id AND offering_id = p_offering_id;
    IF v_count > 0 THEN
      raise_application_error(-20043, 'Student is already enrolled in this section');
    END IF;

    SELECT COUNT(*) INTO v_enrolled FROM enrollments WHERE offering_id = p_offering_id;
    IF v_enrolled >= v_capacity THEN
      raise_application_error(-20042, 'Section is full');
    END IF;

    INSERT INTO enrollments (student_id, offering_id) VALUES (p_student_id, p_offering_id);
    COMMIT;
  END enroll_student;

END ars_admin;
/

GRANT EXECUTE ON ars_admin TO app_user;

-- Self-check: the package compiled.
SELECT object_name, object_type, status
  FROM user_objects
 WHERE object_name = 'ARS_ADMIN'
 ORDER BY object_type;
-- expected: two rows (PACKAGE, PACKAGE BODY), both VALID
