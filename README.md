# EWU Attendance Management System

An Oracle APEX web application for taking and tracking class attendance
at a university.

## Features
- Faculty picks a section and a class day, then marks every student
- Classes only on Sunday to Thursday (enforced by a database trigger)
- Attendance report that flags students under 75%
- Leave request workflow (Pending, Approved, Rejected)
- Audit log of every attendance change
- Dashboard with charts and a monthly trend

## Built with
Oracle APEX 26.2, Oracle SQL, PL/SQL triggers

## Data
700 students, 40 faculty, 40 courses, 80 sections,
2,240 class sessions and about 78,000 attendance records.

## How to run it
1. Create a workspace at apex.oracle.com
2. Run `database/database_schema.sql` in SQL Workshop > SQL Scripts
3. Run `database/attendance_big_dataset.sql` to load the sample data
4. Import `app/ewu_attendance_app.sql` in App Builder > Import

## Author
Sudipto Balo , 2024-3-60-267
