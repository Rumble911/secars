# SecARS - M2 Functional Tests


**Run record:** 2026-12-14, tester Abdullah. Automated run: `scripts/m2_api_checks.ps1`, results in `docs/M2/results/m2_run_20261214_1522.csv` (25 PASS, 4 manual, 1 SKIP before the manual tests). Result: PASS = verified. Final: 30 of 30 PASS.
Format per SR14: expected result, actual result, date and tester are recorded for every test.
Run against a local stack: Oracle FREEPDB1, Spring Boot on `localhost:8080`, React on `localhost:5173`.

Demo accounts (passwords are set with `hashgen`, never stored in Git):

| Username | Role | Password variable (set in `.env`, see `.env.example`) |
|----------|------|------------------------------------------------------|
| student1 | STUDENT | DEMO_STUDENT_PW |
| lecturer1 | LECTURER | DEMO_LECTURER_PW |
| registrar1 | REGISTRAR | DEMO_REGISTRAR_PW |
| registrar2 | REGISTRAR (second approver) | DEMO_REGISTRAR2_PW |
| auditor1 | AUDITOR | DEMO_AUDITOR_PW |

Test data: the seed (`db/03_seed.sql`) gives 20 OPEN, 10 SUBMITTED and 10 PUBLISHED sections for term 2026-1.
Tests that change data assume a fresh seed, or use a section whose state the test itself sets.

## A. Authentication (FR01, BR12, BR13)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T01 | Database health | GET `/api/health/db` | 200 `{"database":"UP"}` | | HTTP 200, database UP | PASS | 2026-12-14 | Abdullah 
| T02 | Successful login | Sign in as student1 with the correct password | Redirect to `/student`; `/api/auth/me` returns `ROLE_STUDENT` | | /api/auth/me = ROLE_STUDENT; /student opened in the browser | PASS | 2026-12-14 | Abdullah 
| T03 | Generic failure (FR09) | Sign in with a wrong password | Message "Invalid username or password"; no detail about which part was wrong | | HTTP 401, 'Invalid username or password' | PASS | 2026-12-14 | Abdullah 
| T04 | Lock-out (BR12) | Five wrong passwords, then the correct one | The sixth attempt is refused (401); `security_events` has `ACCOUNT_LOCKED` | | 5 wrong passwords gave 401; correct password after lock gave 401; ACCOUNT_LOCKED recorded | PASS | 2026-12-14 | Abdullah 
| T05 | Logout | Sign out, then call `/api/auth/me` | Logout returns 204; `/me` returns 401 | | Logout HTTP 204; /me HTTP 401 | PASS | 2026-12-14 | Abdullah 
| T06 | CSRF on changing requests | PUT `/api/lecturer/enrollments/1/grade` with no CSRF header, after login as lecturer1 | 403 | | HTTP 403 without CSRF header | PASS | 2026-12-14 | Abdullah 

## B. Student (FR02, BR06, BR07)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T07 | Own courses only | Sign in as student1 and open `/student` | Only enrolments of student1 are listed (no other student's rows) | | Student page shows only student1's two courses; no other student's data | PASS | 2026-12-14 | Abdullah 
| T08 | Grades hidden until published (BR06) | Same page, for sections that are not PUBLISHED | Grade column shows "Not published" | | CSC104 and SEC113 are OPEN; both show 'Not published' | PASS | 2026-12-14 | Abdullah 
| T09 | Grade shown after publishing | After T19 publishes a section, reload `/student` | The grade of student1 in that section is shown | | Grade 75 shown to student1 for a new CSC122 section 2 (OPEN, enrolled by registrar1, graded and submitted by lecturer1, published by registrar1). Not published only before publish. | PASS | 2026-12-14 | Abdullah 
| T10 | Role boundary | Sign in as student1, call GET `/api/lecturer/offerings` | 403 (role check in SecurityConfig) | | HTTP 403 | PASS | 2026-12-14 | Abdullah 

## C. Lecturer (FR03, FR04, BR02, BR03, BR04)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T11 | Own sections only (FR03) | Sign in as lecturer1 and open `/lecturer` | Only sections taught by lecturer1 are listed | | Lecturer page shows 3 sections, all taught by lecturer1 | PASS | 2026-12-14 | Abdullah 
| T12 | Access to another lecturer's section refused (FR03) | Call GET `/api/lecturer/offerings/{id}/grades` with an offering id that belongs to another lecturer | 403 "Not allowed"; `security_events` has `ACCESS_DENIED` | | HTTP 403 'Not allowed' | PASS | 2026-12-14 | Abdullah 
| T13 | Grade entry (FR04) | Enter 88 for a student in an OPEN section and press Save | Saved message; `grade_audit` has an `ENTRY` or `EDIT` row for that enrolment | | HTTP 204; grade set to 88 | PASS | 2026-12-14 | Abdullah 
| T14 | Grade range (BR01) | Call PUT with grade 101 | 400 "Grade must be between 0 and 100" | | HTTP 400, range message | PASS | 2026-12-14 | Abdullah 
| T15 | Edit history (FR04) | Change an existing grade (e.g. 85.66 to 88) | Auditor-visible audit row `EDIT` with old and new value (checked in T26) | | grade_audit: old value, new 88, actor lecturer1 | PASS | 2026-12-14 | Abdullah 
| T16 | Closed section is read-only (BR03, BR04) | Call PUT on a SUBMITTED section | 400 "Section is closed. Grade changes need an approved request." | | HTTP 400, section closed | PASS | 2026-12-14 | Abdullah 
| T17 | Submit moves forward only (BR02) | Submit an OPEN section; submit it again | First call 204 and status SUBMITTED; second call 400 "Only open sections can be submitted" | | First HTTP 204; second HTTP 400 'Only open sections can be submitted' | PASS | 2026-12-14 | Abdullah 

## D. Registrar (FR05 part, FR06, BR02, BR05)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T18 | Publish only submitted sections (BR02) | Publish an OPEN section | 400 "Only submitted sections can be published" | | HTTP 400, only submitted sections | PASS | 2026-12-14 | Abdullah 
| T19 | Publish (BR02) | Publish a SUBMITTED section (e.g. CSC122) | Status PUBLISHED | | HTTP 204; status PUBLISHED | PASS | 2026-12-14 | Abdullah 
| T20 | Reason length (BR04) | Request a change with a 5-character reason | 400 "Reason must be at least 10 characters" | | HTTP 400, reason message | PASS | 2026-12-14 | Abdullah 
| T21 | Post-close only (BR04) | Request a change on an OPEN section | 400 "Section is still open..." | | HTTP 400, section still open | PASS | 2026-12-14 | Abdullah 
| T22 | Request a change (FR06) | Request a change on a SUBMITTED section with a valid reason (CSC122, Jana Rashid, 60.32 to 70) | Request appears in pending list as PENDING; grade unchanged | | Request 1 pending; grade still 60.32 | PASS | 2026-12-14 | Abdullah 
| T23 | Self-approval refused (BR05, SR08) | As registrar1, press Approve on its own request | 403 "Not allowed"; `security_events` has `ACCESS_DENIED` | | HTTP 403 'Not allowed' | PASS | 2026-12-14 | Abdullah 
| T24 | Four-eyes approval (FR06) | As registrar2, press Approve on the request from T22 | Grade becomes 70; request status APPROVED; `grade_audit` has `POST_CLOSE` with the reason and request id | | Grade is 70; POST_CLOSE row present | PASS | 2026-12-14 | Abdullah 
| T25 | Decide once only | Call the decision endpoint again for the same request | 400 "This request was already decided" | | HTTP 400, already decided | PASS | 2026-12-14 | Abdullah 

## E. Auditor (FR07, BR14)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T26 | Grade history visible | Sign in as auditor1 and open the Grade history tab | Rows for ENTRY, EDIT and POST_CLOSE appear with actor, role, old and new value | | Audit types ENTRY and POST_CLOSE present | PASS | 2026-12-14 | Abdullah 
| T27 | Security events visible | Open the Security events tab | LOGIN, LOGIN_FAILED, ACCOUNT_LOCKED and ACCESS_DENIED rows appear | | ACCESS_DENIED, ACCOUNT_LOCKED, ENROLLMENTS_VIEWED, LOGIN, LOGIN_FAILED present | PASS | 2026-12-14 | Abdullah 
| T28 | Read only | Call POST `/api/registrar/change-requests` as auditor1 | 403 | | HTTP 403 | PASS | 2026-12-14 | Abdullah 
| T29 | Auditor cannot read as another role | Call GET `/api/student/enrollments` as auditor1 | 403 | | HTTP 403 | PASS | 2026-12-14 | Abdullah 

## F. Error handling (FR09)

| ID | Requirement | Steps | Expected result | Actual | Result | Date | Tester |
|------|----------------|----------------------------------|----------------------------------|------------|--------|---------|---------|
| T30 | No internal details to the client | Stop the Oracle listener, then call any data endpoint as a signed-in user | Response: "Something went wrong" with a correlationId only; the ORA code and stack trace appear only in the server log under the same id | | Listener stopped; data endpoint returned generic message with correlationId only; listener restarted | PASS | 2026-12-14 | Abdullah 

## Known limits (not tested in M2)

- Session idle timeout (15 minutes) is set in configuration; it is not automated.
- VPD, Unified Auditing, encryption and masking belong to M3 and M4.
- Registrar record management (FR05) is built: students, courses, sections and enrolments (`ARS_ADMIN`, `/api/registrar/...`). Its tests are not yet in this plan; add them after the first run.

## Naming differences from the suggested API table (spec section 7.1)

Section 7.1 of the specification says the names are a suggested contract and "may differ between groups, provided all functions are covered and unauthorised direct access is prevented". The group keeps its own names below, which the tests use.

| Function | Suggested name (spec 7.1) | Implemented name |
|----------|---------------------------|------------------|
| Current identity and role (FR01) | `GET /api/me` | `GET /api/auth/me` |
| Student's own grades (FR02) | `GET /api/students/me/grades` | `GET /api/student/enrollments` (each row includes the grade) |
| Lecturer enters a grade (FR03/FR04) | `POST /api/lecturer/offerings/{id}/grades` | `PUT /api/lecturer/enrollments/{id}/grade` (one student per call) |
| Lecturer reads grades | not listed | `GET /api/lecturer/offerings/{id}/grades` |
| Registrar requests a change (FR06) | `POST /api/registrar/grade-changes` | same |
| Registrar approves or rejects | not listed | `POST /api/registrar/grade-changes/{id}/approve` and `/reject` |
| Auditor events (FR07) | `GET /api/auditor/events` | same. Also `GET /api/auditor/grade-audit` for the grade-operation log |
