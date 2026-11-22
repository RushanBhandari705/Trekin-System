const express = require('express');
const cors = require('cors');
const helmet = require('helmet');

const authRoutes = require('./routes/auth');
const testRoutes = require('./routes/test');

const app = express();

// Security HTTP headers
app.use(helmet());

// Enable CORS for mobile app & local tools
app.use(cors());

// Parse incoming JSON payloads with body size limit to prevent payload flooding
app.use(express.json({ limit: '50kb' }));

// Public health check route
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok' });
});

// Authentication endpoints
app.use('/auth', authRoutes);

// Temporary test routes for verifying role middleware
app.use('/test', testRoutes);

// 404 Route handler for unrecognized paths
app.use((req, res) => {
  res.status(404).json({ message: 'Resource not found' });
});

// Centralized error handling middleware
// Catches all unhandled errors and ensures sensitive stack traces are never leaked
app.use((err, req, res, next) => {
  console.error('Unhandled server error:', err.message);
  res.status(500).json({ message: 'Internal server error' });
});

module.exports = app;
