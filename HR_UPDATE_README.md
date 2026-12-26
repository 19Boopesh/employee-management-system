# EMS HR Management update

This package contains only the files changed/added for the HR modules.

## Apply the update

1. Stop the Node backend.
2. Copy the folders/files from this package into the matching locations in your existing `ems` project, replacing same-name files.
3. In `backend`, make sure `.env` still has your existing `DATABASE_URL` and `JWT_SECRET`.
4. Run the database setup/migration (it reads the updated `schema.sql`):
   ```bash
   npm run setup
   ```
   The SQL uses `IF NOT EXISTS` / additive `ALTER TABLE` statements so it extends the existing EMS database. Take a database backup first.
5. Start the backend:
   ```bash
   npm run dev
   ```
6. From `frontend`:
   ```bash
   flutter pub get
   flutter run -d chrome
   ```
   Or run on your Android emulator as you did previously.

## Files included

- `backend/schema.sql` — existing schema plus HR tables/columns and role update.
- `backend/src/app.js` — mounts the HR API.
- `backend/src/sql.js` — employee query includes employee code and designation.
- `backend/src/middleware/auth.js` — HR Manager access middleware.
- `backend/src/routes/hr.js` — designation, role, department-head, onboarding and offboarding APIs.
- `backend/src/routes/employees.js` — employee ID generation and designation assignment.
- `backend/src/routes/departments.js` — department head information.
- `frontend/lib/core/models.dart` — updated employee/department models.
- `frontend/lib/core/providers.dart` — designations provider.
- `frontend/lib/screens/home_shell.dart` — HR Management navigation.
- `frontend/lib/screens/hr_management_screen.dart` — four HR submodules.
- `frontend/lib/screens/departments_screen.dart` — department head assignment.
- `frontend/lib/screens/employee_form_screen.dart` — designation assignment.
- `frontend/lib/screens/profile_screen.dart` and `employees_screen.dart` — show employee code/status.

## Important scope notes

- Employee IDs are generated as `EMP-000001`, `EMP-000002`, etc.
- Admin and HR Manager can open the HR Management area. Admin can assign HR Manager, Team Leader or Employee roles. Team Leader and Employee do not receive admin/HR management access.
- Onboarding currently tracks document-submission status and joining formalities; actual document file upload/storage is not included.
- Offboarding tracks resignation reason, exit interview notes, clearance, certificate issuance and completion. Date fields are supported by the API; the current screen does not yet provide date pickers.
- This is a starter RBAC implementation, not a configurable permission matrix.
