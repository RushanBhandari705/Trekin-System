require('dotenv').config();
const bcrypt = require('bcryptjs');
const db = require('../src/config/db');
const { validatePassword, validateEmail, validateFullName } = require('../src/utils/validation');

async function seedAdmin() {
  const [, , fullName, email, password] = process.argv;

  if (!fullName || !email || !password) {
    console.error('Usage: node scripts/seedAdmin.js "<FullName>" "<Email>" "<Password>"');
    process.exit(1);
  }

  // Validate admin inputs
  const nameError = validateFullName(fullName);
  if (nameError) {
    console.error(`Invalid Name: ${nameError}`);
    process.exit(1);
  }

  const emailError = validateEmail(email);
  if (emailError) {
    console.error(`Invalid Email: ${emailError}`);
    process.exit(1);
  }

  const passwordError = validatePassword(password);
  if (passwordError) {
    console.error(`Invalid Password: ${passwordError}`);
    process.exit(1);
  }

  try {
    const normalizedEmail = email.trim().toLowerCase();

    // Check if user with this email already exists
    const existing = await db.query('SELECT user_id FROM users WHERE LOWER(email) = $1', [normalizedEmail]);
    if (existing.rows.length > 0) {
      console.log(`User with email "${normalizedEmail}" already exists. No action taken.`);
      await db.pool.end();
      process.exit(0);
    }

    // Lookup admin role ID
    const roleRes = await db.query("SELECT role_id FROM role WHERE role_name = 'admin'");
    if (roleRes.rows.length === 0) {
      console.error("Role 'admin' not found in database. Run schema.sql first.");
      await db.pool.end();
      process.exit(1);
    }
    const adminRoleId = roleRes.rows[0].role_id;

    // Hash admin password
    const rounds = parseInt(process.env.BCRYPT_ROUNDS || '10', 10);
    const passwordHash = await bcrypt.hash(password, rounds);

    // Insert admin user
    const insertRes = await db.query(
      `INSERT INTO users (
        full_name, email, phone, password_hash, role_id, nationality, is_active, must_change_password
      ) VALUES ($1, $2, $3, $4, $5, $6, true, false)
      RETURNING user_id, full_name, email`,
      [fullName.trim(), normalizedEmail, '9800000000', passwordHash, adminRoleId, 'Nepali']
    );

    console.log(`Admin created successfully! User ID: ${insertRes.rows[0].user_id}, Email: ${insertRes.rows[0].email}`);
    await db.pool.end();
    process.exit(0);
  } catch (err) {
    console.error('Failed to seed admin:', err.message);
    await db.pool.end();
    process.exit(1);
  }
}

seedAdmin();
