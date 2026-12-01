# Admin Module — Feature List

## Dashboard
- Institution overview: students, mentors, batches, courses, today's attendance
- Assignment submission rate & grading rate
- Student-growth chart (6 months) and attendance trend (14 days)
- Recent activity feed, upcoming announcements, upcoming assignments
- Quick actions: add student, create batch, new course, export ledger

## Students
- List with search, status/batch/gender filters and pagination
- Create, view, edit, delete
- Activate / suspend / deactivate
- Assign or unassign batch
- Reset password
- Upload profile picture
- Attendance %, progress and next-action indicators

## Mentors
- List with search and pagination
- Create, view, edit, delete
- Reset password
- Upload profile picture
- Performance stats: batches, students, assignments, grading, average marks

## Batches
- List with search/status filters and pagination
- Create, view, edit, delete
- Assign / remove students
- Mentor and course assignment
- Capacity management
- Class schedule: days and time
- Batch detail with enrolled students

## Courses
- Course list, create, edit, delete, view
- Modules: create, edit, delete, ordering
- Lessons: create, edit, delete, ordering, publish toggle
- Lesson file / video upload

## Attendance
- Today's attendance summary
- Batch + date attendance view
- Mark / update attendance (PRESENT, ABSENT, LATE, LEAVE)
- Per-student attendance history with month filter
- Automatic absent/late notifications

## Assignments
- List with search and pagination
- Create, view, edit, delete
- Batch, course, mentor, marks, due date and attachment
- Late-submission allowance and publish status
- Automatic notifications to batch students

## Announcements
- List with pagination
- Create, edit, delete
- Target: everyone / batch / individual student
- Scheduled publishing
- Automatic notifications

## Reports
- Attendance report (date/batch filters)
- Student performance report
- Assignment report
- Batch report
- Mentor report
- Export to CSV, Excel and PDF

## Settings
- Institute name and address
- Academic year and semester
- Holidays
- Theme

## Activity Logs
- Paginated audit trail of all actions
- Search by activity, type or user
- Actor, IP and timestamp

## Fees
- Set a student's total fee at joining or later
- Record payments (cash, UPI, card, bank transfer, cheque, other) with reference, note and date
- View total paid, remaining balance and status (paid / partial / unpaid)
- Institution-wide fee overview: total agreed, collected, outstanding, paid/partial/unpaid counts
- Searchable, filterable fee list with pagination
- Payment history per student
- Automatic student notification and audit log on fee changes and payments

## Module Access Control
- View every module a student is enrolled in with its effective access state
- Grant or deny individual modules for a student (overrides fee rule)
- Bulk-save module access changes
- Reset a module back to the fee-based default
- Students always see module titles; lesson content, videos and attachments are locked until fees are clear or access is granted
- Fee-based unlock: full payment unlocks every module automatically

## Lesson Videos (Google Drive)
- Admin pastes a Google Drive share link; backend converts it to an embedded preview URL
- YouTube links are converted to embed URLs; other URLs are passed through
- Embedded player in the React student course detail (iframe for Drive/YouTube)
- Locked lessons hide their video URL, description and attachments

## Access & Platforms
- Admin-only role guard on every API route and UI page
- React web admin console (fees, module access, Drive video player)
- Flutter mobile/web admin: dashboard, students, mentors, batches, fees, module access
- Profile and password management
