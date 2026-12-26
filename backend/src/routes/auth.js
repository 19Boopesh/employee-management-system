const router = require('express').Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { z } = require('zod');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { EMP_SELECT } = require('../sql');

const loginSchema = z.object({
  email: z.string().trim().email('Enter a valid email'),
  password: z.string().min(1, 'Password is required'),
});

router.post('/login', async (req, res) => {
  const { email, password } = loginSchema.parse(req.body);
  const { rows: [user] } = await db.query('SELECT * FROM users WHERE lower(email) = lower($1)', [email]);
  if (!user || !(await bcrypt.compare(password, user.password_hash))) {
    return res.status(401).json({ error: 'Invalid email or password' });
  }
  const token = jwt.sign({ id: user.id, role: user.role }, process.env.JWT_SECRET, { expiresIn: '8h' });
  res.json({ token, user: { id: user.id, email: user.email, role: user.role } });
});

router.get('/me', auth, async (req, res) => {
  const { rows: [user] } = await db.query('SELECT id, email, role FROM users WHERE id = $1', [req.user.id]);
  if (!user) return res.status(401).json({ error: 'Account no longer exists' });
  const { rows: [employee] } = await db.query(EMP_SELECT + ' WHERE e.user_id = $1', [user.id]);
  res.json({ ...user, employee: employee || null });
});

module.exports = router;
