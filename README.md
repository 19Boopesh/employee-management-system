# Mini Employee Management System

Flutter (Android + Web, Riverpod) → Node.js/Express REST API → PostgreSQL. JWT auth, Admin and Employee roles.

```
ems/
├── backend/
│   ├── schema.sql              # users, departments, employees
│   ├── scripts/setup.js        # creates tables + first admin
│   └── src/ app.js, db.js, sql.js, middleware/auth.js,
│        routes/{auth,dashboard,departments,employees}.js
└── frontend/
    ├── pubspec.yaml
    └── lib/ main.dart, core/{api,models,providers}.dart,
         screens/{login,home_shell,dashboard,employees,employee_form,departments,profile}_screen.dart
```

## 1. Database
```bash
createdb ems            # or create the "ems" database in pgAdmin
```

## 2. Backend
```bash
cd backend
cp .env.example .env    # edit DATABASE_URL, JWT_SECRET, ADMIN_EMAIL, ADMIN_PASSWORD
npm install
npm run setup           # creates tables and the admin account
npm run dev             # http://localhost:3000
```

## 3. Frontend
```bash
cd frontend
flutter create . --platforms=android,web --project-name employee_app
rm -f test/widget_test.dart
flutter pub get
flutter run -d chrome                 # web
flutter run -d <android-emulator-id>  # Android
```
Android only: in `android/app/src/main/AndroidManifest.xml` add
`android:usesCleartextTraffic="true"` to the `<application>` tag (the emulator reaches your API over http://10.0.2.2:3000).
For a physical phone, change `baseUrl` in `lib/core/api.dart` to your computer's LAN IP.

## 4. Use it
1. Sign in with the ADMIN_EMAIL / ADMIN_PASSWORD from `.env`.
2. Departments → add a department.
3. Employees → add an employee (this also creates their login).
4. Sign out and sign in as that employee to see the Employee view.

## API
| Method | Path | Access |
|---|---|---|
| POST | /api/auth/login | public |
| GET | /api/auth/me | any user |
| GET | /api/dashboard | admin |
| GET, POST, PUT, DELETE | /api/departments | read: any user, write: admin |
| GET | /api/employees?search=&department_id= | admin |
| GET | /api/employees/:id | admin, or the employee themselves |
| POST, PUT, DELETE | /api/employees | admin |
