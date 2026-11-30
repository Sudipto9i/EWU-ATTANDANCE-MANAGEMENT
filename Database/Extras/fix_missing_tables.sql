-- =====================================================================
-- EWU Attendance Management : recreate missing tables
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
--
-- Creates ATTENDANCE_AUDIT and LEAVE_REQUEST (if they were dropped),
-- their automatic-ID triggers, and the audit trigger.
-- If a table already exists, that line shows an error. Ignore it.
-- =====================================================================

-- ---------- Tables ----------
create table attendance_audit (
  audit_id       number         primary key,
  attendance_id  number         not null references attendance(attendance_id) on delete cascade,
  old_status     varchar2(20),
  new_status     varchar2(20),
  changed_by     varchar2(100),
  changed_at     date           default sysdate
);

create table leave_request (
  leave_id       number         primary key,
  enrollment_id  number         not null references enrollment(enrollment_id) on delete cascade,
  session_id     number         references class_session(session_id) on delete cascade,
  reviewed_by    number         references faculty(faculty_id) on delete set null,
  reason         varchar2(500),
  status         varchar2(20)   default 'Pending'
);

-- ---------- Automatic IDs ----------
create sequence attendance_audit_seq start with 1;
create sequence leave_request_seq    start with 1000;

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

-- ---------- Audit trigger: every status change is logged ----------
create or replace trigger trg_attendance_audit
after update of status on attendance
for each row
when (nvl(old.status,'x') <> nvl(new.status,'x'))
begin
  insert into attendance_audit(attendance_id, old_status, new_status, changed_by, changed_at)
  values(:old.attendance_id, :old.status, :new.status, nvl(v('APP_USER'), user), sysdate);
end;
/
