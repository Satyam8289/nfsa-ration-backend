const express = require('express');
const router = express.Router();

const {
    getAdminDashboard
} = require('../controllers/adminDashboardController');

router.get('/dashboard', getAdminDashboard);

module.exports = router;