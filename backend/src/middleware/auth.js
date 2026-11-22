const jwt = require('jsonwebtoken');
const db = require('../config/db');

// Authenticate user via JWT Bearer token and verify status against PostgreSQL
const requireAuth = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ message: 'Authentication required. No token provided.' });
    }

    const token = authHeader.split(' ')[1];
    if (!token) {
      return res.status(401).json({ message: 'Authentication token missing.' });
    }

    let decoded;
    try {
      decoded = jwt.verify(token, process.env.JWT_SECRET);
    } catch (err) {
      return res.status(401).json({ message: 'Invalid or expired token.' });
    }

    // Always fetch fresh user data and role from the DATABASE (not just the token payload)
    const result = await db.query(
      `SELECT u.user_id, u.full_name, u.email, u.is_active, u.must_change_password, r.role_name 
       FROM users u 
       JOIN role r ON u.role_id = r.role_id 
       WHERE u.user_id = $1`,
      [decoded.id]
    );

    if (result.rows.length === 0) {
      return res.status(401).json({ message: 'User account not found.' });
    }

    const user = result.rows[0];
    if (!user.is_active) {
      return res.status(401).json({ message: 'User account has been deactivated.' });
    }

    // Attach verified user to request
    req.user = {
      id: user.user_id,
      name: user.full_name,
      email: user.email,
      role: user.role_name,
      mustChangePassword: user.must_change_password,
    };

    next();
  } catch (error) {
    console.error('requireAuth middleware error:', error.message);
    return res.status(500).json({ message: 'Internal server error during authentication.' });
  }
};

// Check if authenticated user possesses one of the allowed roles
const requireRole = (...roles) => {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return res.status(403).json({ message: 'Forbidden: insufficient permissions.' });
    }
    next();
  };
};

module.exports = {
  requireAuth,
  requireRole,
};
