CREATE TABLE IF NOT EXISTS users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  password_hash TEXT NOT NULL,
  role VARCHAR(30) NOT NULL CHECK (role IN ('admin', 'employee')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_key ON users (lower(email));

CREATE TABLE IF NOT EXISTS departments (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(255) NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS employees (
  id SERIAL PRIMARY KEY,
  user_id INT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50) NOT NULL,
  phone VARCHAR(20) NOT NULL DEFAULT '',
  job_title VARCHAR(100) NOT NULL DEFAULT '',
  salary NUMERIC(12,2) NOT NULL DEFAULT 0,
  hire_date DATE NOT NULL,
  department_id INT REFERENCES departments(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS employees_department_idx ON employees(department_id);


-- HR Management extensions (safe to run on an existing database)
ALTER TABLE users ALTER COLUMN role TYPE VARCHAR(30);
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check
  CHECK (role IN ('admin', 'hr_manager', 'team_leader', 'employee'));

ALTER TABLE employees ADD COLUMN IF NOT EXISTS employee_code VARCHAR(30);
ALTER TABLE employees ADD COLUMN IF NOT EXISTS employment_status VARCHAR(20) NOT NULL DEFAULT 'active'
  CHECK (employment_status IN ('active', 'resigned', 'terminated', 'inactive'));
ALTER TABLE employees ADD COLUMN IF NOT EXISTS designation_id INT;
ALTER TABLE employees ADD COLUMN IF NOT EXISTS personal_email VARCHAR(255) NOT NULL DEFAULT '';
CREATE UNIQUE INDEX IF NOT EXISTS employees_employee_code_key
  ON employees(employee_code) WHERE employee_code IS NOT NULL;

CREATE TABLE IF NOT EXISTS designations (
  id SERIAL PRIMARY KEY,
  title VARCHAR(100) NOT NULL UNIQUE,
  description TEXT NOT NULL DEFAULT '',
  salary_grade VARCHAR(50) NOT NULL DEFAULT '',
  min_salary NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (min_salary >= 0),
  max_salary NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (max_salary >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (max_salary = 0 OR max_salary >= min_salary)
);
DO $$ BEGIN
  ALTER TABLE employees ADD CONSTRAINT employees_designation_fk
    FOREIGN KEY (designation_id) REFERENCES designations(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

ALTER TABLE departments ADD COLUMN IF NOT EXISTS head_employee_id INT;
DO $$ BEGIN
  ALTER TABLE departments ADD CONSTRAINT departments_head_employee_fk
    FOREIGN KEY (head_employee_id) REFERENCES employees(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS onboarding (
  id SERIAL PRIMARY KEY,
  employee_id INT NOT NULL UNIQUE REFERENCES employees(id) ON DELETE CASCADE,
  documents_submitted BOOLEAN NOT NULL DEFAULT false,
  joining_formalities BOOLEAN NOT NULL DEFAULT false,
  checklist JSONB NOT NULL DEFAULT '[]'::jsonb,
  notes TEXT NOT NULL DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'in_progress', 'completed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS offboarding (
  id SERIAL PRIMARY KEY,
  employee_id INT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  resignation_date DATE,
  last_working_date DATE,
  reason TEXT NOT NULL DEFAULT '',
  exit_interview TEXT NOT NULL DEFAULT '',
  clearance_status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (clearance_status IN ('pending', 'in_progress', 'completed')),
  experience_certificate BOOLEAN NOT NULL DEFAULT false,
  status VARCHAR(20) NOT NULL DEFAULT 'initiated'
    CHECK (status IN ('initiated', 'in_progress', 'completed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Backfill IDs for existing employees.
UPDATE employees SET employee_code = 'EMP-' || lpad(id::text, 6, '0')
WHERE employee_code IS NULL;


-- Attendance, leave, payroll, work, recruitment and administration modules.
CREATE TABLE IF NOT EXISTS module_records (
  id BIGSERIAL PRIMARY KEY,
  module_key VARCHAR(60) NOT NULL,
  employee_id INT REFERENCES employees(id) ON DELETE SET NULL,
  data JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_by INT REFERENCES users(id) ON DELETE SET NULL,
  updated_by INT REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS module_records_key_idx ON module_records(module_key);
CREATE INDEX IF NOT EXISTS module_records_employee_idx ON module_records(employee_id);
CREATE INDEX IF NOT EXISTS module_records_data_gin_idx ON module_records USING GIN(data);

CREATE TABLE IF NOT EXISTS notifications (
  id BIGSERIAL PRIMARY KEY,
  user_id INT REFERENCES users(id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL,
  message TEXT NOT NULL DEFAULT '',
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS notifications_user_idx ON notifications(user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS audit_logs (
  id BIGSERIAL PRIMARY KEY,
  user_id INT REFERENCES users(id) ON DELETE SET NULL,
  action VARCHAR(30) NOT NULL,
  module_key VARCHAR(60) NOT NULL,
  record_id BIGINT,
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  ip_address VARCHAR(80),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS audit_logs_created_idx ON audit_logs(created_at DESC);
