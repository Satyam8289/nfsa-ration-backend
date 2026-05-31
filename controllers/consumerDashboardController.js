// ================================================================
//  controllers/consumerDashboardController.js
//  Consumer Dashboard + Ration OTP + Ration History
// ================================================================

const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');
const { generate, send } = require('../utils/otp');

/**
 * Render / proxy / browser ke x-forwarded-for header me multiple IP aa sakte hain:
 * "74.220.48.29, 10.0.0.1, 172.16.0.1"
 *
 * SQL proc me IP_ADDRESS usually VARCHAR(45) hota hai.
 * Agar full string bhej di, SQL Server TDS invalid length error de sakta hai.
 */
const getClientIp = (req) => {
    const forwarded = req.headers['x-forwarded-for'];

    let ip = Array.isArray(forwarded)
        ? forwarded[0]
        : forwarded || req.socket?.remoteAddress || '';

    ip = String(ip).split(',')[0].trim();

    return ip ? ip.substring(0, 45) : null;
};

const getConsumerDashboard = async (req, res, next) => {
    try {
        const { card_id } = req.query;

        if (!card_id || Number.isNaN(Number(card_id))) {
            return sendError(res, 'Card ID is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_ID', sql.Int, Number(card_id))
            .execute('CONSUMER_DASHBOARD_PROC');

        const card = result.recordsets?.[0]?.[0] || null;
        const members = result.recordsets?.[1] || [];
        const complaints = result.recordsets?.[2] || [];

        if (!card) {
            return sendError(res, 'Consumer dashboard data not found', 404);
        }

        return sendSuccess(
            res,
            {
                card,
                members,
                complaints
            },
            'Consumer dashboard data fetched'
        );

    } catch (err) {
        next(err);
    }
};

const generateConsumerRationOtp = async (req, res, next) => {
    try {
        const { card_number } = req.body;

        const cleanCardNumber = String(card_number || '').trim();

        if (!cleanCardNumber) {
            return sendError(res, 'Card number is required', 400);
        }

        if (cleanCardNumber.length > 30) {
            return sendError(res, 'Invalid card number', 400);
        }

        const otp = String(generate()).substring(0, 6);
        const ipAddress = getClientIp(req);

        const pool = await poolPromise;

        const result = await pool.request()
            .input('RATION_CARD_NUMBER', sql.VarChar(30), cleanCardNumber)
            .input('OTP_CODE', sql.Char(6), otp)
            .input('IP_ADDRESS', sql.VarChar(45), ipAddress)
            .execute('CONSUMER_RATION_OTP_SEND_PROC');

        const row = result.recordset?.[0];

        if (!row) {
            return sendError(res, 'Unable to generate ration OTP', 500);
        }

        await send(row.MOBILE, otp, 'DISTRIBUTION_AUTH');

        const isDemoMode = process.env.OTP_MODE !== 'live';

        return sendSuccess(
            res,
            {
                ration_otp: isDemoMode ? row.RATION_OTP : undefined,
                expires_at: row.EXPIRES_AT,
                mode: isDemoMode ? 'demo' : 'live'
            },
            isDemoMode
                ? 'Demo ration OTP generated successfully'
                : 'Ration OTP sent successfully'
        );

    } catch (err) {
        next(err);
    }
};

const getConsumerRationHistory = async (req, res, next) => {
    try {
        const { card_number } = req.query;

        const cleanCardNumber = String(card_number || '').trim();

        if (!cleanCardNumber) {
            return sendError(res, 'Card number is required', 400);
        }

        if (cleanCardNumber.length > 20) {
            return sendError(res, 'Invalid card number', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_NUMBER', sql.VarChar(20), cleanCardNumber)
            .execute('CONSUMER_RATION_HISTORY_PROC');

        return sendSuccess(
            res,
            {
                distributions: result.recordsets?.[0] || [],
                items: result.recordsets?.[1] || []
            },
            'Consumer ration history fetched'
        );

    } catch (err) {
        next(err);
    }
};

module.exports = {
    getConsumerDashboard,
    getConsumerRationHistory,
    generateConsumerRationOtp
};