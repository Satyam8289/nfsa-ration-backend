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
// FILE COMPLAINT
// PROC: USER_COMPLAINT_FILE_PROC
// Route: POST /api/complaints/file
// =====================================================
const fileComplaint = async (req, res, next) => {
  try {
    const {
      category,
      subject,
      description,
      follow_up_mobile,
      followup_mobile,
      card_number
    } = req.body;

    const cleanPayload = {
      category: cleanString(category),
      subject: cleanString(subject),
      description: cleanString(description),
      follow_up_mobile: cleanString(follow_up_mobile) || cleanString(followup_mobile),
      card_number: cleanString(card_number)
    };

    if (!cleanPayload.card_number) {
      return sendError(res, 'Card number missing', 400);
    }

    if (!cleanPayload.category) {
      return sendError(res, 'Complaint category missing', 400);
    }

    if (!cleanPayload.subject) {
      return sendError(res, 'Complaint subject missing', 400);
    }

    if (!cleanPayload.description) {
      return sendError(res, 'Complaint description missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('CATEGORY', sql.VarChar(30), cleanPayload.category)
      .input('SUBJECT', sql.VarChar(255), cleanPayload.subject)
      .input('DESCRIPTION', sql.VarChar(sql.MAX), cleanPayload.description)
      .input('FOLLOW_UP_MOBILE', sql.VarChar(10), cleanPayload.follow_up_mobile)
      .input('CARD_NUMBER', sql.VarChar(20), cleanPayload.card_number)
      .execute('USER_COMPLAINT_FILE_PROC');

    return sendSuccess(
      res,
      result.recordset[0],
      'Complaint filed successfully'
    );

  } catch (err) {
    logSqlError('FILE COMPLAINT SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// RESOLVE COMPLAINT
// PROC: USER_COMPLAINT_APPROVE_PROC
// Route: POST /api/complaints/resolve
// =====================================================
const resolveComplaint = async (req, res, next) => {
  try {
    const {
      complaint_number,
      admin_id,
      admin_reply,
      resolution_note
    } = req.body;

    const cleanPayload = {
      complaint_number: cleanString(complaint_number),
      admin_id:
        admin_id === undefined || admin_id === null || admin_id === ''
          ? null
          : Number(admin_id),
      admin_reply: cleanString(admin_reply) || cleanString(resolution_note)
    };

    if (!cleanPayload.complaint_number) {
      return sendError(res, 'Complaint number missing', 400);
    }

    if (!cleanPayload.admin_id) {
      return sendError(res, 'Admin ID missing', 400);
    }

    if (!cleanPayload.admin_reply) {
      return sendError(res, 'Admin reply missing', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('COMPLAINT_NUMBER', sql.VarChar(30), cleanPayload.complaint_number)
      .input('ADMIN_ID', sql.Int, cleanPayload.admin_id)
      .input('ADMIN_REPLY', sql.VarChar(sql.MAX), cleanPayload.admin_reply)
      .execute('USER_COMPLAINT_APPROVE_PROC');

    return sendSuccess(
      res,
      result.recordset[0],
      'Complaint resolved successfully'
    );

  } catch (err) {
    logSqlError('RESOLVE COMPLAINT SQL ERROR:', err);
    next(err);
  }
};

module.exports = {
  fileComplaint,
  resolveComplaint
};