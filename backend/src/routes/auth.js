const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const { requireAuth } = require('../middleware/auth');
const { loginRateLimiter } = require('../middleware/rateLimiter');

// Public registration for trekkers
router.post('/register', authController.register);

// Public login with rate limiting
router.post('/login', loginRateLimiter, authController.login);

// Protected session check (sliding session)
router.get('/me', requireAuth, authController.getMe);

// Protected password change / update
router.post('/change-password', requireAuth, authController.changePassword);

module.exports = router;
