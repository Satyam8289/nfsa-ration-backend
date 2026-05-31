const express = require('express');
const router = express.Router();

const {
  getDepotStockOverview,
  receiveDepotStock,
  distributionCardLookup,
  sendDistributionOtp,
  verifyDistributionOtp,
  issueRation,
  getDepotDistributionHistory,
  getDepotStockLedger,
  createDepotStockRequest,
  getDepotStockRequestStatus
} = require('../controllers/depotStockController');

// Base path in server.js: /api/depot

router.get('/stock', getDepotStockOverview);
router.post('/stock/receive', receiveDepotStock);

router.post('/distribution/lookup', distributionCardLookup);
router.post('/distribution/send-otp', sendDistributionOtp);
router.post('/distribution/verify-otp', verifyDistributionOtp);
router.post('/distribution/issue', issueRation);
router.get('/distribution/history', getDepotDistributionHistory);

router.get('/stock/ledger', getDepotStockLedger);

router.post('/stock/request', createDepotStockRequest);
router.get('/stock/request/status', getDepotStockRequestStatus);

module.exports = router;