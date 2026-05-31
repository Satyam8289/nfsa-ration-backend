// ================================================================
//  config/db.js — SQL Server / Azure SQL Connection Pool
// ================================================================

const sql = require('mssql');
require('dotenv').config();

const requiredEnv = [
    'DB_SERVER',
    'DB_NAME',
    'DB_USER',
    'DB_PASSWORD'
];

for (const key of requiredEnv) {
    if (!process.env[key]) {
        console.error(`❌ Missing required environment variable: ${key}`);
        process.exit(1);
    }
}

const config = {
    server: process.env.DB_SERVER,
    port: Number(process.env.DB_PORT || 1433),
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,

    // Azure SQL sometimes needs more time than local SQL Server
    connectionTimeout: 30000,
    requestTimeout: 30000,

    options: {
        encrypt: process.env.DB_ENCRYPT === 'true',
        trustServerCertificate: process.env.DB_TRUST_SERVER_CERT === 'true',
        enableArithAbort: true
    },

    pool: {
        max: 10,
        min: 0,
        idleTimeoutMillis: 30000
    }
};

const poolPromise = new sql.ConnectionPool(config)
    .connect()
    .then((pool) => {
        console.log('✅ SQL Server Connected →', process.env.DB_NAME);
        console.log('🌐 DB Server →', process.env.DB_SERVER);
        return pool;
    })
    .catch((err) => {
        console.error('❌ DB Connection Failed:', err.message);

        if (String(err.message).includes('Failed to connect')) {
            console.error('👉 Check Azure SQL firewall / IP allow / port 1433 / internet connection');
        }

        if (String(err.message).includes('Login failed')) {
            console.error('👉 Check DB_USER and DB_PASSWORD');
        }

        process.exit(1);
    });

module.exports = {
    sql,
    poolPromise
};