-- =====================================================================
-- EWU Attendance Management : full setup
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
--
-- What it does
--   1. Makes IDs automatic (so triggers and forms can insert rows)
--   2. Creates 3 triggers:
--        - new class session  -> attendance rows for ALL enrolled students
--        - session date       -> only Sunday to Thursday allowed
--        - status change      -> written to Attendance_Audit
--   3. Reloads students, enrollments, sessions and attendance:
--        200 students, 15 sections with 30 to 40 students each,
--        24 sessions per section (Sun-Thu pattern over 12 weeks),
--        about 12,000 attendance rows
--   Keeps: departments, semesters, faculty, courses, sections.
--   Errors on the "alter table ... identity" lines can be ignored.
-- =====================================================================

-- ---------- PART 1: automatic IDs ----------

-- ---------- PART 2: triggers ----------
create or replace trigger trg_session_weekday
before insert or update of session_date on class_session
for each row
begin
  if to_char(:new.session_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') in ('FRI','SAT') then
    raise_application_error(-20001, 'Classes run Sunday to Thursday only. Please pick a date from Sunday to Thursday.');
  end if;
end;
/

create or replace trigger trg_session_create_attendance
after insert on class_session
for each row
begin
  insert into attendance(session_id, enrollment_id, marked_by, status, marked_at)
  select :new.session_id,
         e.enrollment_id,
         s.faculty_id,
         'Present',
         sysdate
  from enrollment e
  join section s on s.section_id = e.section_id
  where e.section_id = :new.section_id;
end;
/

create or replace trigger trg_attendance_audit
after update of status on attendance
for each row
when (nvl(old.status,'x') <> nvl(new.status,'x'))
begin
  insert into attendance_audit(attendance_id, old_status, new_status, changed_by, changed_at)
  values(:old.attendance_id, :old.status, :new.status, nvl(v('APP_USER'), user), sysdate);
end;
/

-- ---------- PART 3: switch triggers off while loading data ----------
alter trigger trg_session_weekday           disable;
alter trigger trg_session_create_attendance disable;
alter trigger trg_attendance_audit          disable;

-- ---------- PART 4: clean old transaction data ----------
delete from attendance_audit;
delete from leave_request;
delete from attendance;
delete from class_session;
delete from enrollment;
delete from student;

-- ---------- PART 5: sections get a Sunday-Thursday timetable ----------
update section
set day_time     = decode(mod(section_id,3), 0,'Sun/Tue 10:00', 1,'Mon/Wed 11:30', 'Tue/Thu 09:00'),
    max_capacity = 40;

-- ---------- PART 6: 200 students ----------
insert into student(student_id, dept_id, full_name, email, phone, batch, status)
select x.l,
       mod(x.l-1,5)+1,
       f.nm || ' ' || s.nm,
       'student' || x.l || '@std.ewu.edu',
       1800000000 + x.l,
       2021 + mod(x.l,4),
       'Active'
from (select level l from dual connect by level <= 200) x
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list('Rahim','Karim','Nusrat','Farhan','Sadia',
                                      'Tanvir','Mim','Imran','Ayesha','Sakib'))) f
  on f.r = mod(x.l-1,10)+1
join (select rownum r, column_value nm
      from table(sys.odcivarchar2list('Ahmed','Hossain','Islam','Rahman','Khan',
                                      'Chowdhury','Siddique','Mia','Uddin','Akter',
                                      'Begum','Sarker','Das','Roy','Biswas',
                                      'Mondal','Talukder','Sheikh','Miah','Haque'))) s
  on s.r = trunc((x.l-1)/10)+1;

-- ---------- PART 7: 30 to 40 students in every section ----------
insert into enrollment(enrollment_id, student_id, section_id, enroll_date, status)
select row_number() over (order by a.s, b.j),
       mod((a.s-1)*13 + b.j - 1, 200) + 1,
       a.s,
       date '2026-07-05' + mod(b.j,10),
       'Active'
from (select level s from dual connect by level <= 15) a
join (select level j from dual connect by level <= 40) b
  on b.j <= 30 + mod(a.s*3, 11);

-- ---------- PART 8: class sessions, Sunday to Thursday ----------
-- 15 sections x 12 weeks x 2 days = 360 sessions, starting Sunday 06-Sep-2026
insert into class_session(session_id, section_id, session_date, topic, session_type)
select (a.s-1)*24 + (b.w-1)*2 + c.d,
       a.s,
       date '2026-09-06' + (b.w-1)*7
         + decode(mod(a.s,3), 0, decode(c.d,1,0,2),
                              1, decode(c.d,1,1,3),
                                 decode(c.d,1,2,4)),
       'Class ' || ((b.w-1)*2 + c.d),
       case when mod((b.w-1)*2 + c.d, 6) = 0 then 'Lab' else 'Lecture' end
from (select level s from dual connect by level <= 15) a,
     (select level w from dual connect by level <= 12) b,
     (select level d from dual connect by level <= 2)  c;

-- ---------- PART 9: attendance for every student in every session ----------
insert into attendance(attendance_id, session_id, enrollment_id, marked_by, status, remarks, marked_at)
select row_number() over (order by x.session_id, x.enrollment_id),
       x.session_id,
       x.enrollment_id,
       x.faculty_id,
       case when x.r < 14 then 'Present'
            when x.r < 16 then 'Late'
            when x.r = 19 then 'Excused'
            else 'Absent' end,
       null,
       x.session_date + 10/24
from (
  select cs.session_id, cs.session_date, e.enrollment_id, s.faculty_id,
         ora_hash(e.enrollment_id*1000 + cs.session_id, 19)
           + case when mod(e.student_id,7) = 0 then 6 else 0 end as r
  from class_session cs
  join enrollment e on e.section_id = cs.section_id
  join section s    on s.section_id = cs.section_id
) x;

-- ---------- PART 10: leave requests ----------
insert into leave_request(leave_id, enrollment_id, session_id, reviewed_by, reason, status)
select rn/100,
       enrollment_id,
       session_id,
       case when mod(rn/100,3) = 1 then null else marked_by end,
       decode(mod(rn/100,4),0,'Medical leave',1,'Family emergency',2,'Fever and rest advised','Personal reason'),
       decode(mod(rn/100,3),1,'Pending',2,'Approved','Rejected')
from (select enrollment_id, session_id, marked_by,
             row_number() over (order by attendance_id) rn
      from attendance
      where status = 'Absent')
where mod(rn,100) = 0;

commit;

-- ---------- PART 11: switch triggers back on ----------
alter trigger trg_session_weekday           enable;
alter trigger trg_session_create_attendance enable;
alter trigger trg_attendance_audit          enable;

-- ---------- PART 12: move ID counters past the loaded data ----------
