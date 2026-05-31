const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');

function cleanString(value) {
  if (value === undefined || value === null) return null;
  const v = String(value).trim();
  return v.length ? v : null;
}

function cleanNumber(value) {
  if (value === undefined || value === null || value === '') return null;
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

function normalizeItemsJson(items) {
  if (!items) return null;

  if (typeof items === 'string') {
    return items;
  }

  if (Array.isArray(items)) {
    return JSON.stringify(items);
  }

  return null;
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
// GET STOCK OVERVIEW
// GET /api/depot/stock?depot_code=DPO000001&month=5&year=2026
// PROC: DEPOT_STOCK_OVERVIEW_PROC
// =====================================================
const getDepotStockOverview = async (req, res, next) => {
  try {
    const depotCode = cleanString(req.query.depot_code);
    const month = cleanNumber(req.query.month);
    const year = cleanNumber(req.query.year);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('MONTH', sql.TinyInt, month)
      .input('YEAR', sql.SmallInt, year)
      .execute('DEPOT_STOCK_OVERVIEW_PROC');

    return sendSuccess(res, result.recordset, 'Depot stock overview fetched');

  } catch (err) {
    logSqlError('DEPOT STOCK OVERVIEW SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// RECEIVE STOCK
// POST /api/depot/stock/receive
// PROC: DEPOT_STOCK_BULK_RECEIVE_PROC
// =====================================================
const receiveDepotStock = async (req, res, next) => {
  try {
    const {
      depot_code,
      items,
      warehouse_name,
      vehicle_number,
      bill_number,
      recorded_by_type,
      recorded_by_id,
      month,
      year
    } = req.body;

    const depotCode = cleanString(depot_code);
    const itemsJson = normalizeItemsJson(items);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    if (!itemsJson) {
      return sendError(res, 'Stock items are required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
  .input('DEPOT_CODE', sql.VarChar(30), depotCode)
  .input('ITEMS_JSON', sql.NVarChar(sql.MAX), itemsJson)
  .input('WAREHOUSE_NAME', sql.VarChar(150), cleanString(warehouse_name) || 'Main Warehouse')
  .input('VEHICLE_NUMBER', sql.VarChar(20), cleanString(vehicle_number))
  .input('BILL_NUMBER', sql.VarChar(50), cleanString(bill_number))
  .input('MONTH', sql.TinyInt, cleanNumber(month))
  .input('YEAR', sql.SmallInt, cleanNumber(year))
  .execute('DEPOT_STOCK_BULK_RECEIVE_PROC');

    return sendSuccess(res, result.recordset[0] || null, 'Stock received successfully');

  } catch (err) {
    logSqlError('DEPOT STOCK RECEIVE SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// DISTRIBUTION CARD LOOKUP
// POST /api/depot/distribution/lookup
// PROC: DEPOT_DISTRIBUTION_CARD_LOOKUP_PROC
// =====================================================
const distributionCardLookup = async (req, res, next) => {
  try {
    const { depot_code, card_number, month, year } = req.body;

    const depotCode = cleanString(depot_code);
    const cardNumber = cleanString(card_number);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    if (!cardNumber) {
      return sendError(res, 'Card number is required', 400);
    }

    const pool = await poolPromise;

   const result = await pool.request()
  .input('DEPOT_CODE', sql.VarChar(30), depotCode)
  .input('CARD_NUMBER', sql.VarChar(20), cardNumber)
  .input('MONTH', sql.TinyInt, cleanNumber(month))
  .input('YEAR', sql.SmallInt, cleanNumber(year))
  .execute('DEPOT_DISTRIBUTION_CARD_LOOKUP_PROC');

let card = null;
let members = [];
let entitlements = [];

if (result.recordsets[0]?.[0]?.MESSAGE === 'MONTHLY ENTITLEMENT GENERATED') {
  card = result.recordsets[1]?.[0] || null;
  members = result.recordsets[2] || [];
  entitlements = result.recordsets[3] || [];
} else {
  card = result.recordsets[0]?.[0] || null;
  members = result.recordsets[1] || [];
  entitlements = result.recordsets[2] || [];
}

return sendSuccess(res, {
  card,
  members,
  entitlements
}, 'Distribution card lookup fetched');

  } catch (err) {
    logSqlError('DISTRIBUTION LOOKUP SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// SEND OTP
// POST /api/depot/distribution/send-otp
// PROC: DEPOT_DISTRIBUTION_SEND_OTP_PROC
// =====================================================
const sendDistributionOtp = async (req, res, next) => {
  try {
    const { depot_code, card_number } = req.body;

    const depotCode = cleanString(depot_code);
    const cardNumber = cleanString(card_number);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    if (!cardNumber) {
      return sendError(res, 'Card number is required', 400);
    }

    const ipAddress =
      req.headers['x-forwarded-for'] ||
      req.socket?.remoteAddress ||
      null;

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('CARD_NUMBER', sql.VarChar(20), cardNumber)
      .input('IP_ADDRESS', sql.VarChar(45), cleanString(ipAddress))
      .execute('DEPOT_DISTRIBUTION_SEND_OTP_PROC');

    return sendSuccess(res, result.recordset[0] || null, 'Distribution OTP sent successfully');

  } catch (err) {
    logSqlError('DISTRIBUTION SEND OTP SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// VERIFY OTP
// POST /api/depot/distribution/verify-otp
// PROC: DEPOT_DISTRIBUTION_VERIFY_OTP_PROC
// =====================================================
const verifyDistributionOtp = async (req, res, next) => {
  try {
    const { depot_code, card_number, otp_code, ration_code } = req.body;

    const depotCode = cleanString(depot_code);
    const cardNumber = cleanString(card_number);
    const code = cleanString(otp_code) || cleanString(ration_code);

 if (!depotCode) {
  return sendError(res, 'Depot code is required', 400);
}

if (!cardNumber) {
  return sendError(res, 'Card number is required', 400);
}

if (!code) {
  return sendError(res, 'OTP or ration code is required', 400);
}

if (!/^\d{6}$/.test(code)) {
  return sendError(res, 'Valid 6 digit OTP or ration code is required', 400);
}

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('CARD_NUMBER', sql.VarChar(20), cardNumber)
      .input('OTP_CODE', sql.Char(6), code)
      .execute('DEPOT_DISTRIBUTION_VERIFY_OTP_PROC');

    return sendSuccess(res, result.recordset[0] || null, 'OTP verified successfully');

  } catch (err) {
    logSqlError('DISTRIBUTION VERIFY OTP SQL ERROR:', err);
    next(err);
  }
};
// =====================================================
// ISSUE RATION AFTER OTP VERIFY
// POST /api/depot/distribution/issue
// PROC: DEPOT_RATION_DISTRIBUTE_PROC
// =====================================================
const issueRation = async (req, res, next) => {
  try {
    const {
      depot_code,
      card_number,
      otp_code,
      ration_code,
      items,
      payment_mode,
      amount_paid,
      remarks,
      month,
      year
    } = req.body;

    const depotCode = cleanString(depot_code);
    const cardNumber = cleanString(card_number);
    const code = cleanString(otp_code) || cleanString(ration_code);
    const itemsJson = normalizeItemsJson(items);

   if (!depotCode) {
  return sendError(res, 'Depot code is required', 400);
}

if (!cardNumber) {
  return sendError(res, 'Card number is required', 400);
}

if (!code) {
  return sendError(res, 'OTP or ration code is required', 400);
}

if (!/^\d{6}$/.test(code)) {
  return sendError(res, 'Valid 6 digit OTP or ration code is required', 400);
}

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('CARD_NUMBER', sql.VarChar(20), cardNumber)
      .input('OTP_CODE', sql.Char(6), code)
      .input('ITEMS_JSON', sql.NVarChar(sql.MAX), itemsJson)
      .input('PAYMENT_MODE', sql.VarChar(20), cleanString(payment_mode) || 'cash')
      .input('AMOUNT_PAID', sql.Decimal(10, 2), cleanNumber(amount_paid))
      .input('REMARKS', sql.VarChar(sql.MAX), cleanString(remarks))
      .input('MONTH', sql.TinyInt, cleanNumber(month))
      .input('YEAR', sql.SmallInt, cleanNumber(year))
      .execute('DEPOT_RATION_DISTRIBUTE_PROC');

    return sendSuccess(res, result.recordset[0] || null, 'Ration distributed successfully');

  } catch (err) {
    logSqlError('RATION DISTRIBUTION SQL ERROR:', err);
    next(err);
  }
};
// =====================================================
// DISTRIBUTION HISTORY
// GET /api/depot/distribution/history?depot_code=DPO000001&month=5&year=2026
// PROC: DEPOT_DISTRIBUTION_HISTORY_PROC
// =====================================================
const getDepotDistributionHistory = async (req, res, next) => {
  try {
    const depotCode = cleanString(req.query.depot_code);
    const month = cleanNumber(req.query.month);
    const year = cleanNumber(req.query.year);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('MONTH', sql.TinyInt, month)
      .input('YEAR', sql.SmallInt, year)
      .execute('DEPOT_DISTRIBUTION_HISTORY_PROC');

    return sendSuccess(res, {
      distributions: result.recordsets[0] || [],
      items: result.recordsets[1] || []
    }, 'Depot distribution history fetched');

  } catch (err) {
    logSqlError('DEPOT DISTRIBUTION HISTORY SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STOCK LEDGER
// GET /api/depot/stock/ledger?depot_code=DPO000001
// PROC: DEPOT_STOCK_LEDGER_PROC
// =====================================================
const getDepotStockLedger = async (req, res, next) => {
  try {
    const depotCode = cleanString(req.query.depot_code);
    const commodityId = cleanNumber(req.query.commodity_id);
    const dateFrom = cleanString(req.query.date_from);
    const dateTo = cleanString(req.query.date_to);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('COMMODITY_ID', sql.SmallInt, commodityId)
      .input('DATE_FROM', sql.Date, dateFrom)
      .input('DATE_TO', sql.Date, dateTo)
      .execute('DEPOT_STOCK_LEDGER_PROC');

    return sendSuccess(res, result.recordset, 'Depot stock ledger fetched');

  } catch (err) {
    logSqlError('DEPOT STOCK LEDGER SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STOCK REQUEST
// POST /api/depot/stock/request
// PROC: DEPOT_STOCK_REQUEST_PROC
// =====================================================
const createDepotStockRequest = async (req, res, next) => {
  try {
    const {
      depot_code,
      commodity_id,
      requested_qty,
      reason,
      month,
      year
    } = req.body;

    const depotCode = cleanString(depot_code);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    if (!cleanNumber(commodity_id)) {
      return sendError(res, 'Commodity is required', 400);
    }

    if (!cleanNumber(requested_qty)) {
      return sendError(res, 'Requested quantity is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .input('COMMODITY_ID', sql.SmallInt, cleanNumber(commodity_id))
      .input('REQUESTED_QTY', sql.Decimal(10, 2), cleanNumber(requested_qty))
      .input('REASON', sql.VarChar(sql.MAX), cleanString(reason))
      .input('MONTH', sql.TinyInt, cleanNumber(month))
      .input('YEAR', sql.SmallInt, cleanNumber(year))
      .execute('DEPOT_STOCK_REQUEST_PROC');

    return sendSuccess(res, result.recordset[0] || null, 'Depot stock request submitted');

  } catch (err) {
    logSqlError('DEPOT STOCK REQUEST SQL ERROR:', err);
    next(err);
  }
};

// =====================================================
// STOCK REQUEST STATUS
// GET /api/depot/stock/request/status?depot_code=DPO000001
// PROC: DEPOT_STOCK_REQUEST_STATUS_PROC
// =====================================================
const getDepotStockRequestStatus = async (req, res, next) => {
  try {
    const depotCode = cleanString(req.query.depot_code);

    if (!depotCode) {
      return sendError(res, 'Depot code is required', 400);
    }

    const pool = await poolPromise;

    const result = await pool.request()
      .input('DEPOT_CODE', sql.VarChar(30), depotCode)
      .execute('DEPOT_STOCK_REQUEST_STATUS_PROC');

    return sendSuccess(res, result.recordset, 'Depot stock request status fetched');

  } catch (err) {
    logSqlError('DEPOT STOCK REQUEST STATUS SQL ERROR:', err);
    next(err);
  }
};

module.exports = {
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
};