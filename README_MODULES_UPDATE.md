# EMS - Attendance, Payroll, Work & HR Modules Update

This archive is a merged Flutter + Node.js + PostgreSQL project based on the uploaded
`ems_full_project_with_hr_updates(2).zip`.

## Project layout
- `frontend/`: Flutter Android + Web app (Riverpod + Dio)
- `backend/`: Express REST API
- `backend/schema.sql`: original schema plus HR and business-module tables

## Run backend
1. Create a PostgreSQL database named `ems`.
2. Copy `backend/.env.example` to `backend/.env`.
3. Set `DATABASE_URL`, `JWT_SECRET`, `ADMIN_EMAIL`, and `ADMIN_PASSWORD`.
4. In `backend/` run:
   ```bash
   npm install
   npm run setup
   npm run dev
   ```

## Run Flutter
From `frontend/`:
```bash
flutter pub get
flutter run -d chrome
```
For Android emulator:
```bash
flutter run -d emulator-5554
```
Android emulator API URL is `http://10.0.2.2:3000/api`. For a physical device,
change the API base URL in `lib/core/api.dart` to the development computer's LAN IP.
For Flutter Web, `localhost:3000` is used.

## New modules
B. Attendance & Leave: attendance records, check-in/out time fields, working-hours
calculation, leave requests and review status, shift schedules, holidays, overtime.
C. Payroll & Finance: monthly payroll, payslip records, loan/advance requests,
expenses and approval status. Net salary is calculated as basic + allowances - deductions.
D. Performance & Work: performance reviews, tasks, projects, training and announcements.
E. Reports & Additional: employee documents (metadata/reference fields), recruitment,
grievances, assets, feedback, in-app notifications, summary analytics and audit logs.

The Business Modules screen provides create/list/edit/delete screens for module records.
Employee accounts can submit their own attendance, leave, grievance and feedback records;
manager roles can manage records. New records and edits/deletes are written to audit logs.
Pending leave/expense/overtime/grievance submissions create in-app notifications for Admin/HR.

## Important scope notes
This is a working CRUD/MVP implementation, not a production HR/payroll product:
- Employee document entries currently store file name/URL metadata; binary file upload is not implemented.
- Payslips are stored as structured records; PDF rendering/download is not implemented.
- Notifications are in-app database notifications; mobile push delivery and birthday scheduler are not implemented.
- Payroll calculations cover net salary only; statutory tax/EPF/ESI rules are not included.
- Shift allocation and holiday calendar are stored as records; calendar UI and automated attendance rules are not included.
- Leave balances, EMI schedules and approval policy automation need company-specific rules before production use.
- Flutter build/runtime validation must be run in your local Android/Flutter environment.

Back up your existing database before running `npm run setup`. The SQL uses `IF NOT EXISTS`
and additive migrations where possible.
