// Shared employee SELECT (callers append WHERE / ORDER BY)
exports.EMP_SELECT = `
  SELECT e.id, e.employee_code, e.employment_status, e.user_id, e.first_name, e.last_name, e.phone, e.job_title,
         e.salary::float8 AS salary, to_char(e.hire_date, 'YYYY-MM-DD') AS hire_date,
         e.department_id, d.name AS department_name, e.designation_id, g.title AS designation_title, u.email
  FROM employees e
  JOIN users u ON u.id = e.user_id
  LEFT JOIN departments d ON d.id = e.department_id
  LEFT JOIN designations g ON g.id = e.designation_id`;
