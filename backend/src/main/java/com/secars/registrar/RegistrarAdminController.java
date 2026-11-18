package com.secars.registrar;

import java.util.List;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.secars.db.ProcedureCalls;

/**
 * FR05 record management for the registrar. SecurityConfig limits /api/registrar/**
 * to ROLE_REGISTRAR; the ARS_ADMIN package re-checks the role and validates input.
 */
@RestController
@RequestMapping("/api/registrar")
public class RegistrarAdminController {

    public record StudentBody(String fullName, String nationalId, String dob,
                              String major, Integer admissionYear) {}

    public record StudentUpdate(String fullName, String major) {}

    public record CourseBody(String code, String title, Integer creditHours) {}

    public record CourseUpdate(String title, Integer creditHours) {}

    public record OfferingBody(Long courseId, Long lecturerId, String term,
                               Integer sectionNo, Integer capacity) {}

    public record EnrollBody(Long studentId, Long offeringId) {}

    private final ProcedureCalls db;

    public RegistrarAdminController(ProcedureCalls db) {
        this.db = db;
    }

    // ------------------------------------------------------------ students

    @GetMapping("/students")
    public List<Map<String, Object>> students(Authentication auth) {
        return db.query("ARS_ADMIN.LIST_STUDENTS", auth.getName());
    }

    @PostMapping("/students")
    public ResponseEntity<Void> addStudent(Authentication auth, @RequestBody StudentBody body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.ADD_STUDENT", auth.getName(), body.fullName(), body.nationalId(),
                body.dob(), body.major(), body.admissionYear());
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/students/{studentId}")
    public ResponseEntity<Void> updateStudent(Authentication auth, @PathVariable long studentId,
                                              @RequestBody StudentUpdate body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.UPDATE_STUDENT", auth.getName(), studentId, body.fullName(), body.major());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/students/{studentId}")
    public ResponseEntity<Void> deleteStudent(Authentication auth, @PathVariable long studentId) {
        db.exec("ARS_ADMIN.DELETE_STUDENT", auth.getName(), studentId);
        return ResponseEntity.noContent().build();
    }

    // ------------------------------------------------------------ courses

    @GetMapping("/courses")
    public List<Map<String, Object>> courses(Authentication auth) {
        return db.query("ARS_ADMIN.LIST_COURSES", auth.getName());
    }

    @PostMapping("/courses")
    public ResponseEntity<Void> addCourse(Authentication auth, @RequestBody CourseBody body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.ADD_COURSE", auth.getName(), body.code(), body.title(), body.creditHours());
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/courses/{courseId}")
    public ResponseEntity<Void> updateCourse(Authentication auth, @PathVariable long courseId,
                                             @RequestBody CourseUpdate body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.UPDATE_COURSE", auth.getName(), courseId, body.title(), body.creditHours());
        return ResponseEntity.noContent().build();
    }

    // ------------------------------------------------------------ lecturers

    @GetMapping("/lecturers")
    public List<Map<String, Object>> lecturers(Authentication auth) {
        return db.query("ARS_ADMIN.LIST_LECTURERS", auth.getName());
    }

    // ------------------------------------------------------------ sections and enrolments

    @PostMapping("/offerings")
    public ResponseEntity<Void> addOffering(Authentication auth, @RequestBody OfferingBody body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.ADD_OFFERING", auth.getName(), body.courseId(), body.lecturerId(),
                body.term(), body.sectionNo(), body.capacity());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/enrollments")
    public ResponseEntity<Void> enroll(Authentication auth, @RequestBody EnrollBody body) {
        if (body == null) {
            return ResponseEntity.badRequest().build();
        }
        db.exec("ARS_ADMIN.ENROLL_STUDENT", auth.getName(), body.studentId(), body.offeringId());
        return ResponseEntity.noContent().build();
    }
}
