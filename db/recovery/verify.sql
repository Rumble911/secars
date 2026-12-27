-- SR11 / T12a: compare the source and the restored copy before masking.
-- Status: NOT TESTING. Run as SYS or SYSTEM.
SET SERVEROUTPUT ON
SELECT 'ARS_OWNER.STUDENTS' AS src, COUNT(*) AS n FROM ars_owner.students
UNION ALL
SELECT 'ARS_RESTORE.STUDENTS', COUNT(*) FROM ars_restore.students;

SELECT 'source hash' AS which,
       STANDARD_HASH(LISTAGG(student_id || '|' || full_name || '|' || national_id || '|' || major, ';')
                     WITHIN GROUP (ORDER BY student_id), 'SHA256') AS h
  FROM ars_owner.students
UNION ALL
SELECT 'restore hash',
       STANDARD_HASH(LISTAGG(student_id || '|' || full_name || '|' || national_id || '|' || major, ';')
                     WITHIN GROUP (ORDER BY student_id), 'SHA256')
  FROM ars_restore.students;
-- Expected before masking: the two counts are equal and the two hashes are equal.
