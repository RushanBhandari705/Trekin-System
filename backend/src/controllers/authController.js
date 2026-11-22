const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../config/db');
const { validateRegistration, validatePassword } = require('../utils/validation');

// A valid static bcrypt hash used for timing-safe dummy comparison
const DUMMY_BCRYPT_HASH = '$2a$10$e8k6mNf9sVw0qRe1sT2uVO3wX4yZ5aB6c7d8e9f0g1h2i3j4k5l6m';

/**
 * Register a new user with role assignment (Trekker, Officer, Admin)
 */
const register = async (req, res) => {
  try {
    const { fullName, email, phone, password, confirmPassword, nationality, passportNo, role } = req.body;

    // Validate incoming data
    const validation = validateRegistration({
      fullName,
      email,
      phone,
      password,
      confirmPassword,
      nationality,
      passportNo,
    });

    if (!validation.isValid) {
      return res.status(400).json({
        message: 'Validation failed',
        errors: validation.errors,
      });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const normalizedName = fullName.trim();
    const normalizedPhone = phone.trim();
    const normalizedNationality = nationality.trim();
    const normalizedPassport = passportNo ? passportNo.trim() : null;

    // Retrieve role_id for 'trekker' (public registration is always trekker to prevent privilege escalation)
    const roleResult = await db.query("SELECT role_id FROM role WHERE role_name = 'trekker'");
    if (roleResult.rows.length === 0) {
      return res.status(500).json({ message: "Role 'trekker' not configured in database." });
    }
    const roleId = roleResult.rows[0].role_id;

    // Hash password with bcrypt
    const rounds = parseInt(process.env.BCRYPT_ROUNDS || '10', 10);
    const passwordHash = await bcrypt.hash(password, rounds);

    // Insert user into PostgreSQL
    await db.query(
      `INSERT INTO users (
        full_name, email, phone, password_hash, role_id, nationality, passport_no
      ) VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [
        normalizedName,
        normalizedEmail,
        normalizedPhone,
        passwordHash,
        roleId,
        normalizedNationality,
        normalizedPassport,
      ]
    );

    return res.status(201).json({ message: 'Registration successful' });
  } catch (error) {
    // 23505 is PostgreSQL unique_violation error code (e.g. duplicate email)
    if (error.code === '23505') {
      return res.status(409).json({
        message: 'Email already registered',
        errors: { email: 'Email already registered' },
      });
    }

    console.error('Registration error:', error.message);
    return res.status(500).json({ message: 'Internal server error during registration.' });
  }
};

/**
 * Login user (public, rate limited)
 * Returns JWT token and user profile
 */
const login = async (req, res) => {
  try {
    const { email, password } = req.body;

    // 1. Validate fields
    if (!email || !password || typeof email !== 'string' || typeof password !== 'string') {
      return res.status(400).json({ message: 'Email and password are required.' });
    }

    const normalizedEmail = email.trim().toLowerCase();

    // 2. Find user by email
    const result = await db.query(
      `SELECT u.user_id, u.full_name, u.email, u.password_hash, u.is_active, 
              u.failed_attempts, u.locked_until, u.must_change_password, r.role_name
       FROM users u
       JOIN role r ON u.role_id = r.role_id
       WHERE LOWER(u.email) = $1`,
      [normalizedEmail]
    );

    const user = result.rows[0];

    // 3. If user not found or not active, run dummy bcrypt to prevent timing attacks, then 401
    if (!user || !user.is_active) {
      await bcrypt.compare(password, DUMMY_BCRYPT_HASH);
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const now = new Date();

    // 4. If locked_until is in the future, answer 423
    if (user.locked_until && new Date(user.locked_until) > now) {
      return res.status(423).json({ message: 'Account locked. Try again later.' });
    }

    // 5. Compare password with bcrypt hash
    const isMatch = await bcrypt.compare(password, user.password_hash);

    const maxFailedAttempts = parseInt(process.env.MAX_FAILED_ATTEMPTS || '5', 10);
    const lockMinutes = parseInt(process.env.LOCK_MINUTES || '15', 10);

    // 6. Handle wrong password
    if (!isMatch) {
      const updatedAttempts = user.failed_attempts + 1;

      if (updatedAttempts >= maxFailedAttempts) {
        // Lock account for configured minutes (UTC) and reset counter
        const lockedUntil = new Date(now.getTime() + lockMinutes * 60 * 1000);
        await db.query(
          'UPDATE users SET failed_attempts = 0, locked_until = $1 WHERE user_id = $2',
          [lockedUntil, user.user_id]
        );
        return res.status(423).json({ message: 'Account locked. Try again later.' });
      } else {
        await db.query(
          'UPDATE users SET failed_attempts = $1 WHERE user_id = $2',
          [updatedAttempts, user.user_id]
        );
        return res.status(401).json({ message: 'Invalid email or password' });
      }
    }

    // 7. Successful login: reset failed_attempts and locked_until
    await db.query(
      'UPDATE users SET failed_attempts = 0, locked_until = NULL WHERE user_id = $1',
      [user.user_id]
    );

    // 8. Generate JWT (expires in 7 days by default)
    const token = jwt.sign(
      {
        id: user.user_id,
        role: user.role_name,
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );

    return res.status(200).json({
      token,
      user: {
        id: user.user_id,
        name: user.full_name,
        role: user.role_name,
      },
      mustChangePassword: user.must_change_password,
    });
  } catch (error) {
    console.error('Login error:', error.message);
    return res.status(500).json({ message: 'Internal server error during login.' });
  }
};

/**
 * Get current authenticated user profile & issue a sliding session token (protected)
 */
const getMe = async (req, res) => {
  try {
    // req.user is populated by requireAuth middleware
    const freshToken = jwt.sign(
      {
        id: req.user.id,
        role: req.user.role,
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );

    return res.status(200).json({
      token: freshToken,
      user: {
        id: req.user.id,
        name: req.user.name,
        role: req.user.role,
      },
      mustChangePassword: req.user.mustChangePassword,
    });
  } catch (error) {
    console.error('getMe error:', error.message);
    return res.status(500).json({ message: 'Internal server error while fetching session.' });
  }
};

/**
 * Change / Update user password (protected)
 * Handles both voluntary password changes and mandatory initial password updates (must_change_password)
 */
const changePassword = async (req, res) => {
  try {
    const { oldPassword, newPassword, confirmNewPassword } = req.body;
    const userId = req.user.id;

    // 1. Fetch current password hash and status from DB
    const userRes = await db.query(
      'SELECT user_id, password_hash, must_change_password FROM users WHERE user_id = $1',
      [userId]
    );

    if (userRes.rows.length === 0) {
      return res.status(404).json({ message: 'User not found.' });
    }

    const dbUser = userRes.rows[0];

    // 2. Validate current password (required if must_change_password is false, or if oldPassword was provided)
    if (oldPassword) {
      const isOldMatch = await bcrypt.compare(oldPassword, dbUser.password_hash);
      if (!isOldMatch) {
        return res.status(400).json({
          message: 'Current password is incorrect.',
          errors: { oldPassword: 'Incorrect current password' },
        });
      }
    } else if (!dbUser.must_change_password) {
      return res.status(400).json({
        message: 'Current password is required.',
        errors: { oldPassword: 'Current password is required' },
      });
    }

    // 3. Validate new password
    const passwordError = validatePassword(newPassword);
    if (passwordError) {
      return res.status(400).json({
        message: passwordError,
        errors: { newPassword: passwordError },
      });
    }

    if (newPassword !== confirmNewPassword) {
      return res.status(400).json({
        message: 'New passwords do not match.',
        errors: { confirmNewPassword: 'Passwords do not match' },
      });
    }

    // 4. Check that new password is not identical to current password
    const isSameAsOld = await bcrypt.compare(newPassword, dbUser.password_hash);
    if (isSameAsOld) {
      return res.status(400).json({
        message: 'New password cannot be the same as your current password.',
        errors: { newPassword: 'New password must be different from current password' },
      });
    }

    // 5. Hash new password
    const rounds = parseInt(process.env.BCRYPT_ROUNDS || '10', 10);
    const newHash = await bcrypt.hash(newPassword, rounds);

    // 6. Update user in database & clear must_change_password flag
    await db.query(
      `UPDATE users 
       SET password_hash = $1, 
           must_change_password = false, 
           reset_token = NULL, 
           reset_expiry = NULL 
       WHERE user_id = $2`,
      [newHash, userId]
    );

    // 7. Issue refreshed token
    const freshToken = jwt.sign(
      {
        id: req.user.id,
        role: req.user.role,
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );

    return res.status(200).json({
      message: 'Password updated successfully.',
      token: freshToken,
      mustChangePassword: false,
    });
  } catch (error) {
    console.error('changePassword error:', error.message);
    return res.status(500).json({ message: 'Internal server error while updating password.' });
  }
};

module.exports = {
  register,
  login,
  getMe,
  changePassword,
};
