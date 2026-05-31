// ================================================================
//  server.js — NFSA Ration Management System Backend
//  Node.js + Express + SQL Server (mssql)
// ================================================================
require('dotenv').config();

const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');

const consumerRoutes = require('./routes/consumerRoutes');
const depotRoutes = require('./routes/depotRoutes');
const depotDashboardRoutes = require('./routes/depotDashboardRoutes');
const depotStockRoutes = require('./routes/depotStockRoutes');
const adminDashboardRoutes = require('./routes/adminDashboardRoutes');
const rcApplicationRoutes = require('./routes/rcApplicationRoutes');
const complaintRoutes = require('./routes/complaintRoutes');
const routes = require('./routes/index');

const errorHandler = require('./middleware/errorHandler');

const app = express();
const PORT = process.env.PORT || 5000;

// ── Create uploads folder if missing ──────────────────────────
const uploadDir = process.env.UPLOAD_DIR || 'uploads';

if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

// ── Middleware ─────────────────────────────────────────────────
const allowedOrigins = [
  'http://127.0.0.1:5500',
  'http://localhost:5500',
  'https://nfsa-ration-frontend.vercel.app'
];

app.use(cors({
  origin: function (origin, callback) {
    if (!origin) {
      return callback(null, true);
    }

    if (allowedOrigins.includes(origin)) {
      return callback(null, true);
    }

    return callback(new Error(`CORS blocked for origin: ${origin}`));
  },
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization']
}));

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Uploaded files serve karo
app.use('/uploads', express.static(path.join(__dirname, uploadDir)));

// ── Root Route for Render ──────────────────────────────────────
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'NFSA Ration Backend is live',
    health: '/api/health',
    server: 'Render'
  });
});

// ── Health Check ───────────────────────────────────────────────
app.get('/api/health', (req, res) => {
  res.json({
    success: true,
    message: '✅ NFSA Backend is running'
  });
});

// ── Main Routes ────────────────────────────────────────────────
// IMPORTANT:
// /api/depot routes sabse pehle rakho, warna /api generic route request pakad lega.
app.use('/api/depot', depotRoutes);
app.use('/api/depot', depotDashboardRoutes);
app.use('/api/depot', depotStockRoutes);

app.use('/api/consumer', consumerRoutes);
app.use('/api/admin', adminDashboardRoutes);
app.use('/api/rc', rcApplicationRoutes);
app.use('/api/complaints', complaintRoutes);

// Generic /api routes sabse last me rakho
app.use('/api', routes);

// ── 404 ────────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Route not found',
    path: req.originalUrl
  });
});

// ── Error Handler — must be last ───────────────────────────────
app.use(errorHandler);

// ── Start Server ───────────────────────────────────────────────
// Render ke liye 0.0.0.0 important hai
app.listen(PORT, '0.0.0.0', () => {
  console.log(`\n🚀 NFSA Backend running on port ${PORT}`);
  console.log(`🌍 Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log(`\n📋 API Routes:`);
  console.log(`  GET  /`);
  console.log(`  GET  /api/health`);
  console.log(`  GET  /api/rc/status?card_number=...`);

  console.log(`  POST /api/auth/consumer/send-otp`);
  console.log(`  POST /api/auth/consumer/verify-otp`);
  console.log(`  POST /api/auth/depot/send-otp`);
  console.log(`  POST /api/auth/depot/verify-otp`);
  console.log(`  POST /api/auth/admin/send-otp`);
  console.log(`  POST /api/auth/admin/verify-otp`);

  console.log(`  POST /api/rc/apply/step1`);
  console.log(`  POST /api/rc/apply/step2`);
  console.log(`  POST /api/rc/apply/step3`);
  console.log(`  POST /api/rc/apply/upload-doc  [multipart]`);
  console.log(`  GET  /api/rc/apply/details?app_number=...`);
  console.log(`  POST /api/rc/apply/review`);
  console.log(`  POST /api/rc/apply/approve`);
  console.log(`  POST /api/rc/apply/reject`);

  console.log(`  POST /api/rc/update/add-member`);
  console.log(`  POST /api/rc/update/add-member/approve`);
  console.log(`  POST /api/rc/update/add-member/reject`);

  console.log(`  POST /api/depot/apply  [multipart]`);
  console.log(`  GET  /api/depot/apply/list`);
  console.log(`  POST /api/depot/apply/approve`);
  console.log(`  POST /api/depot/apply/reject`);

  console.log(`  POST /api/complaints/file`);
  console.log(`  POST /api/complaints/resolve\n`);
});