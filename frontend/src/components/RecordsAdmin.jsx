import { useEffect, useState } from 'react';
import { api } from '../api.js';

// FR05: registrar creates and edits students, courses, sections and enrolments.
// The server validates every field and refuses duplicates, so the form only
// checks that nothing is empty. Edit mode locks the fields the server does not allow to change.

const emptyStudent = { fullName: '', nationalId: '', dob: '', major: '', admissionYear: '' };
const emptyCourse = { code: '', title: '', creditHours: '' };
const emptySection = { courseId: '', lecturerId: '', term: '', sectionNo: '', capacity: '40' };
const emptyEnroll = { studentId: '', offeringId: '' };

function num(value) {
  return value === '' || value === null || value === undefined ? null : Number(value);
}

export default function RecordsAdmin() {
  const [students, setStudents] = useState([]);
  const [courses, setCourses] = useState([]);
  const [lecturers, setLecturers] = useState([]);
  const [offerings, setOfferings] = useState([]);

  const [studentForm, setStudentForm] = useState(emptyStudent);
  const [editingStudent, setEditingStudent] = useState(null);
  const [courseForm, setCourseForm] = useState(emptyCourse);
  const [editingCourse, setEditingCourse] = useState(null);
  const [sectionForm, setSectionForm] = useState(emptySection);
  const [enrollForm, setEnrollForm] = useState(emptyEnroll);

  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    loadAll();
  }, []);

  async function loadAll() {
    try {
      const [s, c, l, o] = await Promise.all([
        api.students(), api.courses(), api.lecturers(), api.registrarOfferings(),
      ]);
      setStudents(s);
      setCourses(c);
      setLecturers(l);
      setOfferings(o);
    } catch (e) {
      setError(e.message);
    }
  }

  // Runs one change, shows the result, then reloads the lists.
  async function run(action, okMessage) {
    setError('');
    setNotice('');
    try {
      await action();
      setNotice(okMessage);
      await loadAll();
      return true;
    } catch (e) {
      setError(e.message);
      return false;
    }
  }

  async function saveStudent(event) {
    event.preventDefault();
    if (editingStudent !== null) {
      const ok = await run(
        () => api.updateStudent(editingStudent, { fullName: studentForm.fullName, major: studentForm.major }),
        'Student updated',
      );
      if (ok) {
        setEditingStudent(null);
        setStudentForm(emptyStudent);
      }
      return;
    }
    const ok = await run(
      () => api.addStudent({
        fullName: studentForm.fullName,
        nationalId: studentForm.nationalId,
        dob: studentForm.dob,
        major: studentForm.major,
        admissionYear: num(studentForm.admissionYear),
      }),
      'Student added',
    );
    if (ok) setStudentForm(emptyStudent);
  }

  function editStudent(row) {
    setEditingStudent(row.student_id);
    setStudentForm({
      fullName: row.full_name,
      nationalId: row.national_id,
      dob: row.dob,
      major: row.major,
      admissionYear: String(row.admission_year),
    });
  }

  async function removeStudent(row) {
    if (!window.confirm(`Delete ${row.full_name}? This is refused if the student has enrolments.`)) return;
    await run(() => api.deleteStudent(row.student_id), 'Student deleted');
  }

  async function saveCourse(event) {
    event.preventDefault();
    if (editingCourse !== null) {
      const ok = await run(
        () => api.updateCourse(editingCourse, { title: courseForm.title, creditHours: num(courseForm.creditHours) }),
        'Course updated',
      );
      if (ok) {
        setEditingCourse(null);
        setCourseForm(emptyCourse);
      }
      return;
    }
    const ok = await run(
      () => api.addCourse({
        code: courseForm.code,
        title: courseForm.title,
        creditHours: num(courseForm.creditHours),
      }),
      'Course added',
    );
    if (ok) setCourseForm(emptyCourse);
  }

  function editCourse(row) {
    setEditingCourse(row.course_id);
    setCourseForm({
      code: row.code,
      title: row.title,
      creditHours: String(row.credit_hours),
    });
  }

  async function saveSection(event) {
    event.preventDefault();
    const ok = await run(
      () => api.addOffering({
        courseId: num(sectionForm.courseId),
        lecturerId: num(sectionForm.lecturerId),
        term: sectionForm.term,
        sectionNo: num(sectionForm.sectionNo),
        capacity: num(sectionForm.capacity),
      }),
      'Section created',
    );
    if (ok) setSectionForm(emptySection);
  }

  async function enroll(event) {
    event.preventDefault();
    const ok = await run(
      () => api.enrollStudent({
        studentId: num(enrollForm.studentId),
        offeringId: num(enrollForm.offeringId),
      }),
      'Student enrolled',
    );
    if (ok) setEnrollForm(emptyEnroll);
  }

  const lockedStudentFields = editingStudent !== null;
  const lockedCourseFields = editingCourse !== null;

  return (
    <>
      {error && <p className="error" role="alert">{error}</p>}
      {notice && <p className="notice" role="status">{notice}</p>}

      <section className="card">
        <h2>Students</h2>
        <form className="inline-form" onSubmit={saveStudent}>
          <input placeholder="Full name" value={studentForm.fullName}
            onChange={(e) => setStudentForm({ ...studentForm, fullName: e.target.value })} />
          <input placeholder="National ID (10 digits)" value={studentForm.nationalId} disabled={lockedStudentFields}
            onChange={(e) => setStudentForm({ ...studentForm, nationalId: e.target.value })} />
          <input type="date" value={studentForm.dob} disabled={lockedStudentFields}
            onChange={(e) => setStudentForm({ ...studentForm, dob: e.target.value })} />
          <input placeholder="Major" value={studentForm.major}
            onChange={(e) => setStudentForm({ ...studentForm, major: e.target.value })} />
          <input className="grade-input" type="number" placeholder="Year" value={studentForm.admissionYear}
            disabled={lockedStudentFields}
            onChange={(e) => setStudentForm({ ...studentForm, admissionYear: e.target.value })} />
          <button className="small" type="submit">{lockedStudentFields ? 'Save changes' : 'Add student'}</button>
          {lockedStudentFields && (
            <button className="small secondary" type="button"
              onClick={() => { setEditingStudent(null); setStudentForm(emptyStudent); }}>Cancel</button>
          )}
        </form>
        <div className="table-wrap">
          <table>
            <thead>
              <tr><th>ID</th><th>Name</th><th>National ID</th><th>Major</th><th>Year</th><th></th></tr>
            </thead>
            <tbody>
              {students.map((s) => (
                <tr key={s.student_id}>
                  <td>{s.student_id}</td>
                  <td>{s.full_name}</td>
                  <td>{s.national_id}</td>
                  <td>{s.major}</td>
                  <td>{s.admission_year}</td>
                  <td className="actions">
                    <button className="small secondary" onClick={() => editStudent(s)}>Edit</button>
                    <button className="small secondary" onClick={() => removeStudent(s)}>Delete</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="card">
        <h2>Courses</h2>
        <form className="inline-form" onSubmit={saveCourse}>
          <input placeholder="Code (e.g. CSC104)" value={courseForm.code} disabled={lockedCourseFields}
            onChange={(e) => setCourseForm({ ...courseForm, code: e.target.value })} />
          <input placeholder="Title" value={courseForm.title}
            onChange={(e) => setCourseForm({ ...courseForm, title: e.target.value })} />
          <input className="grade-input" type="number" min="1" max="4" placeholder="Hours"
            value={courseForm.creditHours}
            onChange={(e) => setCourseForm({ ...courseForm, creditHours: e.target.value })} />
          <button className="small" type="submit">{lockedCourseFields ? 'Save changes' : 'Add course'}</button>
          {lockedCourseFields && (
            <button className="small secondary" type="button"
              onClick={() => { setEditingCourse(null); setCourseForm(emptyCourse); }}>Cancel</button>
          )}
        </form>
        <div className="table-wrap">
          <table>
            <thead>
              <tr><th>ID</th><th>Code</th><th>Title</th><th>Hours</th><th></th></tr>
            </thead>
            <tbody>
              {courses.map((c) => (
                <tr key={c.course_id}>
                  <td>{c.course_id}</td>
                  <td>{c.code}</td>
                  <td>{c.title}</td>
                  <td>{c.credit_hours}</td>
                  <td className="actions">
                    <button className="small secondary" onClick={() => editCourse(c)}>Edit</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="card">
        <h2>New section</h2>
        <form className="inline-form" onSubmit={saveSection}>
          <select value={sectionForm.courseId}
            onChange={(e) => setSectionForm({ ...sectionForm, courseId: e.target.value })}>
            <option value="">Course</option>
            {courses.map((c) => <option key={c.course_id} value={c.course_id}>{c.code} {c.title}</option>)}
          </select>
          <select value={sectionForm.lecturerId}
            onChange={(e) => setSectionForm({ ...sectionForm, lecturerId: e.target.value })}>
            <option value="">Lecturer</option>
            {lecturers.map((l) => <option key={l.lecturer_id} value={l.lecturer_id}>{l.full_name}</option>)}
          </select>
          <input placeholder="Term (2026-1)" value={sectionForm.term}
            onChange={(e) => setSectionForm({ ...sectionForm, term: e.target.value })} />
          <input className="grade-input" type="number" placeholder="Section" value={sectionForm.sectionNo}
            onChange={(e) => setSectionForm({ ...sectionForm, sectionNo: e.target.value })} />
          <input className="grade-input" type="number" placeholder="Capacity" value={sectionForm.capacity}
            onChange={(e) => setSectionForm({ ...sectionForm, capacity: e.target.value })} />
          <button className="small" type="submit">Create section</button>
        </form>
      </section>

      <section className="card">
        <h2>Enrol a student</h2>
        <form className="inline-form" onSubmit={enroll}>
          <select value={enrollForm.studentId}
            onChange={(e) => setEnrollForm({ ...enrollForm, studentId: e.target.value })}>
            <option value="">Student</option>
            {students.map((s) => <option key={s.student_id} value={s.student_id}>{s.full_name}</option>)}
          </select>
          <select value={enrollForm.offeringId}
            onChange={(e) => setEnrollForm({ ...enrollForm, offeringId: e.target.value })}>
            <option value="">Section</option>
            {offerings.map((o) => (
              <option key={o.offering_id} value={o.offering_id}>
                {o.code} sec {o.section_no} {o.term} ({o.status})
              </option>
            ))}
          </select>
          <button className="small" type="submit">Enrol</button>
        </form>
      </section>
    </>
  );
}
