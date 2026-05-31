const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const router = express.Router();

const {
  saveStep1,
  saveStep2,
  saveStep3,
  saveDocument,
  markReviewed,
  approveApplication,
  rejectApplication,
  getApplicationDetails,
  listRCUpdateRequests,
  approveAddMemberUpdateRequest,
  rejectAddMemberUpdateRequest
} = require('../controllers/rcApplicationController');

// =====================================================
// FILE UPLOAD CONFIG
// =====================================================
const uploadDir = path.join(__dirname, '..', 'uploads', 'rc_docs');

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

// =====================================================
// ROUTES
// Base path in server.js: /api/rc
// =====================================================
router.post('/apply/step1', saveStep1);
router.post('/apply/step2', saveStep2);
router.post('/apply/step3', saveStep3);
router.post('/apply/upload-doc', upload.single('document'), saveDocument);

// Details API — Chrome tab me open kar sakte ho, because GET hai
router.get('/apply/details', getApplicationDetails);

// RC update requests list for admin
router.get('/update/list', listRCUpdateRequests);
router.post('/update/add-member/approve', approveAddMemberUpdateRequest);
router.post('/update/add-member/reject', rejectAddMemberUpdateRequest);

router.post('/apply/review', markReviewed);
router.post('/apply/approve', approveApplication);
router.post('/apply/reject', rejectApplication);

module.exports = router;