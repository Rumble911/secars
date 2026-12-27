-- SR12 / T12b: masking on the RESTORED copy only (ARS_RESTORE).
-- Status: NOT TESTING. Run as SYS or SYSTEM, after verify.sql matched.
-- Keys are not changed: student_id and every foreign key stay the same.
DECLARE
  v_schema_guard NUMBER;
BEGIN
  -- Refuse to run on the real schema.
  IF USER NOT IN ('SYS', 'SYSTEM') THEN
    RAISE_APPLICATION_ERROR(-20990, 'Run as SYS or SYSTEM only.');
  END IF;
END;
/
UPDATE ars_restore.students
   SET full_name   = 'Masked Student ' || student_id,
       national_id = '9' || LPAD(student_id, 9, '0'),     -- 10 digits, unique, format kept
       phone       = '07' || LPAD(student_id, 8, '0');
COMMIT;

-- Checks (expected: 0 rows for the first two, and equal counts):
SELECT COUNT(*) AS original_ids_left
  FROM ars_restore.students r JOIN ars_owner.students o ON o.national_id = r.national_id;
SELECT COUNT(*) AS bad_national_ids FROM ars_restore.students
 WHERE NOT REGEXP_LIKE(national_id, '^[0-9]{10}$');
SELECT COUNT(*) AS restore_rows FROM ars_restore.students;
