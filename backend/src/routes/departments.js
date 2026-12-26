const router = require('express').Router();
const { z } = require('zod');
const db = require('../db');
const { auth, adminOnly } = require('../middleware/auth');

const schema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters').max(100),
  description: z.string().trim().max(255).optional().default(''),
});

router.use(auth);

router.get('/', async (req, res) => {
  const { rows } = await db.query(`
    SELECT d.id, d.name, d.description, d.head_employee_id,
           h.first_name || ' ' || h.last_name AS head_name, COUNT(e.id)::int AS employee_count
    FROM departments d LEFT JOIN employees e ON e.department_id = d.id
    LEFT JOIN employees h ON h.id = d.head_employee_id
    GROUP BY d.id, h.id ORDER BY d.name`);
  res.json(rows);
});

router.post('/', adminOnly, async (req, res) => {
  const d = schema.parse(req.body);
  const { rows: [row] } = await db.query(
    'INSERT INTO departments (name, description) VALUES ($1, $2) RETURNING *', [d.name, d.description]);
  res.status(201).json(row);
});

router.put('/:id', adminOnly, async (req, res) => {
  const d = schema.parse(req.body);
  const { rows: [row] } = await db.query(
    'UPDATE departments SET name = $1, description = $2 WHERE id = $3 RETURNING *',
    [d.name, d.description, req.params.id]);
  if (!row) return res.status(404).json({ error: 'Department not found' });
  res.json(row);
});

router.delete('/:id', adminOnly, async (req, res) => {
  const { rowCount } = await db.query('DELETE FROM departments WHERE id = $1', [req.params.id]);
  if (!rowCount) return res.status(404).json({ error: 'Department not found' });
  res.status(204).end();
});

module.exports = router;
