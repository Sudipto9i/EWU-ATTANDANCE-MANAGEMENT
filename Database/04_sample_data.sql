-- =====================================================================
-- EWU Attendance Management : big realistic dataset
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
--
-- WARNING: deletes ALL existing rows in every table and reloads them.
--
-- Result
--   8 departments, 3 semesters (sections run in Fall 2026)
--   40 faculty (5 per department)
--   40 courses (5 per department)
--   80 sections (each course has 1, 2 or 3 sections)
--   700 students (about 87 per department)
--   about 2,800 enrollments (30 to 40 students per section)
--   2,240 class sessions, Sunday to Thursday, 23-Aug-2026 to 26-Nov-2026
--   about 78,000 attendance rows with a realistic monthly trend
--   about 115 leave requests
--   Rooms: Main, FUB, AB-1, AB-2, AB-3 buildings
--
-- Needs the triggers from attendance_full_setup.sql and the ID triggers
-- from attendance_auto_ids.sql / attendance_fix_missing_tables.sql.
-- Errors on "alter trigger" or "drop sequence" lines can be ignored.
-- =====================================================================

-- ---------- PART 0: switch triggers off while loading ----------
alter trigger trg_session_weekday           disable;
alter trigger trg_session_create_attendance disable;
alter trigger trg_attendance_audit          disable;

-- ---------- PART 1: clean everything ----------
delete from attendance_audit;
delete from leave_request;
delete from attendance;
delete from class_session;
delete from enrollment;
delete from section;
delete from student;
delete from course;
delete from faculty;
delete from semester;
delete from department;

-- ---------- PART 2: departments ----------
insert into department(dept_id, dept_code, dept_name)
select level,
       decode(level,1,'CSE',2,'EEE',3,'BBA',4,'ENG',5,'LAW',6,'PHR',7,'ECO',8,'MAT'),
       decode(level,1,'Computer Science and Engineering',
                    2,'Electrical and Electronic Engineering',
                    3,'Business Administration',
                    4,'English',
                    5,'Law',
                    6,'Pharmacy',
                    7,'Economics',
                    8,'Mathematics')
from dual connect by level <= 8;

-- ---------- PART 3: semesters ----------
insert into semester(semester_id, term_name, start_date, end_date)
select 1, 'Spring 2026', date '2026-01-10', date '2026-05-15' from dual union all
select 2, 'Summer 2026', date '2026-05-25', date '2026-08-15' from dual union all
select 3, 'Fall 2026',   date '2026-08-23', date '2026-12-10' from dual;

-- ---------- PART 4: 40 faculty ----------
insert into faculty(faculty_id, dept_id, full_name, email, phone, designation)
select x.l,
       trunc((x.l-1)/5) + 1,
       f.nm || ' ' || s.nm,
       'faculty' || x.l || '@ewu.edu',
       1700000000 + x.l,
       decode(mod(x.l,4), 0,'Professor', 1,'Associate Professor', 2,'Assistant Professor', 'Lecturer')
from (select level l from dual connect by level <= 40) x
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list('Dr. Abdul','Dr. Nusrat','Md. Rafiq','Farhana',
                                      'Dr. Tanvir','Sabrina','Md. Habib','Dr. Shirin'))) f
  on f.r = mod(x.l-1,8) + 1
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list('Karim','Jahan','Islam','Akter','Ahmed'))) s
  on s.r = trunc((x.l-1)/8) + 1;

-- ---------- PART 5: 40 courses (5 per department) ----------
insert into course(course_id, dept_id, course_code, course_name, credit)
select x.l,
       trunc((x.l-1)/5) + 1,
       decode(trunc((x.l-1)/5)+1, 1,'CSE',2,'EEE',3,'BBA',4,'ENG',5,'LAW',6,'PHR',7,'ECO','MAT')
         || (100 + mod(x.l-1,5) + 1),
       n.nm,
       3
from (select level l from dual connect by level <= 40) x
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list(
        'Programming Fundamentals','Data Structures','Database Systems','Operating Systems','Computer Networks',
        'Circuit Analysis','Digital Electronics','Signals and Systems','Power Systems','Electromagnetics',
        'Principles of Management','Marketing Basics','Financial Accounting','Business Statistics','Organizational Behavior',
        'English Composition','British Literature','Linguistics','Business Communication','Creative Writing',
        'Constitutional Law','Contract Law','Legal Methods','Criminal Law','Property Law',
        'Pharmaceutical Chemistry','Pharmacology','Human Anatomy','Pharmaceutics','Clinical Pharmacy',
        'Microeconomics','Macroeconomics','Development Economics','Econometrics','Public Finance',
        'Calculus I','Linear Algebra','Differential Equations','Probability Theory','Discrete Mathematics'))) n
  on n.r = x.l;

-- ---------- PART 6: 700 students ----------
insert into student(student_id, dept_id, full_name, email, phone, batch, status)
select x.l,
       mod(x.l-1,8) + 1,
       f.nm || ' ' || s.nm,
       'student' || x.l || '@std.ewu.edu',
       1800000000 + x.l,
       2022 + mod(x.l,4),
       'Active'
from (select level l from dual connect by level <= 700) x
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list(
        'Rahim','Karim','Nusrat','Farhan','Sadia','Tanvir','Mim','Imran','Ayesha','Sakib',
        'Rafi','Tasnim','Shuvo','Mehjabin','Arif','Lamia','Nabil','Fariha','Siam','Tahmina'))) f
  on f.r = mod(x.l-1,20) + 1
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list(
        'Ahmed','Hossain','Islam','Rahman','Khan','Chowdhury','Siddique','Mia','Uddin','Akter',
        'Begum','Sarker','Das','Roy','Biswas','Mondal','Talukder','Sheikh','Miah','Haque',
        'Alam','Bhuiyan','Majumder','Kabir','Parvez','Sultana','Jahan','Khatun','Molla','Sikder',
        'Mahmud','Zaman','Hasan','Noor','Reza'))) s
  on s.r = trunc((x.l-1)/20) + 1;

-- ---------- PART 7: 80 sections (1 to 3 per course), rooms in EWU buildings ----------
insert into section(section_id, course_id, faculty_id, semester_id, section_no, room, day_time, max_capacity)
select v.sid,
       v.course_id,
       5 * (v.dept_id - 1) + 1 + mod(v.sid, 5),
       3,
       v.k,
       decode(mod(v.sid,5), 0,'Main ', 1,'FUB ', 2,'AB-1 ', 3,'AB-2 ', 'AB-3 ')
         || (100 * (1 + mod(v.sid,6)) + 1 + mod(v.sid*7, 20)),
       decode(mod(v.sid,3), 0,'Sun/Tue ', 1,'Mon/Wed ', 'Tue/Thu ')
         || decode(mod(v.sid,5), 0,'08:30', 1,'10:00', 2,'11:30', 3,'13:00', '14:30'),
       40
from (
  select row_number() over (order by c.course_id, k.k) as sid,
         c.course_id, c.dept_id, k.k
  from course c
  join (select level k from dual connect by level <= 3) k
    on k.k <= 1 + mod(c.course_id, 3)
) v;

-- ---------- PART 8: enrollments: students take courses of their own department ----------
insert into enrollment(enrollment_id, student_id, section_id, enroll_date, status)
select row_number() over (order by s.section_id, n.j),
       c.dept_id + 8 * mod(s.section_no * 37 + c.course_id * 11 + n.j - 1, 87),
       s.section_id,
       date '2026-08-10' + mod(n.j, 7),
       'Active'
from section s
join course c on c.course_id = s.course_id
join (select level j from dual connect by level <= 40) n
  on n.j <= 30 + mod(s.section_id * 7, 11);

-- ---------- PART 9: class sessions, Sunday to Thursday, 14 weeks ----------
-- 80 sections x 14 weeks x 2 days = 2,240 sessions, first week starts Sunday 23-Aug-2026.
-- To make the dataset smaller, change "level <= 14" to "level <= 10".
insert into class_session(session_id, section_id, session_date, topic, session_type)
select (s.section_id - 1) * 28 + w.w * 2 + d.d,
       s.section_id,
       date '2026-08-23' + w.w * 7
         + decode(mod(s.section_id,3), 0, decode(d.d,1,0,2),
                                       1, decode(d.d,1,1,3),
                                          decode(d.d,1,2,4)),
       'Class ' || (w.w * 2 + d.d),
       case when mod(w.w * 2 + d.d, 7) = 0 then 'Lab' else 'Lecture' end
from section s,
     (select level - 1 as w from dual connect by level <= 14) w,
     (select level as d from dual connect by level <= 2) d;

-- ---------- PART 10: attendance with a realistic trend ----------
-- Attendance falls slowly during the semester, dips in weeks 7 and 8 (midterms)
-- and in the last week. Sunday is a little better, Thursday a little worse.
-- Every section has its own level, and about 1 in 7 students is often absent.
insert into attendance(attendance_id, session_id, enrollment_id, marked_by, status, remarks, marked_at)
select row_number() over (order by x.session_id, x.enrollment_id),
       x.session_id,
       x.enrollment_id,
       x.faculty_id,
       case when x.r < x.t - 8 then 'Present'
            when x.r < x.t     then 'Late'
            when x.r < 97      then 'Absent'
            when x.r < 100     then 'Excused'
            else 'Absent' end,
       null,
       x.session_date + 10/24
from (
  select cs.session_id, cs.session_date, e.enrollment_id, s.faculty_id,
         ora_hash(e.enrollment_id * 10000 + cs.session_id, 99)
           + case when mod(e.student_id, 7) = 0 then 25 else 0 end as r,
         94
           - 1.6 * floor((cs.session_date - date '2026-08-23') / 7)
           - case when floor((cs.session_date - date '2026-08-23') / 7) in (6, 7) then 6 else 0 end
           - case when floor((cs.session_date - date '2026-08-23') / 7) = 13 then 4 else 0 end
           + decode(to_char(cs.session_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH'), 'THU', -5, 'SUN', 2, 0)
           + mod(s.section_id * 7, 13) - 6 as t
  from class_session cs
  join section s    on s.section_id = cs.section_id
  join enrollment e on e.section_id = cs.section_id
) x;

-- ---------- PART 11: leave requests (taken from absences) ----------
insert into leave_request(leave_id, enrollment_id, session_id, reviewed_by, reason, status)
select rn / 100,
       enrollment_id,
       session_id,
       case when mod(rn / 100, 3) = 1 then null else marked_by end,
       decode(mod(rn / 100, 4), 0,'Medical leave', 1,'Family emergency', 2,'Fever and rest advised', 'Personal reason'),
       decode(mod(rn / 100, 3), 1,'Pending', 2,'Approved', 'Rejected')
from (select enrollment_id, session_id, marked_by,
             row_number() over (order by attendance_id) as rn
      from attendance
      where status = 'Absent')
where mod(rn, 100) = 0;

commit;

-- ---------- PART 12: switch triggers back on ----------
alter trigger trg_session_weekday           enable;
alter trigger trg_session_create_attendance enable;
alter trigger trg_attendance_audit          enable;

-- ---------- PART 13: automatic ID counters start after the loaded data ----------
drop sequence department_seq;
drop sequence semester_seq;
drop sequence faculty_seq;
drop sequence course_seq;
drop sequence student_seq;
drop sequence section_seq;
drop sequence enrollment_seq;
drop sequence class_session_seq;
drop sequence attendance_seq;
drop sequence attendance_audit_seq;
drop sequence leave_request_seq;

create sequence department_seq       start with 1000;
create sequence semester_seq         start with 1000;
create sequence faculty_seq          start with 1000;
create sequence course_seq           start with 1000;
create sequence student_seq          start with 10000;
create sequence section_seq          start with 1000;
create sequence enrollment_seq       start with 100000;
create sequence class_session_seq    start with 100000;
create sequence attendance_seq       start with 1000000;
create sequence attendance_audit_seq start with 1;
create sequence leave_request_seq    start with 1000;
