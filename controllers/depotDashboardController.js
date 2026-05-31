const { sql, poolPromise } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');

const getDepotDashboard = async (req, res, next) => {
    try {
        const { depot_code } = req.query;

        if (!depot_code) {
            return sendError(res, 'Depot code is required', 400);
        }

        const pool = await poolPromise;

        const result = await pool.request()
            .input('DEPOT_CODE', sql.VarChar(30), depot_code.trim())
            .execute('DEPOT_DASHBOARD_PROC');

        const depot = result.recordsets[0]?.[0] || null;
        const rationCards = result.recordsets[1] || [];
        const complaints = result.recordsets[2] || [];

        if (!depot) {
            return sendError(res, 'Depot dashboard data not found', 404);
        }

        return sendSuccess(res, {
            depot,
            rationCards,
            complaints
        }, 'Depot dashboard data fetched');

    } catch (err) {
        next(err);
    }
};

module.exports = { getDepotDashboard };