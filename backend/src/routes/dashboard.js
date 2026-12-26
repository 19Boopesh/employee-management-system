const router = require('express').Router();
const db = require('../db');
const { auth, adminOnly } = require('../middleware/auth');
const { EMP_SELECT } = require('../sql');

router.get('/', auth, adminOnly, async (req, res) => {
  const [emp, dept, byDept, recent] = await Promise.all([
    db.query('SELECT COUNT(*)::int AS n FROM employees'),
    db.query('SELECT COUNT(*)::int AS n FROM departments'),
    db.query(`SELECT d.name, COUNT(e.id)::int AS count FROM departments d
              LEFT JOIN employees e ON e.department_id = d.id GROUP BY d.id ORDER BY count DESC, d.name`),
    db.query(EMP_SELECT + ' ORDER BY e.hire_date DESC, e.id DESC LIMIT 5'),
  ]);
  res.json({
    total_employees: emp.rows[0].n,
    total_departments: dept.rows[0].n,
    by_department: byDept.rows,
    recent: recent.rows,
  });
});

module.exports = router;
