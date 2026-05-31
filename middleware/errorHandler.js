const { sendError } = require('../utils/response');

const SQL_ERROR_MESSAGES = {
    50001: { msg: 'Ration card not found', status: 404 },
    50002: { msg: 'Ration card is suspended', status: 403 },
    50003: { msg: 'Invalid input provided', status: 400 },
    50004: { msg: 'Invalid mobile number', status: 400 },
    50005: { msg: 'Invalid OTP', status: 400 },
    50006: { msg: 'Card number or mobile is incorrect', status: 401 },
    50007: { msg: 'OTP expired or already used', status: 401 },
    50008: { msg: 'Depot not found', status: 404 },
    50009: { msg: 'Depot is suspended or closed', status: 403 },
    50010: { msg: 'Admin not found or inactive', status: 401 },
    50011: { msg: 'Login failed, please try again', status: 500 },

    50100: { msg: 'Invalid application data', status: 400 },
    50101: { msg: 'Aadhaar already has an active RC', status: 409 },
    50102: { msg: 'Aadhaar already has a pending application', status: 409 },
    50103: { msg: 'Aadhaar is blacklisted', status: 403 },
    50104: { msg: 'Invalid mobile number', status: 400 },
    50105: { msg: 'Invalid Aadhaar number', status: 400 },
    50106: { msg: 'Invalid pincode', status: 400 },
    50107: { msg: 'Application not found', status: 404 },
    50108: { msg: 'Application already processed', status: 409 },
    50109: { msg: 'District not found', status: 404 },
    50110: { msg: 'Member Aadhaar already exists', status: 409 },
    50111: { msg: 'Invalid document type', status: 400 },
    50112: { msg: 'Application not in correct step', status: 400 },

    13001: { msg: 'Invalid complaint category', status: 400 },
    13002: { msg: 'Invalid category type', status: 400 },
    13003: { msg: 'Invalid subject', status: 400 },
    13004: { msg: 'Invalid description', status: 400 },
    13005: { msg: 'Invalid follow-up mobile number', status: 400 },
    13006: { msg: 'Invalid ration card', status: 404 },

    14001: { msg: 'Invalid complaint number', status: 400 },
    14002: { msg: 'Invalid admin ID', status: 400 },
    14003: { msg: 'Complaint not found', status: 404 },
    14004: { msg: 'Admin not found or inactive', status: 401 },
    14005: { msg: 'Update failed', status: 500 },

    15001: { msg: 'Invalid card ID', status: 400 },
    15002: { msg: 'Ration card not found', status: 404 }
};

const errorHandler = (err, req, res, next) => {
    console.error('❌ Error:', err.message || err);

    if (res.headersSent) {
        return next(err);
    }

    if (err.number && SQL_ERROR_MESSAGES[err.number]) {
        const { msg, status } = SQL_ERROR_MESSAGES[err.number];
        return sendError(res, msg, status);
    }

    if (err.number === 2627 || err.number === 2601) {
        return sendError(res, 'Duplicate entry — record already exists', 409);
    }

    if (err.number === 547) {
        return sendError(res, 'Related record not found', 400);
    }

    return sendError(res, err.message || 'Internal server error', 500);
};

module.exports = errorHandler;