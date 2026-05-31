// ================================================================
//  controllers/rcUpdateController.js
//  RC Update Request — Add Member (Submit / Approve / Reject)
// ================================================================
const { sql, poolPromise } = require('../config/db');
const { ok, err }          = require('../utils/response');

// ── SUBMIT ADD MEMBER REQUEST ──────────────────────────────────
// POST /api/rc/update/add-member
// Body: { input_details, relation, dob, aadhaar_number, card_number }
const addMemberRequest = async (req, res, next) => {
    try {
        const { input_details, relation, dob, aadhaar_number, card_number } = req.body;

        if (!card_number || !relation || !dob || !aadhaar_number || !input_details)
            return err(res, 'All fields required: input_details, relation, dob, aadhaar_number, card_number', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('INPUT_DETAILS',  sql.VarChar(sql.MAX), input_details)
            .input('RELATION',       sql.VarChar(150),     relation)
            .input('DOB',            sql.Date,             dob)
            .input('AADHAR_NUMBER',  sql.VarChar(12),      aadhaar_number)
            .input('CARD_NUMBER',    sql.VarChar(30),      card_number)
            .execute('RC_UPDATE_REQUEST_ADD_MEMBER_PROC');

        return ok(res, result.recordset[0], 'Add member request submitted');
    } catch (e) { next(e); }
};

// ── APPROVE ADD MEMBER REQUEST ─────────────────────────────────
// POST /api/rc/update/add-member/approve
// Body: { admin_id, update_number }
const addMemberApprove = async (req, res, next) => {
    try {
        const { admin_id, update_number } = req.body;
        if (!admin_id || !update_number)
            return err(res, 'admin_id and update_number required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('ADMIN_ID',      sql.Int,         admin_id)
            .input('UPDATE_NUMBER', sql.VarChar(30), update_number)
            .execute('RC_UPDATE_REQUEST_ADD_MEMBER_APPROVE_PROC');

        return ok(res, result.recordset[0], 'Member added successfully');
    } catch (e) { next(e); }
};

// ── REJECT ADD MEMBER REQUEST ──────────────────────────────────
// POST /api/rc/update/add-member/reject
// Body: { admin_id, update_number, admin_remarks }
const addMemberReject = async (req, res, next) => {
    try {
        const { admin_id, update_number, admin_remarks } = req.body;
        if (!admin_id || !update_number)
            return err(res, 'admin_id and update_number required', 400);

        const pool   = await poolPromise;
        const result = await pool.request()
            .input('ADMIN_ID',      sql.Int,          admin_id)
            .input('UPDATE_NUMBER', sql.VarChar(30),  update_number)
            .input('ADMIN_REMARKS', sql.VarChar(150), admin_remarks || null)
            .execute('RC_UPDATE_REQUEST_ADD_MEMBER_REJECT_PROC');

        return ok(res, result.recordset[0], 'Update request rejected');
    } catch (e) { next(e); }
};

module.exports = { addMemberRequest, addMemberApprove, addMemberReject };
