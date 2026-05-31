// ================================================================
//  api.js — Frontend API Helper
//  Sabhi HTML files mein include karo:
//  <script src="api.js"></script>
// ================================================================

const API = 'http://localhost:5000/api';

// ── Base helper ────────────────────────────────────────────────
async function call(endpoint, method = 'GET', body = null) {
    const opts = { method, headers: { 'Content-Type': 'application/json' } };
    if (body) opts.body = JSON.stringify(body);
    const res  = await fetch(API + endpoint, opts);
    const data = await res.json();
    if (!data.success) throw new Error(data.message || 'Error');
    return data;
}

// File upload ke liye alag helper (FormData)
async function upload(endpoint, formData) {
    const res  = await fetch(API + endpoint, { method: 'POST', body: formData });
    const data = await res.json();
    if (!data.success) throw new Error(data.message || 'Upload error');
    return data;
}

// ================================================================
//  RC STATUS — CHECK_RC_STATUS.HTML
// ================================================================
const RCApi = {
    checkStatus: (card_number) =>
        call(`/rc/status?card_number=${encodeURIComponent(card_number)}`),
};

// ================================================================
//  AUTH — RATION.HTML (Login Page)
// ================================================================
const AuthApi = {
    // Consumer: RC Number + Mobile → OTP → Login
    consumerSendOTP:   (card_number, mobile)       => call('/auth/consumer/send-otp',   'POST', { card_number, mobile }),
    consumerVerifyOTP: (card_number, mobile, otp)  => call('/auth/consumer/verify-otp', 'POST', { card_number, mobile, otp }),

    // Depot: Depot Code + Mobile → OTP → Login
    depotSendOTP:      (depot_code, mobile)        => call('/auth/depot/send-otp',      'POST', { depot_code, mobile }),
    depotVerifyOTP:    (depot_code, mobile, otp)   => call('/auth/depot/verify-otp',    'POST', { depot_code, mobile, otp }),

    // Admin: Employee ID + Mobile → OTP → Login
    adminSendOTP:      (employee_id, mobile)       => call('/auth/admin/send-otp',      'POST', { employee_id, mobile }),
    adminVerifyOTP:    (employee_id, mobile, otp)  => call('/auth/admin/verify-otp',    'POST', { employee_id, mobile, otp }),
};

// ================================================================
//  RC APPLY — RC_APPLY.HTML
// ================================================================
const RCApplyApi = {
    // Step 1 — Personal Info
    // data = { category, name_en, name_hi, dob, gender, aadhaar, mobile, ... }
    step1: (data) => call('/rc/apply/step1', 'POST', data),

    // Step 2 — Address + Depot
    // data = { app_number, district_name, pincode, address, area_type, depot_code, reason, ... }
    step2: (data) => call('/rc/apply/step2', 'POST', data),

    // Step 3 — Family Members
    // data = { app_number, head: { name, gender, ... }, members: [...] }
    step3: (data) => call('/rc/apply/step3', 'POST', data),

    // Step 4 — Document Upload (ek ek file)
    // formData mein: app_number, doc_type, is_final, document (file)
    uploadDoc: (formData) => upload('/rc/apply/upload-doc', formData),
};

// ================================================================
//  ADMIN DASHBOARD — ADMIN_DAHBOARD.HTML
// ================================================================
const AdminApi = {
    // RC Application — Review / Approve / Reject
    reviewApp:  (admin_id, application_number)          => call('/rc/apply/review',  'POST', { admin_id, application_number }),
    approveApp: (admin_id, application_number)          => call('/rc/apply/approve', 'POST', { admin_id, application_number }),
    rejectApp:  (admin_id, application_number, reason)  => call('/rc/apply/reject',  'POST', { admin_id, application_number, reason }),

    // Add Member Request — Approve / Reject
    approveMember: (admin_id, update_number)                    => call('/rc/update/add-member/approve', 'POST', { admin_id, update_number }),
    rejectMember:  (admin_id, update_number, admin_remarks)     => call('/rc/update/add-member/reject',  'POST', { admin_id, update_number, admin_remarks }),

    // Depot Application — Approve / Reject
    approveDepot: (app_number, admin_id, depot_name, depot_name_hi) => call('/depot/apply/approve', 'POST', { app_number, admin_id, depot_name, depot_name_hi }),
    rejectDepot:  (app_number, admin_id, admin_remark)              => call('/depot/apply/reject',  'POST', { app_number, admin_id, admin_remark }),

    // Complaint — Resolve
    resolveComplaint: (complaint_number, admin_id, admin_reply) => call('/complaints/resolve', 'POST', { complaint_number, admin_id, admin_reply }),
};

// ================================================================
//  CONSUMER DASHBOARD — CONSUMER_DASHBAOD.HTML
// ================================================================
const ConsumerApi = {
    fileComplaint: (category, subject, description, follow_up_mobile, card_number) =>
        call('/complaints/file', 'POST', { category, subject, description, follow_up_mobile, card_number }),

    addMemberRequest: (input_details, relation, dob, aadhaar_number, card_number) =>
        call('/rc/update/add-member', 'POST', { input_details, relation, dob, aadhaar_number, card_number }),

    rationHistory: (card_number) =>
        call(`/consumer/ration/history?card_number=${encodeURIComponent(card_number)}`),
};

// ================================================================
//  DEPOT DASHBOARD — DEPOT_DASHBOARD.HTML
// ================================================================
const DepotApi = {
    apply: (data) => call('/depot/apply', 'POST', data),

    stockOverview: (depot_code, month, year) =>
        call(`/depot/stock?depot_code=${encodeURIComponent(depot_code)}${month ? `&month=${month}` : ''}${year ? `&year=${year}` : ''}`),

    receiveStock: (data) =>
        call('/depot/stock/receive', 'POST', data),

    distributionLookup: (data) =>
        call('/depot/distribution/lookup', 'POST', data),

    sendDistributionOtp: (data) =>
        call('/depot/distribution/send-otp', 'POST', data),

    verifyDistributionOtp: (data) =>
        call('/depot/distribution/verify-otp', 'POST', data),

    issueRation: (data) =>
        call('/depot/distribution/issue', 'POST', data),

    distributionHistory: (depot_code, month, year) =>
        call(`/depot/distribution/history?depot_code=${encodeURIComponent(depot_code)}${month ? `&month=${month}` : ''}${year ? `&year=${year}` : ''}`),

    stockLedger: (depot_code, commodity_id, date_from, date_to) => {
        let url = `/depot/stock/ledger?depot_code=${encodeURIComponent(depot_code)}`;
        if (commodity_id) url += `&commodity_id=${commodity_id}`;
        if (date_from) url += `&date_from=${encodeURIComponent(date_from)}`;
        if (date_to) url += `&date_to=${encodeURIComponent(date_to)}`;
        return call(url);
    },

    createStockRequest: (data) =>
        call('/depot/stock/request', 'POST', data),

    stockRequestStatus: (depot_code) =>
        call(`/depot/stock/request/status?depot_code=${encodeURIComponent(depot_code)}`),
};