const express = require('express');

const router = express.Router();

const {
  fileComplaint,
  resolveComplaint
} = require('../controllers/complaintController');

// Base path in server.js: /api/complaints
router.post('/file', fileComplaint);
router.post('/resolve', resolveComplaint);

module.exports = router;