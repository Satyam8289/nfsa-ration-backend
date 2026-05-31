// ================================================================
//  routes/index.js — All API Routes
// ================================================================
const express  = require('express');
const multer   = require('multer');
const path     = require('path');
const router   = express.Router();

// ── Controllers ───────────────────────────────────────────────
const auth       = require('../controllers/authController');
const rcApply    = require('../controllers/rcApplyController');
const rcUpdate   = require('../controllers/rcUpdateController');
const depot      = require('../controllers/depotController');
const complaint  = require('../controllers/complaintController');

// ── File Upload Setup (multer) ────────────────────────────────
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, process.env.UPLOAD_DIR || 'uploads');
    },
    filename: (req, file, cb) => {
        const unique = Date.now() + '-' + Math.round(Math.random() * 1e6);
        cb(null, unique + path.extname(file.originalname));
    },
});
const upload = multer({
    storage,
    limits: { fileSize: (parseInt(process.env.MAX_FILE_SIZE_MB) || 2) * 1024 * 1024 },
    fileFilter: (req, file, cb) => {
        const allowed = /jpeg|jpg|png|pdf/;
        if (allowed.test(path.extname(file.originalname).toLowerCase())) {
            cb(null, true);
        } else {
            cb(new Error('Only jpg, png, pdf files allowed'));
        }
    },
});


// ================================================================
//  AUTH ROUTES
// ================================================================
// RC Status Check
router.get('/rc/status', auth.checkRCStatus);

// Consumer Login
router.post('/auth/consumer/send-otp',   auth.consumerSendOTP);
router.post('/auth/consumer/verify-otp', auth.consumerVerifyOTP);

// Depot Login
router.post('/auth/depot/send-otp',      auth.depotSendOTP);
router.post('/auth/depot/verify-otp',    auth.depotVerifyOTP);

// Admin Login
router.post('/auth/admin/send-otp',      auth.adminSendOTP);
router.post('/auth/admin/verify-otp',    auth.adminVerifyOTP);


// ================================================================
//  RC APPLY ROUTES
// ================================================================
router.post('/rc/apply/step1',       rcApply.step1);
router.post('/rc/apply/step2',       rcApply.step2);
router.post('/rc/apply/step3',       rcApply.step3);
router.post('/rc/apply/upload-doc',  upload.single('document'), rcApply.uploadDoc);
router.post('/rc/apply/review',      rcApply.review);
router.post('/rc/apply/approve',     rcApply.approve);
router.post('/rc/apply/reject',      rcApply.reject);


// ================================================================
//  RC UPDATE REQUEST ROUTES
// ================================================================
router.post('/rc/update/add-member',         rcUpdate.addMemberRequest);
router.post('/rc/update/add-member/approve', rcUpdate.addMemberApprove);
router.post('/rc/update/add-member/reject',  rcUpdate.addMemberReject);


// ================================================================
//  DEPOT ROUTES
// ================================================================
router.post('/depot/apply',         depot.applyDepot);
router.post('/depot/apply/approve', depot.approveDepot);
router.post('/depot/apply/reject',  depot.rejectDepot);


// ================================================================
//  COMPLAINT ROUTES
// ================================================================
router.post('/complaints/file',    complaint.fileComplaint);
router.post('/complaints/resolve', complaint.resolveComplaint);


module.exports = router;
