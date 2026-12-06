const express = require('express');
const router = express.Router();
const checkinController = require('../controllers/checkinController');
const { requireAuth, requireRole } = require('../middleware/auth');

// Officer/Admin bootstrap for offline route cache, recent logs, and QR verification key
router.get('/bootstrap', requireAuth, requireRole('officer', 'admin'), checkinController.getBootstrap);

// Officer/Admin batch upload of offline-recorded check-ins (idempotent via clientRecordId)
router.post('/sync', requireAuth, requireRole('officer', 'admin'), checkinController.syncCheckins);

// Officer/Admin fetch check-in logs for a specific checkpoint
router.get('/checkpoint/:checkpointId', requireAuth, requireRole('officer', 'admin'), checkinController.getCheckpointCheckins);

module.exports = router;
