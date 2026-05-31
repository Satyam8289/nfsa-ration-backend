const express = require('express');
const router = express.Router();

const {
    getConsumerDashboard,
    getConsumerRationHistory,
    generateConsumerRationOtp
} = require('../controllers/consumerDashboardController');

router.get('/dashboard', getConsumerDashboard);

router.get('/ration/history', getConsumerRationHistory);

router.post('/ration-otp/generate', generateConsumerRationOtp);

module.exports = router;