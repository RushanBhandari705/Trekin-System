require('dotenv').config();
const bcrypt = require('bcryptjs');
const db = require('../src/config/db');

async function seedOfficer() {
  const fullName = process.argv[2] || 'Officer Ram Thapa';
  const email = process.argv[3] || 'officer@trek.test';
  const password = process.argv[4] || 'Officer1234';

  try {
    const normalizedEmail = email.trim().toLowerCase();

    // Check if user exists
    const existing = await db.query('SELECT user_id FROM users WHERE LOWER(email) = $1', [normalizedEmail]);
    if (existing.rows.length > 0) {
      console.log(`Officer with email "${normalizedEmail}" already exists.`);
      await db.pool.end();
      process.exit(0);
    }

    // Lookup officer role ID
    const roleRes = await db.query("SELECT role_id FROM role WHERE role_name = 'officer'");
    if (roleRes.rows.length === 0) {
      console.error("Role 'officer' not found in database.");
      await db.pool.end();
      process.exit(1);
    }
    const officerRoleId = roleRes.rows[0].role_id;

    // Hash password
    const rounds = parseInt(process.env.BCRYPT_ROUNDS || '10', 10);
    const passwordHash = await bcrypt.hash(password, rounds);

    // Insert officer user
    const insertRes = await db.query(
      `INSERT INTO users (
        full_name, email, phone, password_hash, role_id, nationality, is_active, must_change_password
      ) VALUES ($1, $2, $3, $4, $5, $6, true, false)
      RETURNING user_id, full_name, email`,
      [fullName.trim(), normalizedEmail, '9841234567', passwordHash, officerRoleId, 'Nepali']
    );

    console.log(`Officer created successfully! User ID: ${insertRes.rows[0].user_id}, Email: ${insertRes.rows[0].email}`);
    await db.pool.end();
    process.exit(0);
  } catch (err) {
    console.error('Failed to seed officer:', err.message);
    await db.pool.end();
    process.exit(1);
  }
}

seedOfficer();
