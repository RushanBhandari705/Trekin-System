const express = require('express');
const router = express.Router();
const routeController = require('../controllers/routeController');
const { requireAuth } = require('../middleware/auth');

// List all trekking corridors and ordered checkpoints
router.get('/', requireAuth, routeController.listRoutes);

module.exports = router;
