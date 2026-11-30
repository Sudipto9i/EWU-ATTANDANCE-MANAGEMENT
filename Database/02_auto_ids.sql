-- =====================================================================
-- EWU Attendance Management : automatic IDs (sequence + trigger)
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
--
-- Each table gets a sequence and a small trigger that fills the ID
-- when it is empty. Sequences start high so they never clash with
-- the rows already in your tables. Safe to run again: lines that fail
-- with "name is already used" can be ignored.
-- =====================================================================

-- ---------- Sequences ----------
create sequence department_seq     start with 1000;
create sequence semester_seq       start with 1000;
create sequence faculty_seq        start with 1000;
create sequence course_seq         start with 1000;
create sequence student_seq        start with 1000;
create sequence section_seq        start with 1000;
create sequence enrollment_seq     start with 1000;
create sequence class_session_seq  start with 1000;
create sequence attendance_seq     start with 100000;
create sequence attendance_audit_seq start with 1;
create sequence leave_request_seq  start with 1000;

-- ---------- Triggers ----------
create or replace trigger department_bi
before insert on department
for each row
when (new.dept_id is null)
begin
  :new.dept_id := department_seq.nextval;
end;
/

create or replace trigger semester_bi
before insert on semester
for each row
when (new.semester_id is null)
begin
  :new.semester_id := semester_seq.nextval;
end;
/

create or replace trigger faculty_bi
before insert on faculty
for each row
when (new.faculty_id is null)
begin
  :new.faculty_id := faculty_seq.nextval;
end;
/

create or replace trigger course_bi
before insert on course
for each row
when (new.course_id is null)
begin
  :new.course_id := course_seq.nextval;
end;
/

create or replace trigger student_bi
before insert on student
for each row
when (new.student_id is null)
begin
  :new.student_id := student_seq.nextval;
end;
/

create or replace trigger section_bi
before insert on section
for each row
when (new.section_id is null)
begin
  :new.section_id := section_seq.nextval;
end;
/

create or replace trigger enrollment_bi
before insert on enrollment
for each row
when (new.enrollment_id is null)
begin
  :new.enrollment_id := enrollment_seq.nextval;
end;
/

create or replace trigger class_session_bi
before insert on class_session
for each row
when (new.session_id is null)
begin
  :new.session_id := class_session_seq.nextval;
end;
/

create or replace trigger attendance_bi
before insert on attendance
for each row
when (new.attendance_id is null)
begin
  :new.attendance_id := attendance_seq.nextval;
end;
/

create or replace trigger attendance_audit_bi
before insert on attendance_audit
for each row
when (new.audit_id is null)
begin
  :new.audit_id := attendance_audit_seq.nextval;
end;
/

create or replace trigger leave_request_bi
before insert on leave_request
for each row
when (new.leave_id is null)
begin
  :new.leave_id := leave_request_seq.nextval;
end;
/
