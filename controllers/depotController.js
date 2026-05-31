// ================================================================
//  controllers/depotController.js
//  Depot Application — Submit / Approve / Reject / List
// ================================================================
const path = require('path');
const { sql, poolPromise } = require('../config/db');
const { sendSuccess: ok, sendError: err } = require('../utils/response');

// ── SUBMIT DEPOT APPLICATION ───────────────────────────────────
// POST /api/depot/apply
const applyDepot = async (req, res, next) => {
  try {
  const {
  applicant_name,
  applicant_name_hindi,
  mobile,
  aadhaar_number,
  proposed_location,
  proposed_location_hindi,
  district_name,
  pincode,
  experience_years,
  expected_families
} = req.body;

   const files = req.files || {};

console.log('REQ BODY:', req.body);
console.log('REQ FILES:', req.files);

    if (
      !applicant_name ||
      !mobile ||
      !aadhaar_number ||
      !proposed_location ||
      !district_name ||
      !pincode
    ) {
      return err(res, 'Required fields missing', 400);
    }

    if (!/^[0-9]{10}$/.test(String(mobile))) {
      return err(res, 'Invalid mobile number', 400);
    }

    if (!/^[0-9]{12}$/.test(String(aadhaar_number))) {
      return err(res, 'Invalid Aadhaar number', 400);
    }

    if (!/^[0-9]{6}$/.test(String(pincode))) {
      return err(res, 'Invalid pincode', 400);
    }

    if (!files.aadhaar_doc || files.aadhaar_doc.length === 0) {
      return err(res, 'Aadhaar / ID Proof document required', 400);
    }

    if (!files.pan_doc || files.pan_doc.length === 0) {
      return err(res, 'PAN Card document required', 400);
    }

    if (!files.shop_doc || files.shop_doc.length === 0) {
      return err(res, 'Shop / Address Proof document required', 400);
    }

    const uploadedDocs = [];

    uploadedDocs.push({
      type: 'Aadhaar / ID Proof',
      file: files.aadhaar_doc[0]
    });

    uploadedDocs.push({
      type: 'PAN Card',
      file: files.pan_doc[0]
    });

    uploadedDocs.push({
      type: 'Shop / Address Proof',
      file: files.shop_doc[0]
    });

    if (files.noc_doc && files.noc_doc.length > 0) {
      uploadedDocs.push({
        type: 'NOC / Police Clearance',
        file: files.noc_doc[0]
      });
    }

    const documentsValue = uploadedDocs.map((doc) => {
      const relativePath = path
        .join('uploads', 'depot_docs', doc.file.filename)
        .replace(/\\/g, '/');

      return `${doc.type}::${relativePath}::${doc.file.originalname}`;
    }).join('|');

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APPLICANT_NAME', sql.VarChar(150), applicant_name)
      .input('APPLICANT_NAME_HINDI', sql.VarChar(150), applicant_name_hindi || applicant_name)
      .input('MOBILE_NO', sql.VarChar(10), mobile)
      .input('AADHAR_NUMBER', sql.VarChar(12), aadhaar_number)

      // SQL proc me spelling PROPROSED hai, isliye yahi input name rakhna hai
      .input('PROPROSED_LOCATION', sql.VarChar(sql.MAX), proposed_location)
      .input('PROPROSED_LOCATION_HINDI', sql.VarChar(sql.MAX), proposed_location_hindi || proposed_location)

      .input('DISTRICT_NAME', sql.VarChar(150), district_name)
.input('PINCODE', sql.Char(6), pincode)
.input('EXPERIENCE_YEARS', sql.Int, Number(experience_years) || 0)
.input('EXPECTED_FAMILIES', sql.Int, Number(expected_families) || 0)
.input('DOCUMENTS', sql.VarChar(sql.MAX), documentsValue)
.execute('DEPOT_APPLY_PROC');

    return ok(
      res,
      {
        ...result.recordset[0],
        documents: documentsValue
      },
      'Depot application submitted'
    );

  } catch (e) {
    next(e);
  }
};

// ── APPROVE DEPOT APPLICATION ──────────────────────────────────
// POST /api/depot/apply/approve
// Body: { app_number, admin_id, depot_name, depot_name_hi, capacity_kg }
const approveDepot = async (req, res, next) => {
  try {
    const {
      app_number,
      admin_id,
      depot_name,
      depot_name_hi,
      capacity_kg
    } = req.body;

    if (!app_number || !admin_id || !depot_name || !capacity_kg) {
      return err(res, 'app_number, admin_id, depot_name and capacity_kg required', 400);
    }

    if (!Number.isFinite(Number(capacity_kg)) || Number(capacity_kg) <= 0) {
      return err(res, 'Invalid capacity_kg', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APP_NUMBER', sql.VarChar(30), app_number)
      .input('ADMIN_ID', sql.Int, Number(admin_id))
      .input('DEPOT_NAME', sql.VarChar(150), depot_name)
      .input('DEPOT_NAME_HI', sql.VarChar(150), depot_name_hi || depot_name)
      .input('CAPACITY_KG', sql.Int, Number(capacity_kg))
      .execute('DEPOT_APPLY_APPROVE_PROCESS');

    return ok(res, result.recordset[0], 'Depot application approved');

  } catch (e) {
    next(e);
  }
};

// ── REJECT DEPOT APPLICATION ───────────────────────────────────
// POST /api/depot/apply/reject
// Body: { app_number, admin_id, admin_remark }
const rejectDepot = async (req, res, next) => {
  try {
    const {
      app_number,
      admin_id,
      admin_remark
    } = req.body;

    if (!app_number || !admin_id || !admin_remark) {
      return err(res, 'app_number, admin_id and admin_remark required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APP_NUMBER', sql.VarChar(30), app_number)
      .input('ADMIN_ID', sql.Int, Number(admin_id))
      .input('ADMIN_REMARK', sql.VarChar(sql.MAX), admin_remark)
      .execute('DEPOT_APPLY_REJECT_PROCESS');

    return ok(res, result.recordset[0], 'Depot application rejected');

  } catch (e) {
    next(e);
  }
};

// ── LIST DEPOT APPLICATIONS ───────────────────────────────────
// GET /api/depot/apply/list
const listDepotApplications = async (req, res, next) => {
  try {
    const pool = await poolPromise;

    const result = await pool.request().query(`
      SELECT
          da.dapp_id,
          da.app_number,
          da.applicant_name,
          da.applicant_name_hi,
          da.mobile,
          da.aadhaar_number,
          da.proposed_location,
          da.proposed_location_hi,
          da.district_id,
          d.district_name,
          da.pincode,
          da.experience_years,
          da.expected_families,
          da.documents,
          da.status,
          da.admin_remark,
          da.approved_depot_id,
          da.applied_at,
          da.reviewed_at,
          da.reviewed_by
      FROM depot_applications da
      LEFT JOIN districts d
          ON da.district_id = d.district_id
      ORDER BY da.applied_at DESC;
    `);

    return ok(res, result.recordset, 'Depot applications fetched');

  } catch (e) {
    next(e);
  }
};

// ── DEPOT COMPLAINT / ADMIN REQUEST ───────────────────────────
// POST /api/depot/complaint-request
const fileDepotComplaintRequest = async (req, res, next) => {
  try {
    const {
      depot_code,
      request_type,
      details,
      date_of_issue,
      priority
    } = req.body;

    if (!depot_code) {
      return err(res, 'Depot code missing', 400);
    }

    if (!request_type) {
      return err(res, 'Request type missing', 400);
    }

    if (!details || String(details).trim().length < 5) {
      return err(res, 'Details required', 400);
    }

    if (!date_of_issue) {
      return err(res, 'Date of issue missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depot_code)
      .input('REQUEST_TYPE', sql.VarChar(150), request_type)
      .input('DETAILS', sql.VarChar(sql.MAX), details)
      .input('DATE_OF_ISSUE', sql.Date, date_of_issue)
      .input('PRIORITY', sql.VarChar(20), priority || 'medium')
      .execute('DEPOT_COMPLAINT_REQUEST_PROC');

    return ok(
      res,
      result.recordset[0],
      'Request submitted successfully'
    );

  } catch (e) {
    next(e);
  }
};

// ── DEPOT COMPLAINT / ADMIN REQUEST STATUS LIST ───────────────
// GET /api/depot/complaint-request/my?depot_code=...
const listMyDepotComplaintRequests = async (req, res, next) => {
  try {
    const depot_code = req.query.depot_code;

    if (!depot_code) {
      return err(res, 'Depot code missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depot_code)
      .query(`
        SELECT
            c.complaint_number,
            c.depot_id,
            d.depot_code,
            c.category,
            c.subject,
            c.description,
            c.status,
            c.priority,
            c.resolution_note,
            c.filed_at,
            c.resolved_at,
            c.updated_at
        FROM complaints c
        INNER JOIN depots d
            ON c.depot_id = d.depot_id
        WHERE d.depot_code = @DEPOT_CODE
          AND c.card_id IS NULL
          AND c.complaint_number LIKE 'DREQ%'
        ORDER BY c.filed_at DESC;
      `);

    return ok(res, result.recordset, 'Depot request status fetched');

  } catch (e) {
    next(e);
  }
};


// ── ADMIN: LIST ALL DEPOT REQUESTS FROM COMPLAINTS TABLE ───────
// GET /api/depot/complaint-request/all
const listAllDepotComplaintRequests = async (req, res, next) => {
  try {
    const pool = await poolPromise;

    const result = await pool.request().query(`
      SELECT
          c.complaint_id,
          c.complaint_number,
          c.card_id,
          c.depot_id,
          d.depot_code,
          d.depot_name,
          d.owner_name,
          c.complainant_name,
          c.followup_mobile,
          c.category,
          c.subject,
          c.description,
          c.status,
          c.priority,
          c.assigned_to,
          c.resolution_note,
          c.filed_at,
          c.resolved_at,
          c.updated_at
      FROM complaints c
      INNER JOIN depots d
          ON c.depot_id = d.depot_id
      WHERE c.complaint_number LIKE 'DREQ%'
      ORDER BY c.filed_at DESC;
    `);

    return ok(res, result.recordset, 'Depot requests fetched');

  } catch (e) {
    next(e);
  }
};


// ── ADMIN: REPLY / RESOLVE DEPOT REQUEST ───────────────────────
// POST /api/depot/complaint-request/reply
// ── ADMIN: REPLY / RESOLVE DEPOT REQUEST ───────────────────────
// POST /api/depot/complaint-request/reply
const replyDepotComplaintRequest = async (req, res, next) => {
  try {
    const {
      complaint_number,
      admin_id,
      resolution_note,
      status
    } = req.body;

    if (!complaint_number) {
      return err(res, 'Complaint number missing', 400);
    }

    if (!admin_id) {
      return err(res, 'Admin ID missing', 400);
    }

    if (!resolution_note || String(resolution_note).trim().length < 3) {
      return err(res, 'Resolution note required', 400);
    }

    const cleanStatus = String(status || '').toLowerCase();

    const finalStatus = ['in_progress', 'resolved', 'closed'].includes(cleanStatus)
      ? cleanStatus
      : 'resolved';

    const pool = await poolPromise;

    const result = await pool.request()
      .input('COMPLAINT_NUMBER', sql.VarChar(30), complaint_number)
      .input('ADMIN_ID', sql.Int, Number(admin_id))
      .input('RESOLUTION_NOTE', sql.VarChar(sql.MAX), resolution_note)
      .input('STATUS', sql.VarChar(20), finalStatus)
      .execute('DEPOT_COMPLAINT_REPLY_PROC');

    return ok(res, result.recordset[0], 'Depot request updated');

  } catch (e) {
    next(e);
  }
};
module.exports = {
  applyDepot,
  approveDepot,
  rejectDepot,
  listDepotApplications,

  fileDepotComplaintRequest,
  listMyDepotComplaintRequests,
  listAllDepotComplaintRequests,
  replyDepotComplaintRequest
};