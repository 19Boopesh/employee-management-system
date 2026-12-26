require('dotenv').config();
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcryptjs');
const db = require('../src/db');

(async () => {
  await db.query(fs.readFileSync(path.join(__dirname, '../schema.sql'), 'utf8'));
  const { ADMIN_EMAIL: email, ADMIN_PASSWORD: password } = process.env;
  if (!email || !password) throw new Error('Set ADMIN_EMAIL and ADMIN_PASSWORD in .env');
  await db.query(
    "INSERT INTO users (email, password_hash, role) VALUES ($1, $2, 'admin') ON CONFLICT DO NOTHING",
    [email, await bcrypt.hash(password, 10)]
  );
  console.log('Database ready. Admin account:', email);
  await db.end();
})().catch((e) => { console.error('Setup failed:', e.message); process.exit(1); });
