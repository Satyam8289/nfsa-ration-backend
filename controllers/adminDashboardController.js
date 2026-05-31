const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');

const getAdminDashboard = async (req, res, next) => {
    try {
        const { employee_id } = req.query;

        if (!employee_id) {
            return sendError(res, 'Employee ID is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('EMPLOYEE_ID', sql.VarChar(30), employee_id.trim())
            .execute('ADMIN_DASHBOARD_PROC');

        const admin = result.recordsets[0]?.[0] || null;
        const stats = result.recordsets[1]?.[0] || {};
        const complaints = result.recordsets[2] || [];
        const rationCards = result.recordsets[3] || [];
        const depots = result.recordsets[4] || [];

        // 6th recordset from ADMIN_DASHBOARD_PROC
        // This contains rc_applications data
        const applications = result.recordsets[5] || [];

        if (!admin) {
            return sendError(res, 'Admin dashboard data not found', 404);
        }

        return sendSuccess(
            res,
            {
                admin,
                stats,
                complaints,
                rationCards,
                depots,
                applications
            },
            'Admin dashboard data fetched'
        );

    } catch (err) {
        next(err);
    }
};

module.exports = {
    getAdminDashboard
};