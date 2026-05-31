// ================================================================
//  controllers/rcApplyController.js
//  RC Apply Step 1-4 + Review + Approve + Reject
// ================================================================
const { sql, poolPromise } = require('../config/db');
const { ok, err }          = require('../utils/response');
const path                 = require('path');

// ── STEP 1 — Personal Info ─────────────────────────────────────
// POST /api/rc/apply/step1
const step1 = async (req, res, next) => {
    try {
        const {
            category, name_hi, name_en, dob, gender,
            aadhaar, mobile, email,
            caste_category, annual_income, occupation,
            bank_account, ifsc_code, bank_name,
        } = req.body;

        if (!category || !name_en || !gender || !aadhaar || !mobile)
            return err(res, 'category, name_en, gender, aadhaar, mobile required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('CATEGORY',       sql.VarChar(10),      category)
            .input('NAME_HI',        sql.VarChar(150),     name_hi        || null)
            .input('NAME_EN',        sql.VarChar(150),     name_en)
            .input('DOB',            sql.Date,             dob            || null)
            .input('GENDER',         sql.VarChar(10),      gender)
            .input('AADHAAR',        sql.Char(12),         aadhaar)
            .input('MOBILE',         sql.Char(10),         mobile)
            .input('EMAIL',          sql.VarChar(150),     email          || null)
            .input('CASTE_CATEGORY', sql.VarChar(20),      caste_category || null)
            .input('ANNUAL_INCOME',  sql.Decimal(10, 2),   annual_income  || null)
            .input('OCCUPATION',     sql.VarChar(50),      occupation     || null)
            .input('BANK_ACCOUNT',   sql.VarChar(20),      bank_account   || null)
            .input('IFSC_CODE',      sql.VarChar(11),      ifsc_code      || null)
            .input('BANK_NAME',      sql.VarChar(100),     bank_name      || null)
            .execute('RC_APP_STEP1_PROC');

        return ok(res, result.recordset[0], 'Step 1 saved');
    } catch (e) { next(e); }
};

// ── STEP 2 — Address + Depot ───────────────────────────────────
// POST /api/rc/apply/step2
const step2 = async (req, res, next) => {
    try {
        const {
            app_number, state_name, district_name,
            tehsil, village, panchayat,
            pincode, address, area_type,
            depot_code, old_card_number, reason,
        } = req.body;

        if (!app_number || !district_name || !pincode || !address || !area_type || !reason)
            return err(res, 'Required fields missing', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('APP_NUMBER',              sql.VarChar(20),       app_number)
            .input('STATE_NAME',              sql.VarChar(50),       state_name          || null)
            .input('DISTRICT_NAME',           sql.VarChar(50),       district_name)
            .input('TEHSIL',                  sql.VarChar(50),       tehsil              || null)
            .input('VILLAGE',                 sql.VarChar(150),      village             || null)
            .input('PANCHAYAT',               sql.VarChar(50),       panchayat           || null)
            .input('PINCODE',                 sql.Char(6),           pincode)
            .input('ADRESS',                  sql.VarChar(sql.MAX),  address)
            .input('AREA_TYPE',               sql.VarChar(10),       area_type)
            .input('DEPOT_CODE',              sql.VarChar(30),       depot_code          || null)
            .input('OLD_RATION_CARD_NUMBER',  sql.VarChar(30),       old_card_number     || null)
            .input('REASON',                  sql.VarChar(sql.MAX),  reason)
            .execute('RC_APP_STEP2_PROC');

        return ok(res, result.recordset[0], 'Step 2 saved');
    } catch (e) { next(e); }
};

// ── STEP 3 — Family Members ────────────────────────────────────
// POST /api/rc/apply/step3
// Body: { app_number, head:{name,name_hi,dob,gender,aadhaar}, members:[...] }
const step3 = async (req, res, next) => {
    try {
        const { app_number, head, members } = req.body;

        if (!app_number || !head?.name || !head?.gender)
            return err(res, 'app_number and head details required', 400);

        const membersJson = members?.length ? JSON.stringify(members) : null;

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('APP_NUMBER',   sql.VarChar(20),       app_number)
            .input('HEAD_NAME',    sql.VarChar(150),      head.name)
            .input('HEAD_NAME_HI', sql.VarChar(150),      head.name_hi  || null)
            .input('HEAD_DOB',     sql.Date,              head.dob      || null)
            .input('HEAD_GENDER',  sql.VarChar(10),       head.gender)
            .input('HEAD_AADHAAR', sql.Char(12),          head.aadhaar  || null)
            .input('MEMBERS_JSON', sql.NVarChar(sql.MAX), membersJson)
            .execute('RC_APP_STEP3_PROC');

        return ok(res, result.recordset[0], 'Step 3 saved');
    } catch (e) { next(e); }
};

// ── STEP 4 — Document Upload ───────────────────────────────────
// POST /api/rc/apply/upload-doc  (multipart/form-data)
// Fields: app_number, doc_type, is_final
// File  : document (max 2MB)
const uploadDoc = async (req, res, next) => {
    try {
        const { app_number, doc_type, is_final } = req.body;
        const file = req.file;

        if (!app_number || !doc_type)
            return err(res, 'app_number and doc_type required', 400);
        if (!file)
            return err(res, 'No file uploaded', 400);

        const file_path = file.path.replace(/\\/g, '/');
        const file_name = file.originalname;
        const file_size = file.size;

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('APP_NUMBER', sql.VarChar(20),  app_number)
            .input('DOC_TYPE',   sql.VarChar(20),  doc_type)
            .input('FILE_PATH',  sql.VarChar(500), file_path)
            .input('FILE_NAME',  sql.VarChar(255), file_name)
            .input('FILE_SIZE',  sql.Int,          file_size)
            .input('IS_FINAL',   sql.Bit,          is_final === '1' || is_final === true ? 1 : 0)
            .execute('RC_APP_DOC_UPLOAD_PROC');

        return ok(res, result.recordset[0],
            is_final ? 'Application submitted successfully' : 'Document uploaded');
    } catch (e) { next(e); }
};

// ── REVIEW (Admin opens application) ──────────────────────────
// POST /api/rc/apply/review
// Body: { admin_id, application_number }
const review = async (req, res, next) => {
    try {
        const { admin_id, application_number } = req.body;
        if (!admin_id || !application_number)
            return err(res, 'admin_id and application_number required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('ADMIN_ID',           sql.Int,         admin_id)
            .input('APPLICATION_NUMBER', sql.VarChar(30), application_number)
            .execute('RATION_CARD_REVIEW_PROCESS');

        return ok(res, result.recordset[0], 'Application reviewed');
    } catch (e) { next(e); }
};

// ── APPROVE ───────────────────────────────────────────────────
// POST /api/rc/apply/approve
// Body: { admin_id, application_number }
const approve = async (req, res, next) => {
    try {
        const { admin_id, application_number } = req.body;
        if (!admin_id || !application_number)
            return err(res, 'admin_id and application_number required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('APPLICATION_NUMBER', sql.VarChar(30), application_number)
            .input('ADMIN_ID',           sql.Int,         admin_id)
            .execute('RATION_CARD_APPROVE_PROCESS');

        return ok(res, result.recordset[0], 'Application approved — Ration Card created');
    } catch (e) { next(e); }
};

// ── REJECT ────────────────────────────────────────────────────
// POST /api/rc/apply/reject
// Body: { admin_id, application_number, reason }
const reject = async (req, res, next) => {
    try {
        const { admin_id, application_number, reason } = req.body;
        if (!admin_id || !application_number || !reason)
            return err(res, 'admin_id, application_number and reason required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('APPLICATION_NUMBER', sql.VarChar(30),      application_number)
            .input('ADMIN_ID',           sql.Int,               admin_id)
            .input('REASON',             sql.VarChar(sql.MAX),  reason)
            .execute('RATION_CARD_REJECT_PROCESS');

        return ok(res, result.recordset[0], 'Application rejected');
    } catch (e) { next(e); }
};

module.exports = { step1, step2, step3, uploadDoc, review, approve, reject };
