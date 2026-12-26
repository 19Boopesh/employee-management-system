require('dotenv').config();
const express = require('express');
const cors = require('cors');
const { ZodError } = require('zod');

if (!process.env.JWT_SECRET || !process.env.DATABASE_URL) {
  console.error('Missing JWT_SECRET or DATABASE_URL in .env');
  process.exit(1);
}

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api/auth', require('./routes/auth'));
app.use('/api/dashboard', require('./routes/dashboard'));
app.use('/api/departments', require('./routes/departments'));
app.use('/api/employees', require('./routes/employees'));
app.use('/api/hr', require('./routes/hr'));
app.use('/api/modules', require('./routes/business_modules'));

app.use((req, res) => res.status(404).json({ error: 'Route not found' }));

app.use((err, req, res, next) => {
  if (err instanceof ZodError) {
    return res.status(400).json({ error: err.errors.map((e) => e.message).join(', ') });
  }
  if (err.code === '23505') return res.status(409).json({ error: 'That email or name already exists' });
  if (err.code === '23503') return res.status(400).json({ error: 'Selected department does not exist' });
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON body' });
  console.error(err);
  res.status(500).json({ error: 'Server error' });
});

app.listen(process.env.PORT || 3000, () => console.log(`API running on port ${process.env.PORT || 3000}`));
