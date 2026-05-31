// ================================================================
//  controllers/authController.js
//  RC Status Check + Consumer / Depot / Admin Login (OTP)
// ================================================================

const { sql, poolPromise } = require('../config/db');
const { generate, send } = require('../utils/otp');
const { ok, err } = require('../utils/response');

const buildOtpResponse = (mobile, otp) => {
    const isDemoMode = process.env.OTP_MODE !== 'live';

    return {
        data: {
            mobile,
            otp: isDemoMode ? otp : undefined,
            mode: isDemoMode ? 'demo' : 'live'
        },
        message: isDemoMode
            ? 'Demo OTP generated successfully'
            : 'OTP sent successfully'
    };
};

// ── RC STATUS CHECK ────────────────────────────────────────────
// GET /api/rc/status?card_number=RC2026000001
const checkRCStatus = async (req, res, next) => {
    try {
        const { card_number } = req.query;

        if (!card_number?.trim()) {
            return err(res, 'card_number is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_NUMBER', sql.VarChar(20), card_number.trim())
            .execute('RC_STATUS_CHK');

        if (!result.recordset.length) {
            return err(res, 'Card not found', 404);
        }

        return ok(res, result.recordset[0], 'RC status fetched');

    } catch (e) {
        next(e);
    }
};

// ── CONSUMER — SEND OTP ────────────────────────────────────────
// POST /api/auth/consumer/send-otp   {card_number, mobile}
const consumerSendOTP = async (req, res, next) => {
    try {
        const { card_number, mobile } = req.body;

        if (!card_number || !mobile) {
            return err(res, 'card_number and mobile required', 400);
        }

        const otp = generate();
        const cleanMobile = String(mobile).trim();

        const pool = await poolPromise;

        await pool.request()
            .input('CARD_NUMBER', sql.VarChar(20), String(card_number).trim())
            .input('MOBILE', sql.Char(10), cleanMobile)
            .input('OTP_CODE', sql.Char(6), otp)
            .execute('LOGIN_OTP_SEND_PROC');

        await send(cleanMobile, otp, 'CONSUMER_LOGIN');

        const response = buildOtpResponse(cleanMobile, otp);

        return ok(res, response.data, response.message);

    } catch (e) {
        next(e);
    }
};

// ── CONSUMER — VERIFY OTP (LOGIN) ─────────────────────────────
// POST /api/auth/consumer/verify-otp   {card_number, mobile, otp}
const consumerVerifyOTP = async (req, res, next) => {
    try {
        const { card_number, mobile, otp } = req.body;

        if (!card_number || !mobile || !otp) {
            return err(res, 'card_number, mobile, otp required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('CARD_NUMBER', sql.VarChar(20), String(card_number).trim())
            .input('MOBILE', sql.Char(10), String(mobile).trim())
            .input('OTP_CODE', sql.Char(6), String(otp).trim())
            .execute('CONSUMER_LOGIN_PROC');

        return ok(res, result.recordset[0], 'Login successful');

    } catch (e) {
        next(e);
    }
};

// ── DEPOT — SEND OTP ───────────────────────────────────────────
// POST /api/auth/depot/send-otp   {depot_code, mobile}
const depotSendOTP = async (req, res, next) => {
    try {
        const { depot_code, mobile } = req.body;

        if (!depot_code || !mobile) {
            return err(res, 'depot_code and mobile required', 400);
        }

        const otp = generate();
        const cleanMobile = String(mobile).trim();

        const pool = await poolPromise;

        await pool.request()
            .input('DEPOT_CODE', sql.VarChar(20), String(depot_code).trim())
            .input('MOBILE', sql.Char(10), cleanMobile)
            .input('OTP_CODE', sql.Char(6), otp)
            .execute('DEPOT_OTP_SEND_PROC');

        await send(cleanMobile, otp, 'DEPOT_LOGIN');

        const response = buildOtpResponse(cleanMobile, otp);

        return ok(res, response.data, response.message);

    } catch (e) {
        next(e);
    }
};

// ── DEPOT — VERIFY OTP (LOGIN) ────────────────────────────────
// POST /api/auth/depot/verify-otp   {depot_code, mobile, otp}
const depotVerifyOTP = async (req, res, next) => {
    try {
        const { depot_code, mobile, otp } = req.body;

        if (!depot_code || !mobile || !otp) {
            return err(res, 'depot_code, mobile, otp required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('DEPOT_CODE', sql.VarChar(20), String(depot_code).trim())
            .input('MOBILE', sql.Char(10), String(mobile).trim())
            .input('OTP_CODE', sql.Char(6), String(otp).trim())
            .execute('DEPOT_LOGIN_PROC');

        return ok(res, result.recordset[0], 'Login successful');

    } catch (e) {
        next(e);
    }
};

// ── ADMIN — SEND OTP ───────────────────────────────────────────
// POST /api/auth/admin/send-otp   {employee_id, mobile}
const adminSendOTP = async (req, res, next) => {
    try {
        const { employee_id, mobile } = req.body;

        if (!employee_id || !mobile) {
            return err(res, 'employee_id and mobile required', 400);
        }

        const otp = generate();
        const cleanMobile = String(mobile).trim();

        const pool = await poolPromise;

        await pool.request()
            .input('EMPLOYEE_ID', sql.VarChar(50), String(employee_id).trim())
            .input('MOBILE', sql.Char(10), cleanMobile)
            .input('OTP_CODE', sql.Char(6), otp)
            .execute('ADMIN_OTP_SEND_PROC');

        await send(cleanMobile, otp, 'ADMIN_LOGIN');

        const response = buildOtpResponse(cleanMobile, otp);

        return ok(res, response.data, response.message);

    } catch (e) {
        next(e);
    }
};

// ── ADMIN — VERIFY OTP (LOGIN) ────────────────────────────────
// POST /api/auth/admin/verify-otp   {employee_id, mobile, otp}
const adminVerifyOTP = async (req, res, next) => {
    try {
        const { employee_id, mobile, otp } = req.body;

        if (!employee_id || !mobile || !otp) {
            return err(res, 'employee_id, mobile, otp required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('EMPLOYEE_ID', sql.VarChar(50), String(employee_id).trim())
            .input('MOBILE', sql.Char(10), String(mobile).trim())
            .input('OTP_CODE', sql.Char(6), String(otp).trim())
            .execute('ADMIN_LOGIN_PROC');

        return ok(res, result.recordset[0], 'Login successful');

    } catch (e) {
        next(e);
    }
};

module.exports = {
    checkRCStatus,
    consumerSendOTP,
    consumerVerifyOTP,
    depotSendOTP,
    depotVerifyOTP,
    adminSendOTP,
    adminVerifyOTP
};