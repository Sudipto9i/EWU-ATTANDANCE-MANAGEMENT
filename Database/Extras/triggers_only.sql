-- =====================================================================
-- EWU Attendance Management : triggers
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
-- =====================================================================

-- ---------- PART 1: automatic IDs (needed so triggers can insert rows) ----------
-- Starts the counter after the highest existing ID. If a line errors
-- because the table already generates its own IDs, ignore that line.

-- ---------- PART 2: new class session -> attendance rows for every enrolled student ----------
-- Default status is 'Present'. Change it to 'Absent' (or another allowed word) if you prefer.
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

-- ---------- PART 3: every status change is written to Attendance_Audit ----------
create or replace trigger trg_attendance_audit
after update of status on attendance
for each row
when (nvl(old.status,'x') <> nvl(new.status,'x'))
begin
  insert into attendance_audit(attendance_id, old_status, new_status, changed_by, changed_at)
  values(:old.attendance_id, :old.status, :new.status, nvl(v('APP_USER'), user), sysdate);
end;
/
