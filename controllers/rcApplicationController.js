const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');

// =====================================================
// Helpers
// =====================================================
function cleanString(value) {
  if (value === undefined || value === null) return null;
  const v = String(value).trim();
  return v.length ? v : null;
}

function cleanAadhaar(value) {
  if (value === undefined || value === null) return null;
  return String(value).replace(/\s/g, '').trim();
}

function normalizeGender(value) {
  const gender = cleanString(value);

  if (gender === 'O') return 'Other';
  if (gender === 'other') return 'Other';
  if (gender === 'Male') return 'M';
  if (gender === 'Female') return 'F';

  return gender;
}

function logSqlError(label, err) {
  console.error(label, {
    message: err.message,
    number: err.number,
    state: err.state,
    class: err.class,
    lineNumber: err.lineNumber,
    procedure: err.procedure,
    serverName: err.serverName,
    originalError: err.originalError
  });
}

// =====================================================
// STEP 1 — Applicant / Head details
// PROC: RC_APP_STEP1_PROC
// =====================================================
const saveStep1 = async (req, res, next) => {
  try {
    const {
      category,
      name_hi,
      name_en,
      dob,
      gender,
      aadhaar,
      mobile,
      email,
      caste_category,
      annual_income,
      occupation,
      bank_account,
      ifsc_code,
      bank_name
    } = req.body;

    const cleanPayload = {
      category: cleanString(category),
      name_hi: cleanString(name_hi),
      name_en: cleanString(name_en),
      dob: cleanString(dob),
      gender: normalizeGender(gender),
      aadhaar: cleanAadhaar(aadhaar),
      mobile: cleanString(mobile),
      email: cleanString(email),
      caste_category: cleanString(caste_category),
      annual_income:
        annual_income === undefined || annual_income === null || annual_income === ''
          ? null
          : Number(annual_income),
      occupation: cleanString(occupation),
      bank_account: cleanString(bank_account),
      ifsc_code: cleanString(ifsc_code),
      bank_name: cleanString(bank_name)
    };

    if (
      !cleanPayload.category ||
      !cleanPayload.name_en ||
      !cleanPayload.dob ||
      !cleanPayload.gender ||
      !cleanPayload.aadhaar ||
      !cleanPayload.mobile
    ) {
      return sendError(res, 'Required fields missing in step 1', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('CATEGORY', sql.VarChar(10), cleanPayload.category)
      .input('NAME_HI', sql.VarChar(150), cleanPayload.name_hi)
      .input('NAME_EN', sql.VarChar(150), cleanPayload.name_en)
      .input('DOB', sql.Date, cleanPayload.dob)
      .input('GENDER', sql.VarChar(10), cleanPayload.gender)
      .input('AADHAAR', sql.Char(12), cleanPayload.aadhaar)
      .input('MOBILE', sql.Char(10), cleanPayload.mobile)
      .input('EMAIL', sql.VarChar(150), cleanPayload.email)
      .input('CASTE_CATEGORY', sql.VarChar(20), cleanPayload.caste_category)
      .input('ANNUAL_INCOME', sql.Decimal(10, 2), cleanPayload.annual_income)
      .input('OCCUPATION', sql.VarChar(50), cleanPayload.occupation)
      .input('BANK_ACCOUNT', sql.VarChar(20), cleanPayload.bank_account)
      .input('IFSC_CODE', sql.VarChar(11), cleanPayload.ifsc_code)
      .input('BANK_NAME', sql.VarChar(100), cleanPayload.bank_name)
      .execute('RC_APP_STEP1_PROC');

    return sendSuccess(res, result.recordset[0], 'Step 1 saved');

  } catch (err) {
    logSqlError('STEP 1 SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STEP 2 — Address + depot + old card
// PROC: RC_APP_STEP2_PROC
// =====================================================
const saveStep2 = async (req, res, next) => {
  try {
    const {
      app_number,
      state_name,
      district_name,
      tehsil,
      village,
      panchayat,
      pincode,
      address,
      area_type,
      depot_code,
      old_ration_card_number,
      reason
    } = req.body;

    const cleanPayload = {
      app_number: cleanString(app_number),
      state_name: cleanString(state_name),
      district_name: cleanString(district_name),
      tehsil: cleanString(tehsil),
      village: cleanString(village),
      panchayat: cleanString(panchayat),
      pincode: cleanString(pincode),
      address: cleanString(address),
      area_type: cleanString(area_type),
      depot_code: cleanString(depot_code),
      old_ration_card_number: cleanString(old_ration_card_number),
      reason: cleanString(reason) || 'New ration card application'
    };

    if (
      !cleanPayload.app_number ||
      !cleanPayload.district_name ||
      !cleanPayload.pincode ||
      !cleanPayload.address ||
      !cleanPayload.depot_code
    ) {
      return sendError(res, 'Required fields missing in step 2', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APP_NUMBER', sql.VarChar(20), cleanPayload.app_number)
      .input('STATE_NAME', sql.VarChar(50), cleanPayload.state_name)
      .input('DISTRICT_NAME', sql.VarChar(50), cleanPayload.district_name)
      .input('TEHSIL', sql.VarChar(50), cleanPayload.tehsil)
      .input('VILLAGE', sql.VarChar(150), cleanPayload.village)
      .input('PANCHAYAT', sql.VarChar(50), cleanPayload.panchayat)
      .input('PINCODE', sql.Char(6), cleanPayload.pincode)
      .input('ADRESS', sql.VarChar(sql.MAX), cleanPayload.address)
      .input('AREA_TYPE', sql.VarChar(10), cleanPayload.area_type)
      .input('DEPOT_CODE', sql.VarChar(30), cleanPayload.depot_code)
      .input('OLD_RATION_CARD_NUMBER', sql.VarChar(30), cleanPayload.old_ration_card_number)
      .input('REASON', sql.VarChar(sql.MAX), cleanPayload.reason)
      .execute('RC_APP_STEP2_PROC');

    return sendSuccess(res, result.recordset[0], 'Step 2 saved');

  } catch (err) {
    logSqlError('STEP 2 SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STEP 3 — Family members
// PROC: RC_APP_STEP3_PROC
// =====================================================
const saveStep3 = async (req, res, next) => {
  try {
    const {
      app_number,
      head_name,
      head_name_hi,
      head_dob,
      head_gender,
      head_aadhaar,
      members
    } = req.body;

    const cleanPayload = {
      app_number: cleanString(app_number),
      head_name: cleanString(head_name),
      head_name_hi: cleanString(head_name_hi),
      head_dob: cleanString(head_dob),
      head_gender: normalizeGender(head_gender),
      head_aadhaar: cleanAadhaar(head_aadhaar),
      members: Array.isArray(members) ? members : []
    };

    if (!cleanPayload.app_number || !cleanPayload.head_name || !cleanPayload.head_gender) {
      return sendError(res, 'Required fields missing in step 3', 400);
    }

    const cleanMembers = cleanPayload.members
      .map((m) => ({
        name: cleanString(m.name),
        name_hi: cleanString(m.name_hi) || cleanString(m.name),
        dob: cleanString(m.dob),
        gender: normalizeGender(m.gender),
        relation: cleanString(m.relation),
        aadhaar: cleanAadhaar(m.aadhaar) || ''
      }))
      .filter((m) => m.name && m.gender && m.relation);

    const membersJson = cleanMembers.length > 0
      ? JSON.stringify(cleanMembers)
      : null;

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APP_NUMBER', sql.VarChar(20), cleanPayload.app_number)
      .input('HEAD_NAME', sql.VarChar(150), cleanPayload.head_name)
      .input('HEAD_NAME_HI', sql.VarChar(150), cleanPayload.head_name_hi)
      .input('HEAD_DOB', sql.Date, cleanPayload.head_dob)
      .input('HEAD_GENDER', sql.VarChar(10), cleanPayload.head_gender)
      .input('HEAD_AADHAAR', sql.Char(12), cleanPayload.head_aadhaar)
      .input('MEMBERS_JSON', sql.NVarChar(sql.MAX), membersJson)
      .execute('RC_APP_STEP3_PROC');

    return sendSuccess(res, result.recordset[0], 'Step 3 saved');

  } catch (err) {
    logSqlError('STEP 3 SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STEP 4 — Document upload / final submit
// PROC: RC_APP_DOC_UPLOAD_PROC
// Route: POST /api/rc/apply/upload-doc
// multipart/form-data
// =====================================================
const saveDocument = async (req, res, next) => {
  try {
    const {
      app_number,
      doc_type,
      is_final
    } = req.body;

    const cleanPayload = {
      app_number: cleanString(app_number),
      doc_type: cleanString(doc_type),
      is_final:
        is_final === true ||
        is_final === 'true' ||
        is_final === '1' ||
        is_final === 1
    };

    if (!cleanPayload.app_number) {
      return sendError(res, 'Application number missing', 400);
    }

    if (!cleanPayload.doc_type) {
      return sendError(res, 'Document type missing', 400);
    }

    let filePath = null;
    let fileName = null;
    let fileSize = null;

    if (req.file) {
      filePath = req.file.path.replace(/\\/g, '/');
      fileName = req.file.originalname;
      fileSize = req.file.size;
    }

    if (cleanPayload.is_final && !filePath) {
      filePath = 'FINAL_SUBMIT';
      fileName = 'FINAL_SUBMIT';
      fileSize = 0;
    }

    if (!filePath) {
      return sendError(res, 'File is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APP_NUMBER', sql.VarChar(20), cleanPayload.app_number)
      .input('DOC_TYPE', sql.VarChar(20), cleanPayload.doc_type)
      .input('FILE_PATH', sql.VarChar(500), filePath)
      .input('FILE_NAME', sql.VarChar(255), fileName)
      .input('FILE_SIZE', sql.Int, fileSize)
      .input('IS_FINAL', sql.Bit, cleanPayload.is_final ? 1 : 0)
      .execute('RC_APP_DOC_UPLOAD_PROC');

    return sendSuccess(
      res,
      result.recordset[0],
      cleanPayload.is_final ? 'Application submitted' : 'Document uploaded'
    );

  } catch (err) {
    logSqlError('DOCUMENT SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// MARK APPLICATION AS REVIEWED
// PROC: RATION_CARD_REVIEW_PROCESS
// Route: POST /api/rc/apply/review
// =====================================================
const markReviewed = async (req, res, next) => {
  try {
    const { admin_id, app_number } = req.body;

    const cleanPayload = {
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),

      app_number: cleanString(app_number)
    };

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.app_number) {
      return sendError(res, 'Application number missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .input('APPLICATION_NUMBER', sql.VarChar(30), cleanPayload.app_number)
      .execute('RATION_CARD_REVIEW_PROCESS');

    return sendSuccess(
      res,
      result.recordset[0],
      'Application reviewed successfully'
    );

  } catch (err) {
    logSqlError('REVIEW APPLICATION SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// APPROVE APPLICATION
// PROC: RATION_CARD_APPROVE_PROCESS
// Route: POST /api/rc/apply/approve
// =====================================================
const approveApplication = async (req, res, next) => {
  try {
    const { admin_id, app_number } = req.body;

    const cleanPayload = {
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),

      app_number: cleanString(app_number)
    };

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.app_number) {
      return sendError(res, 'Application number missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APPLICATION_NUMBER', sql.VarChar(30), cleanPayload.app_number)
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .execute('RATION_CARD_APPROVE_PROCESS');

    return sendSuccess(
      res,
      result.recordset[0],
      'Application approved successfully'
    );

  } catch (err) {
    logSqlError('APPROVE APPLICATION SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// REJECT APPLICATION
// PROC: RATION_CARD_REJECT_PROCESS
// Route: POST /api/rc/apply/reject
// =====================================================
const rejectApplication = async (req, res, next) => {
  try {
    const { admin_id, app_number, reason, rejection_reason } = req.body;

    const cleanPayload = {
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),

      app_number: cleanString(app_number),
      reason: cleanString(reason) || cleanString(rejection_reason)
    };

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.app_number) {
      return sendError(res, 'Application number missing', 400);
    }

    if (!cleanPayload.reason) {
      return sendError(res, 'Rejection reason missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APPLICATION_NUMBER', sql.VarChar(30), cleanPayload.app_number)
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .input('REASON', sql.VarChar(sql.MAX), cleanPayload.reason)
      .execute('RATION_CARD_REJECT_PROCESS');

    return sendSuccess(
      res,
      result.recordset[0],
      'Application rejected successfully'
    );

  } catch (err) {
    logSqlError('REJECT APPLICATION SQL ERROR:', err);
    next(err);
  }
};


// =====================================================
// GET APPLICATION FULL DETAILS FOR ADMIN VIEW
// PROC: RC_APP_DETAIL_FOR_ADMIN_PROC
// Route: GET /api/rc/apply/details?app_number=...
// =====================================================
const getApplicationDetails = async (req, res, next) => {
  try {
    const { app_number } = req.query;

    const cleanPayload = {
      app_number: cleanString(app_number)
    };

    if (!cleanPayload.app_number) {
      return sendError(res, 'Application number missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('APPLICATION_NUMBER', sql.VarChar(30), cleanPayload.app_number)
      .execute('RC_APP_DETAIL_FOR_ADMIN_PROC');

    const application = result.recordsets[0]?.[0] || null;
    const members = result.recordsets[1] || [];
    const documents = result.recordsets[2] || [];

    if (!application) {
      return sendError(res, 'Application not found', 404);
    }

    return sendSuccess(
      res,
      {
        application,
        members,
        documents
      },
      'Application details fetched'
    );

  } catch (err) {
    logSqlError('APPLICATION DETAILS SQL ERROR:', err);
    next(err);
  }
};


// =====================================================
// LIST RC UPDATE REQUESTS FOR ADMIN
// Route: GET /api/rc/update/list
// =====================================================
const listRCUpdateRequests = async (req, res, next) => {
  try {
    const pool = await poolPromise;

    const result = await pool.request().query(`
      SELECT
          r.update_id,
          r.update_number,
          r.card_id,
          r.card_number,
          r.mobile,
          r.update_type,
          r.update_type_hi,
          r.update_type_en,
          r.detail,
          r.detail_hi,
          r.doc_path,
          r.status,
          r.admin_remark,
          r.requested_at,
          r.reviewed_at,
          r.reviewed_by,
          rc.head_name,
          rc.head_name_hi,
          rc.card_category
      FROM rc_update_requests r
      LEFT JOIN ration_cards rc
          ON r.card_id = rc.card_id
      ORDER BY r.requested_at DESC;
    `);

    return sendSuccess(
      res,
      result.recordset,
      'RC update requests fetched'
    );

  } catch (err) {
    logSqlError('RC UPDATE REQUEST LIST SQL ERROR:', err);
    next(err);
  }
};


// =====================================================
// APPROVE ADD MEMBER UPDATE REQUEST
// Route: POST /api/rc/update/add-member/approve
// PROC: RC_UPDATE_REQUEST_ADD_MEMBER_APPROVE_PROC
// =====================================================
const approveAddMemberUpdateRequest = async (req, res, next) => {
  try {
    const { admin_id, update_number } = req.body;

    const cleanPayload = {
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),

      update_number: cleanString(update_number)
    };

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.update_number) {
      return sendError(res, 'Update number missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .input('UPDATE_NUMBER', sql.VarChar(30), cleanPayload.update_number)
      .execute('RC_UPDATE_REQUEST_ADD_MEMBER_APPROVE_PROC');

    return sendSuccess(
      res,
      result.recordset[0],
      'Add member request approved successfully'
    );

  } catch (err) {
    logSqlError('APPROVE ADD MEMBER UPDATE REQUEST SQL ERROR:', err);
    next(err);
  }
};


// =====================================================
// REJECT ADD MEMBER UPDATE REQUEST
// Route: POST /api/rc/update/add-member/reject
// PROC: RC_UPDATE_REQUEST_ADD_MEMBER_REJECT_PROC
// =====================================================
const rejectAddMemberUpdateRequest = async (req, res, next) => {
  try {
    const { admin_id, update_number, admin_remarks } = req.body;

    const cleanPayload = {
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),

      update_number: cleanString(update_number),
      admin_remarks: cleanString(admin_remarks)
    };

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.update_number) {
      return sendError(res, 'Update number missing', 400);
    }

    if (!cleanPayload.admin_remarks) {
      return sendError(res, 'Rejection reason missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .input('UPDATE_NUMBER', sql.VarChar(30), cleanPayload.update_number)
      .input('ADMIN_REMARKS', sql.VarChar(500), cleanPayload.admin_remarks)
      .execute('RC_UPDATE_REQUEST_ADD_MEMBER_REJECT_PROC');

    return sendSuccess(
      res,
      result.recordset[0],
      'Add member request rejected successfully'
    );

  } catch (err) {
    logSqlError('REJECT ADD MEMBER UPDATE REQUEST SQL ERROR:', err);
    next(err);
  }
};

module.exports = {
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
};