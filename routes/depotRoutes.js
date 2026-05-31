const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const router = express.Router();

const {
  applyDepot,
  approveDepot,
  rejectDepot,
  listDepotApplications,
  fileDepotComplaintRequest,
  listMyDepotComplaintRequests,
  listAllDepotComplaintRequests,
  replyDepotComplaintRequest
} = require('../controllers/depotController');

// =====================================================
// FILE UPLOAD CONFIG
// =====================================================
const uploadDir = path.join(__dirname, '..', 'uploads', 'depot_docs');

if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, uploadDir);
  },

  filename: function (req, file, cb) {
    const safeName = file.originalname.replace(/\s+/g, '_');
    const uniqueName = Date.now() + '_' + safeName;
    cb(null, uniqueName);
  }
});

const upload = multer({
  storage: storage,
  limits: {
    fileSize: 2 * 1024 * 1024
  },
  fileFilter: function (req, file, cb) {
    const allowedTypes = [
      'application/pdf',
      'image/jpeg',
      'image/jpg',
      'image/png'
    ];

    if (!allowedTypes.includes(file.mimetype)) {
      return cb(new Error('Only PDF, JPG, JPEG, PNG files allowed'));
    }

    cb(null, true);
  }
});

// Base path in server.js: /api/depot

router.post('/apply', upload.fields([
  { name: 'aadhaar_doc', maxCount: 1 },
  { name: 'pan_doc', maxCount: 1 },
  { name: 'shop_doc', maxCount: 1 },
  { name: 'noc_doc', maxCount: 1 }
]), applyDepot);

router.get('/apply/list', listDepotApplications);
router.post('/apply/approve', approveDepot);
router.post('/apply/reject', rejectDepot);

router.post('/complaint-request', fileDepotComplaintRequest);
router.get('/complaint-request/my', listMyDepotComplaintRequests);

router.get('/complaint-request/all', listAllDepotComplaintRequests);
router.post('/complaint-request/reply', replyDepotComplaintRequest);

module.exports = router;