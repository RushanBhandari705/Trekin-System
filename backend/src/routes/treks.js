const express = require('express');
const router = express.Router();
const trekController = require('../controllers/trekController');
const { requireAuth, requireRole } = require('../middleware/auth');

// Trekker creates a new trek plan and receives signed QR payload
router.post('/', requireAuth, requireRole('trekker', 'admin'), trekController.createTrekPlan);

// Authenticated user views their own trek plans & check-in progress
router.get('/mine', requireAuth, trekController.getMyTrekPlans);

// Trekker cancels their own active trek plan
router.patch('/:trekId/cancel', requireAuth, trekController.cancelTrekPlan);

// Officer/Admin online lookup by trek code
router.get('/lookup/:trekCode', requireAuth, requireRole('officer', 'admin'), trekController.lookupTrekByCode);

module.exports = router;
