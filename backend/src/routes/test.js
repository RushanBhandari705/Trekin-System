// =====================================================
// TEMPORARY TEST ROUTES (Delete in later sprints)
// Used to verify role-based access control middleware
// =====================================================

const express = require('express');
const router = express.Router();
const { requireAuth, requireRole } = require('../middleware/auth');

// GET /test/trekker-only (accessible only by trekker role)
router.get('/trekker-only', requireAuth, requireRole('trekker'), (req, res) => {
  return res.status(200).json({
    message: 'Access granted to trekker resource',
    user: req.user,
  });
});

// GET /test/officer-only (accessible only by officer role)
router.get('/officer-only', requireAuth, requireRole('officer'), (req, res) => {
  return res.status(200).json({
    message: 'Access granted to officer resource',
    user: req.user,
  });
});

// GET /test/admin-only (accessible only by admin role)
router.get('/admin-only', requireAuth, requireRole('admin'), (req, res) => {
  return res.status(200).json({
    message: 'Access granted to admin resource',
    user: req.user,
  });
});

module.exports = router;
