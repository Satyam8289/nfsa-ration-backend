const express = require('express');
const router = express.Router();

const {
    getDepotDashboard
} = require('../controllers/depotDashboardController');

router.get('/dashboard', getDepotDashboard);

module.exports = router;