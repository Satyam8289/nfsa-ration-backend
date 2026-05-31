// ==============================================================
// utils/response.js — Standard API Response Helpers
// ==============================================================

const sendSuccess = (res, data = null, message = 'SUCCESS', statusCode = 200) => {
    return res.status(statusCode).json({
        success: true,
        message,
        data
    });
};

const sendError = (res, message = 'SOMETHING WENT WRONG', statusCode = 500, errors = null) => {
    const response = {
        success: false,
        message
    };

    if (errors) {
        response.errors = errors;
    }

    return res.status(statusCode).json(response);
};

// Backward compatibility
const ok = sendSuccess;
const error = sendError;

module.exports = {
    sendSuccess,
    sendError,
    ok,
    error
};