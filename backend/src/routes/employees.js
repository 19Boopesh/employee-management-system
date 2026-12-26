const router = require('express').Router();
const bcrypt = require('bcryptjs');
const { z } = require('zod');
const db = require('../db');
const { auth, adminOnly, adminOrHr } = require('../middleware/auth');
const { EMP_SELECT } = require('../sql');

const base = z.object({
  first_name: z.string().trim().min(1, 'First name is required').max(50),
  last_name: z.string().trim().min(1, 'Last name is required').max(50),
  email: z.string().trim().email('Enter a valid email'),
  phone: z.string().trim().max(20).optional().default(''),
  job_title: z.string().trim().max(100).optional().default(''),
  salary: z.number().min(0, 'Salary cannot be negative').default(0),
  hire_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Hire date must be YYYY-MM-DD'),
  department_id: z.number().int().positive().nullable().optional(),
  designation_id: z.number().int().positive().nullable().optional(),
});
const createSchema = base.extend({ password: z.string().min(6, 'Password must be at least 6 characters') });
const updateSchema = base.extend({ password: z.string().min(6, 'Password must be at least 6 characters').optional() });

router.use(auth);

router.get('/', adminOrHr, async (req, res) => {
  const search = req.query.search ? `%${req.query.search}%` : null;
  const dept = req.query.department_id ? Number(req.query.department_id) : null;
  const { rows } = await db.query(
    EMP_SELECT + `
    WHERE ($1::text IS NULL OR e.first_name ILIKE $1 OR e.last_name ILIKE $1
           OR u.email ILIKE $1 OR e.job_title ILIKE $1)
      AND ($2::int IS NULL OR e.department_id = $2)
    ORDER BY e.id DESC LIMIT 200`, [search, dept]);
  res.json(rows);
});

router.get('/:id', async (req, res) => {
  const { rows: [emp] } = await db.query(EMP_SELECT + ' WHERE e.id = $1', [req.params.id]);
  if (!emp) return res.status(404).json({ error: 'Employee not found' });
  if (req.user.role !== 'admin' && emp.user_id !== req.user.id) {
    return res.status(403).json({ error: 'You can only view your own profile' });
  }
  res.json(emp);
});

router.post('/', adminOnly, async (req, res) => {
  const d = createSchema.parse(req.body);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const { rows: [u] } = await client.query(
      "INSERT INTO users (email, password_hash, role) VALUES ($1, $2, 'employee') RETURNING id",
      [d.email, await bcrypt.hash(d.password, 10)]);
    const { rows: [e] } = await client.query(
      `INSERT INTO employees (user_id, first_name, last_name, phone, job_title, salary, hire_date, department_id, designation_id)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING id`,
      [u.id, d.first_name, d.last_name, d.phone, d.job_title, d.salary, d.hire_date, d.department_id ?? null, d.designation_id ?? null]);
    await client.query("UPDATE employees SET employee_code = 'EMP-' || lpad(id::text, 6, '0') WHERE id = $1", [e.id]);
    await client.query('COMMIT');
    const { rows: [full] } = await db.query(EMP_SELECT + ' WHERE e.id = $1', [e.id]);
    res.status(201).json(full);
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
});

router.put('/:id', adminOnly, async (req, res) => {
  const d = updateSchema.parse(req.body);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const { rows: [e] } = await client.query(
      `UPDATE employees SET first_name=$1, last_name=$2, phone=$3, job_title=$4, salary=$5,
              hire_date=$6, department_id=$7, designation_id=$8 WHERE id=$9 RETURNING user_id`,
      [d.first_name, d.last_name, d.phone, d.job_title, d.salary, d.hire_date, d.department_id ?? null, d.designation_id ?? null, req.params.id]);
    if (!e) { await client.query('ROLLBACK'); return res.status(404).json({ error: 'Employee not found' }); }
    await client.query('UPDATE users SET email = $1 WHERE id = $2', [d.email, e.user_id]);
    if (d.password) {
      await client.query('UPDATE users SET password_hash = $1 WHERE id = $2',
        [await bcrypt.hash(d.password, 10), e.user_id]);
    }
    await client.query("UPDATE employees SET employee_code = 'EMP-' || lpad(id::text, 6, '0') WHERE id = $1", [e.id]);
    await client.query('COMMIT');
    const { rows: [full] } = await db.query(EMP_SELECT + ' WHERE e.id = $1', [req.params.id]);
    res.json(full);
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
});

router.delete('/:id', adminOnly, async (req, res) => {
  const { rows: [e] } = await db.query('SELECT user_id FROM employees WHERE id = $1', [req.params.id]);
  if (!e) return res.status(404).json({ error: 'Employee not found' });
  await db.query('DELETE FROM users WHERE id = $1', [e.user_id]); // cascades to employees
  res.status(204).end();
});

module.exports = router;
