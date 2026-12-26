const router = require('express').Router();
const { z } = require('zod');
const db = require('../db');
const { auth, adminOrHr } = require('../middleware/auth');

router.use(auth, adminOrHr);

// Designations
router.get('/designations', async (_req, res) => {
  const { rows } = await db.query('SELECT * FROM designations ORDER BY title');
  res.json(rows);
});
const designationSchema = z.object({
  title: z.string().trim().min(2).max(100),
  description: z.string().trim().optional().default(''),
  salary_grade: z.string().trim().max(50).optional().default(''),
  min_salary: z.coerce.number().min(0).default(0),
  max_salary: z.coerce.number().min(0).default(0),
}).refine(v => v.max_salary === 0 || v.max_salary >= v.min_salary, 'Maximum salary must be greater than minimum salary');
router.post('/designations', async (req, res) => {
  const d = designationSchema.parse(req.body);
  const { rows: [row] } = await db.query(
    `INSERT INTO designations(title,description,salary_grade,min_salary,max_salary)
     VALUES($1,$2,$3,$4,$5) RETURNING *`,
    [d.title,d.description,d.salary_grade,d.min_salary,d.max_salary]);
  res.status(201).json(row);
});
router.put('/designations/:id', async (req, res) => {
  const d = designationSchema.parse(req.body);
  const { rows: [row] } = await db.query(
    `UPDATE designations SET title=$1,description=$2,salary_grade=$3,min_salary=$4,max_salary=$5 WHERE id=$6 RETURNING *`,
    [d.title,d.description,d.salary_grade,d.min_salary,d.max_salary,req.params.id]);
  if (!row) return res.status(404).json({error:'Designation not found'});
  res.json(row);
});
router.delete('/designations/:id', async (req,res) => {
  const { rowCount } = await db.query('DELETE FROM designations WHERE id=$1',[req.params.id]);
  if (!rowCount) return res.status(404).json({error:'Designation not found'});
  res.status(204).end();
});

// Roles and permissions: admin can assign the three non-admin roles.
// Never allow changing the last admin through this endpoint.
router.get('/roles', async (_req,res) => {
  const { rows } = await db.query(
    `SELECT u.id,u.email,u.role,e.first_name,e.last_name,e.employee_code
     FROM users u LEFT JOIN employees e ON e.user_id=u.id ORDER BY u.id`);
  res.json(rows);
});
router.patch('/roles/:userId', async (req,res) => {
  const schema = z.object({ role: z.enum(['hr_manager','team_leader','employee']) });
  const { role } = schema.parse(req.body);
  const { rows:[row] } = await db.query(
    `UPDATE users SET role=$1 WHERE id=$2 AND role <> 'admin'
     RETURNING id,email,role`,[role,req.params.userId]);
  if (!row) return res.status(404).json({error:'User not found or admin role cannot be changed here'});
  res.json(row);
});

// Department head assignment
router.patch('/departments/:departmentId/head', async (req,res) => {
  const schema = z.object({ employee_id: z.number().int().positive().nullable() });
  const { employee_id } = schema.parse(req.body);
  if (employee_id != null) {
    const { rowCount } = await db.query('SELECT id FROM employees WHERE id=$1 AND department_id=(SELECT id FROM departments WHERE id=$2)',
      [employee_id,req.params.departmentId]);
    if (!rowCount) return res.status(400).json({error:'Department head must belong to this department'});
  }
  const { rows:[row] } = await db.query(
    `UPDATE departments SET head_employee_id=$1 WHERE id=$2
     RETURNING id,name,head_employee_id`,[employee_id,req.params.departmentId]);
  if (!row) return res.status(404).json({error:'Department not found'});
  res.json(row);
});

// Onboarding
router.get('/onboarding', async (_req,res) => {
  const { rows } = await db.query(
    `SELECT o.*,e.employee_code,e.first_name,e.last_name
     FROM onboarding o JOIN employees e ON e.id=o.employee_id ORDER BY o.created_at DESC`);
  res.json(rows);
});
router.post('/onboarding', async (req,res) => {
  const d = z.object({employee_id:z.number().int().positive()}).parse(req.body);
  const { rows:[row] } = await db.query(
    `INSERT INTO onboarding(employee_id) VALUES($1)
     ON CONFLICT(employee_id) DO UPDATE SET employee_id=EXCLUDED.employee_id
     RETURNING *`,[d.employee_id]);
  res.status(201).json(row);
});
router.put('/onboarding/:id', async (req,res) => {
  const d = z.object({
    documents_submitted:z.boolean(),
    joining_formalities:z.boolean(),
    checklist:z.array(z.object({task:z.string(),done:z.boolean()})),
    notes:z.string().optional().default(''),
    status:z.enum(['pending','in_progress','completed'])
  }).parse(req.body);
  const { rows:[row] } = await db.query(
    `UPDATE onboarding SET documents_submitted=$1,joining_formalities=$2,checklist=$3::jsonb,
     notes=$4,status=$5,updated_at=now() WHERE id=$6 RETURNING *`,
    [d.documents_submitted,d.joining_formalities,JSON.stringify(d.checklist),d.notes,d.status,req.params.id]);
  if (!row) return res.status(404).json({error:'Onboarding record not found'});
  res.json(row);
});

// Offboarding
router.get('/offboarding', async (_req,res) => {
  const { rows } = await db.query(
    `SELECT o.*,e.employee_code,e.first_name,e.last_name
     FROM offboarding o JOIN employees e ON e.id=o.employee_id ORDER BY o.created_at DESC`);
  res.json(rows);
});
router.post('/offboarding', async (req,res) => {
  const d = z.object({
    employee_id:z.number().int().positive(),
    resignation_date:z.string().date().nullable().optional(),
    last_working_date:z.string().date().nullable().optional(),
    reason:z.string().optional().default('')
  }).parse(req.body);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const { rows:[row] } = await client.query(
      `INSERT INTO offboarding(employee_id,resignation_date,last_working_date,reason)
       VALUES($1,$2,$3,$4) RETURNING *`,
      [d.employee_id,d.resignation_date ?? null,d.last_working_date ?? null,d.reason]);
    await client.query("UPDATE employees SET employment_status='resigned' WHERE id=$1",[d.employee_id]);
    await client.query('COMMIT');
    res.status(201).json(row);
  } catch(e) { await client.query('ROLLBACK'); throw e; }
  finally { client.release(); }
});
router.put('/offboarding/:id', async (req,res) => {
  const d = z.object({
    resignation_date:z.string().date().nullable().optional(),
    last_working_date:z.string().date().nullable().optional(),
    reason:z.string().optional().default(''),
    exit_interview:z.string().optional().default(''),
    clearance_status:z.enum(['pending','in_progress','completed']),
    experience_certificate:z.boolean(),
    status:z.enum(['initiated','in_progress','completed'])
  }).parse(req.body);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const { rows:[row] } = await client.query(
      `UPDATE offboarding SET resignation_date=$1,last_working_date=$2,reason=$3,exit_interview=$4,
       clearance_status=$5,experience_certificate=$6,status=$7,updated_at=now()
       WHERE id=$8 RETURNING *`,
      [d.resignation_date ?? null,d.last_working_date ?? null,d.reason,d.exit_interview,
       d.clearance_status,d.experience_certificate,d.status,req.params.id]);
    if (!row) { await client.query('ROLLBACK'); return res.status(404).json({error:'Offboarding record not found'}); }
    if (d.status === 'completed') await client.query("UPDATE employees SET employment_status='inactive' WHERE id=$1",[row.employee_id]);
    await client.query('COMMIT');
    res.json(row);
  } catch(e) { await client.query('ROLLBACK'); throw e; }
  finally { client.release(); }
});

module.exports = router;
