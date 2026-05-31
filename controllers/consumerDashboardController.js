const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');
const { generate, send } = require('../utils/otp');

const getConsumerDashboard = async (req, res, next) => {
    try {
        const { card_id } = req.query;

        if (!card_id) {
            return sendError(res, 'Card ID is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_ID', sql.Int, Number(card_id))
            .execute('CONSUMER_DASHBOARD_PROC');

        const card = result.recordsets[0]?.[0] || null;
        const members = result.recordsets[1] || [];
        const complaints = result.recordsets[2] || [];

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

        if (!card_number) {
            return sendError(res, 'Card number is required', 400);
        }

        const otp = generate();

        const ipAddress =
            req.headers['x-forwarded-for'] ||
            req.socket?.remoteAddress ||
            null;

        const pool = await poolPromise;

        const result = await pool.request()
            .input('RATION_CARD_NUMBER', sql.VarChar(30), String(card_number).trim())
            .input('OTP_CODE', sql.Char(6), otp)
            .input('IP_ADDRESS', sql.VarChar(45), ipAddress ? String(ipAddress) : null)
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

        if (!card_number) {
            return sendError(res, 'Card number is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_NUMBER', sql.VarChar(20), String(card_number).trim())
            .execute('CONSUMER_RATION_HISTORY_PROC');

        return sendSuccess(
            res,
            {
                distributions: result.recordsets[0] || [],
                items: result.recordsets[1] || []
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