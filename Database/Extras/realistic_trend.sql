-- =====================================================================
-- EWU Attendance Management : realistic attendance trend
-- Run in SQL Workshop > SQL Scripts (Create, paste, Run, Run Now)
--
-- Re-assigns Present / Late / Absent / Excused so that:
--   - attendance slowly drops during the semester (about 85% -> 70%)
--   - every 4th week has a dip (exam or holiday weeks)
--   - Sunday is a little better and Thursday a little worse
--   - some students are chronically absent
-- Safe to run more than once: the result is always the same.
-- The audit trigger is switched off during the update so that
-- Attendance_Audit does not fill with thousands of rows.
-- =====================================================================

alter trigger trg_attendance_audit disable;

merge into attendance a
using (
  select att.attendance_id,
         ora_hash(att.enrollment_id * 1000 + att.session_id, 99)
           + case when mod(e.student_id, 7) = 0 then 25 else 0 end as r,
         92
           - 2 * floor((cs.session_date - date '2026-09-06') / 7)
           - case when mod(floor((cs.session_date - date '2026-09-06') / 7), 4) = 3
                  then 5 else 0 end
           + decode(to_char(cs.session_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH'),
                    'THU', -5, 'SUN', 2, 0) as t
  from attendance att
  join class_session cs on cs.session_id    = att.session_id
  join enrollment e     on e.enrollment_id  = att.enrollment_id
) x
on (a.attendance_id = x.attendance_id)
when matched then update set
  a.status = case when x.r < x.t - 8 then 'Present'
                  when x.r < x.t     then 'Late'
                  when x.r < 97      then 'Absent'
                  when x.r < 100     then 'Excused'
                  else 'Absent' end;

commit;

alter trigger trg_attendance_audit enable;
