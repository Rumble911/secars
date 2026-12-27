# SR11: export, restore into a test schema, compare

Status: **NOT TESTING** (steps written, not run).

1. Export `ARS_OWNER` with Data Pump (run in a terminal, not in SQL*Plus):
   `expdp system/<pwd>@//localhost:1521/FREEPDB1 schemas=ARS_OWNER directory=DATA_PUMP_DIR dumpfile=ars_owner_%U.dmp logfile=ars_export.log`
   (Create the directory first as SYS: `CREATE OR REPLACE DIRECTORY data_pump_dir AS '<folder>';` and grant READ, WRITE to ARS_OWNER.)
2. Create the test schema `ARS_RESTORE` (as SYS, quota 50M).
3. Import into it with a schema remap:
   `impdp system/<pwd>@//localhost:1521/FREEPDB1 dumpfile=ars_owner_%U.dmp directory=DATA_PUMP_DIR remap_schema=ARS_OWNER:ARS_RESTORE logfile=ars_import.log`
4. Run `verify.sql` (row counts and hashes). Keep the output as evidence (T12a).
5. Run `mask.sql` on ARS_RESTORE only (T12b). Never run it on ARS_OWNER.

Note: `SYSTEM` is used here only for the export/import tool, which is outside the application. The application never uses it (SR03).
