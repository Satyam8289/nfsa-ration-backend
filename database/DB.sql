


 

-- ==============================================================
--  MY_RATION_DB — NFSA Ration Management System
--  Database  : SQL Server (T-SQL)
--  Version   : FINAL — Future Ready
--
--  USER HIERARCHY:
--  Super Admin (1) → manually DB insert (ek baar)
--       ↓ add karta hai
--  State Admin → panel se add hoga
--       ↓ add karta hai
--  District Admin → panel se add hoga
--       ↓ add karta hai
--  Depot Operator → panel se add hoga
--       ↓ serve karta hai
--  Consumer → koi login nahi, sirf RC Number + OTP
--
--  password_hash = NULL (abhi login nahi)
--                = BCrypt hash (jab login feature aaye)
-- ==============================================================
-- ==============================================================
-- SEQUENCES — Auto number generation
-- ==============================================================

CREATE SEQUENCE SEQ_APP_NUMBER
    AS INT START WITH 1 INCREMENT BY 1;
GO


SELECT depot_id, depot_code, depot_name, mobile, address, status
FROM depots
WHERE depot_code = 'DPO000001';

SELECT card_id, card_number, head_name, mobile, depot_id, district_id, status
FROM ration_cards
WHERE card_number = 'RC000001';

SELECT member_id, full_name, relation, is_head, is_active
FROM family_members
WHERE card_id = (
    SELECT card_id FROM ration_cards WHERE card_number = 'RC000001'
);

 CREATE SEQUENCE SEQ_DISTRIBUTION_NUMBER
    AS INT
    START WITH 1
    INCREMENT BY 1;


CREATE SEQUENCE SEQ_RC_NUMBER
    AS BIGINT START WITH 1000000001 INCREMENT BY 1;
GO

CREATE SEQUENCE SEQ_COMPLAINT_NUMBER
    AS INT START WITH 1 INCREMENT BY 1;
GO

CREATE SEQUENCE SEQ_UPDATE_NUMBER
    AS INT START WITH 1 INCREMENT BY 1;
GO

CREATE SEQUENCE SEQ_DEPOT_APP_NUMBER
    AS INT START WITH 1 INCREMENT BY 1;
GO

 CREATE SEQUENCE SEQ_UPDATE_REQUEST
 AS INT START WITH 1 INCREMENT BY 1;

CREATE SEQUENCE SEQ_DEPOT_CODE
START WITH 1
INCREMENT BY 1;
GO


-- ==============================================================
-- TABLE 1 : states
-- ==============================================================
CREATE TABLE states (
    state_id      SMALLINT IDENTITY(1,1) PRIMARY KEY,
    state_name    VARCHAR(100) NOT NULL,
    state_name_hi NVARCHAR(100) NULL,
    state_code    CHAR(2)      NOT NULL UNIQUE,
    is_active     BIT          NOT NULL DEFAULT 1,
    created_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT chk_states_name
        CHECK (LEN(LTRIM(RTRIM(state_name))) > 1),
    CONSTRAINT chk_states_name_hi
        CHECK (state_name_hi IS NULL OR LEN(LTRIM(RTRIM(state_name_hi))) > 1),
    CONSTRAINT chk_states_code
        CHECK (state_code NOT LIKE '%[^A-Z]%' AND LEN(state_code) = 2),
    CONSTRAINT chk_states_active
        CHECK (is_active IN (0,1))
);
GO

CREATE INDEX idx_states_name ON states(state_name);
GO

-- States seed removed: use latest 36 states/UTs seed script.
GO
-- ==============================================================
-- TABLE 2 : districts
-- ==============================================================
CREATE TABLE districts (
    district_id      INT IDENTITY(1,1) PRIMARY KEY,
    state_id         SMALLINT     NOT NULL,
    district_name    VARCHAR(150) NOT NULL,
    district_name_hi NVARCHAR(150) NULL,
    district_code    VARCHAR(10)  NOT NULL,
    is_active        BIT          NOT NULL DEFAULT 1,
    created_at       DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_districts_state
        FOREIGN KEY (state_id) REFERENCES states(state_id),
    CONSTRAINT uq_state_district_code
        UNIQUE (state_id, district_code),

    CONSTRAINT chk_districts_name
        CHECK (LEN(LTRIM(RTRIM(district_name))) > 1),
    CONSTRAINT chk_districts_name_hi
        CHECK (district_name_hi IS NULL OR LEN(LTRIM(RTRIM(district_name_hi))) > 1),
    CONSTRAINT chk_districts_code
        CHECK (LEN(district_code) >= 2 AND district_code NOT LIKE '%[^A-Z0-9]%'),
    CONSTRAINT chk_districts_active
        CHECK (is_active IN (0,1))
);
GO

CREATE INDEX idx_districts_state ON districts(state_id);
CREATE INDEX idx_districts_name  ON districts(district_name);
GO


-- ==============================================================
-- TABLE 3 : admins
-- Super Admin, State Admin, District Admin
--
-- HIERARCHY:
--   super_admin   → state_id NULL, district_id NULL
--   state_admin   → state_id SET,  district_id NULL
--   district_admin→ state_id SET,  district_id SET
--
-- password_hash → NULL abhi (future mein BCrypt hash aayega)
-- Pehla super_admin record seedha DB mein insert hoga (ek baar)
-- ==============================================================
CREATE TABLE admins (
    admin_id      INT IDENTITY(1,1) PRIMARY KEY,
    full_name     VARCHAR(150) NOT NULL,
    employee_id   VARCHAR(50)  NOT NULL UNIQUE,   -- Govt employee ID
    email         VARCHAR(150) NOT NULL UNIQUE,
    mobile        CHAR(10)     NOT NULL UNIQUE,
    -- Future login ke liye — abhi NULL
    password_hash VARCHAR(255) NULL,
    role          VARCHAR(20)  NOT NULL,
    -- Scope
    state_id      SMALLINT     NULL,
    district_id   INT          NULL,
    is_active     BIT          NOT NULL DEFAULT 1,
    last_login_at DATETIME2    NULL,
    -- Audit
    added_by      INT          NULL,               -- Kaun admin ne add kiya
    created_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_admin_state
        FOREIGN KEY (state_id) REFERENCES states(state_id),
    CONSTRAINT fk_admin_district
        FOREIGN KEY (district_id) REFERENCES districts(district_id),
    CONSTRAINT fk_admin_added_by
        FOREIGN KEY (added_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_admin_name
        CHECK (LEN(LTRIM(RTRIM(full_name))) > 2),
    CONSTRAINT chk_admin_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_admin_email
        CHECK (email LIKE '%_@__%.__%'),
    CONSTRAINT chk_admin_role
        CHECK (role IN ('super_admin','state_admin','district_admin')),
    CONSTRAINT chk_admin_active
        CHECK (is_active IN (0,1)),
    CONSTRAINT chk_admin_password
        CHECK (password_hash IS NULL OR LEN(password_hash) >= 60),

    -- Hierarchy scope rule
    CONSTRAINT chk_admin_scope CHECK (
        (role = 'super_admin'    AND state_id IS NULL     AND district_id IS NULL)
        OR
        (role = 'state_admin'    AND state_id IS NOT NULL AND district_id IS NULL)
        OR
        (role = 'district_admin' AND state_id IS NOT NULL AND district_id IS NOT NULL)
    )
);
GO

CREATE INDEX idx_admin_role     ON admins(role);
CREATE INDEX idx_admin_state    ON admins(state_id);
CREATE INDEX idx_admin_district ON admins(district_id);
GO

-- Pehla Super Admin — seedha insert (password baad mein set hoga)
-- Admin seed removed: insert fresh Super/State/District admins after master data.
GO
-- ==============================================================
-- TABLE 4 : depots
-- PDS / FPS Depot ki poori jaankari
-- ==============================================================
CREATE TABLE depots (
    depot_id          INT IDENTITY(1,1) PRIMARY KEY,
    district_id       INT          NOT NULL,
    depot_code        VARCHAR(20)  NOT NULL UNIQUE,
    depot_name        VARCHAR(200) NOT NULL,
    depot_name_hi     NVARCHAR(200) NULL,
    owner_name        VARCHAR(150) NOT NULL,
    owner_name_hi     NVARCHAR(150) NULL,
    mobile            CHAR(10)     NOT NULL,
    alternate_mobile  CHAR(10)     NULL,
    email             VARCHAR(150) NULL,
    address           VARCHAR(MAX) NOT NULL,
    pincode           CHAR(6)      NOT NULL,
    zone              VARCHAR(20)  NULL,
    latitude          DECIMAL(9,6) NULL,
    longitude         DECIMAL(9,6) NULL,
    capacity_kg       INT          NOT NULL,
    license_number    VARCHAR(50)  NOT NULL UNIQUE,
    license_expiry    DATE         NOT NULL,
    status            VARCHAR(20)  NOT NULL DEFAULT 'active',
    total_consumers   INT          NOT NULL DEFAULT 0,
    families_active   INT          NOT NULL DEFAULT 0,
    families_inactive INT          NOT NULL DEFAULT 0,
    experience_years  INT          NULL,
    next_distribution DATE         NULL,
    -- Audit
    added_by          INT          NULL,            -- Kaun admin ne add kiya
    created_at        DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at        DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_depots_district
        FOREIGN KEY (district_id) REFERENCES districts(district_id),
    CONSTRAINT fk_depots_added_by
        FOREIGN KEY (added_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_depot_name
        CHECK (LEN(LTRIM(RTRIM(depot_name))) > 2),
    CONSTRAINT chk_depot_owner
        CHECK (LEN(LTRIM(RTRIM(owner_name))) > 2),
    CONSTRAINT chk_depot_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_depot_alt_mobile
        CHECK (alternate_mobile IS NULL OR (alternate_mobile NOT LIKE '%[^0-9]%' AND LEN(alternate_mobile) = 10)),
    CONSTRAINT chk_depot_email
        CHECK (email IS NULL OR email LIKE '%_@__%.__%'),
    CONSTRAINT chk_depot_pincode
        CHECK (pincode NOT LIKE '%[^0-9]%' AND LEN(pincode) = 6),
    CONSTRAINT chk_depot_lat
        CHECK (latitude  IS NULL OR latitude  BETWEEN -90  AND 90),
    CONSTRAINT chk_depot_long
        CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
    CONSTRAINT chk_depot_capacity
        CHECK (capacity_kg > 0),
    CONSTRAINT chk_depot_status
        CHECK (status IN ('active','suspended','closed')),
    CONSTRAINT chk_depot_consumers
        CHECK (total_consumers >= 0 AND families_active >= 0 AND families_inactive >= 0),
    CONSTRAINT chk_depot_exp
        CHECK (experience_years IS NULL OR experience_years >= 0)
);
GO

CREATE INDEX idx_depot_district ON depots(district_id);
CREATE INDEX idx_depot_mobile   ON depots(mobile);
CREATE INDEX idx_depot_pincode  ON depots(pincode);
CREATE INDEX idx_depot_status   ON depots(status);
GO


-- ==============================================================
-- TABLE 5 : depot_operators
-- Depot ke operators (owner / manager / assistant)
--
-- password_hash → NULL abhi (future login ke liye)
-- District Admin panel se add karega
-- ==============================================================
CREATE TABLE depot_operators (
    operator_id   INT IDENTITY(1,1) PRIMARY KEY,
    depot_id      INT          NOT NULL,
    full_name     VARCHAR(150) NOT NULL,
    full_name_hi  NVARCHAR(150) NULL,
    mobile        CHAR(10)     NOT NULL UNIQUE,
    aadhaar_number CHAR(12)    NOT NULL UNIQUE,    -- Plain Aadhaar
    email         VARCHAR(150) NULL,
    -- Future login ke liye — abhi NULL
    password_hash VARCHAR(255) NULL,
    role          VARCHAR(20)  NOT NULL DEFAULT 'owner',
    is_active     BIT          NOT NULL DEFAULT 1,
    last_login_at DATETIME2    NULL,
    -- Audit
    added_by      INT          NULL,               -- Kaun admin ne add kiya
    created_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_operator_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_operator_added_by
        FOREIGN KEY (added_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_operator_name
        CHECK (LEN(LTRIM(RTRIM(full_name))) > 2),
    CONSTRAINT chk_operator_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_operator_aadhaar
        CHECK (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12),
    CONSTRAINT chk_operator_email
        CHECK (email IS NULL OR email LIKE '%_@__%.__%'),
    CONSTRAINT chk_operator_role
        CHECK (role IN ('owner','manager','assistant')),
    CONSTRAINT chk_operator_active
        CHECK (is_active IN (0,1)),
    CONSTRAINT chk_operator_password
        CHECK (password_hash IS NULL OR LEN(password_hash) >= 60)
);
GO

CREATE INDEX idx_operator_depot ON depot_operators(depot_id);
CREATE INDEX idx_operator_role  ON depot_operators(role);
GO


-- ==============================================================
-- TABLE 6 : depot_applications
-- Naye depot license ke liye aavedan
-- Admin Dashboard → Depot Applications section
-- ==============================================================
CREATE TABLE depot_applications (
    dapp_id              INT IDENTITY(1,1) PRIMARY KEY,
    app_number           VARCHAR(30)  NOT NULL UNIQUE,
    applicant_name       VARCHAR(150) NOT NULL,
    applicant_name_hi    NVARCHAR(150) NULL,
    mobile               CHAR(10)     NOT NULL,
    aadhaar_number       CHAR(12)     NULL,
    proposed_location    VARCHAR(MAX) NOT NULL,
    proposed_location_hi NVARCHAR(MAX) NULL,
    district_id          INT          NOT NULL,
    experience_years     INT          NULL,
    expected_families    INT          NULL,
    documents            VARCHAR(500) NULL,
    status               VARCHAR(20)  NOT NULL DEFAULT 'new',
    admin_remark         VARCHAR(MAX) NULL,
    approved_depot_id    INT          NULL,
    applied_at           DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    reviewed_at          DATETIME2    NULL,
    reviewed_by          INT          NULL,            -- FK → admins

    CONSTRAINT fk_dapp_district
        FOREIGN KEY (district_id) REFERENCES districts(district_id),
    CONSTRAINT fk_dapp_approved_depot
        FOREIGN KEY (approved_depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_dapp_reviewed_by
        FOREIGN KEY (reviewed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_dapp_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_dapp_aadhaar
        CHECK (aadhaar_number IS NULL OR (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12)),
    CONSTRAINT chk_dapp_status
        CHECK (status IN ('new','pending','approved','rejected')),
    CONSTRAINT chk_dapp_exp
        CHECK (experience_years IS NULL OR experience_years >= 0),
    CONSTRAINT chk_dapp_families
        CHECK (expected_families IS NULL OR expected_families >= 0)
);
GO

CREATE INDEX idx_dapp_status   ON depot_applications(status);
CREATE INDEX idx_dapp_district ON depot_applications(district_id);
GO


-- ==============================================================
-- TABLE 7 : ration_cards
-- Approved aur active ration cards
-- ==============================================================
CREATE TABLE ration_cards (
    card_id          INT IDENTITY(1,1) PRIMARY KEY,
    card_number      VARCHAR(20)   NOT NULL UNIQUE,
    depot_id         INT           NOT NULL,
    district_id      INT           NOT NULL,
    card_category    VARCHAR(10)   NOT NULL,
    -- Head of Family
    head_name        VARCHAR(150)  NOT NULL,
    head_name_hi     NVARCHAR(150)  NULL,
    dob              DATE          NULL,
    gender           VARCHAR(10)   NOT NULL,
    aadhaar_number   CHAR(12)      NOT NULL UNIQUE,
    mobile           CHAR(10)      NOT NULL,
    alternate_mobile CHAR(10)      NULL,
    email            VARCHAR(150)  NULL,
    -- Background
    caste_category   VARCHAR(20)   NULL,
    annual_income    DECIMAL(10,2) NULL,
    occupation       VARCHAR(50)   NULL,
    member_count     TINYINT       NOT NULL DEFAULT 1,
    -- Bank Details (DBT)
    bank_account     VARCHAR(20)   NULL,
    ifsc_code        VARCHAR(11)   NULL,
    bank_name        VARCHAR(100)  NULL,
    -- Address
    address          VARCHAR(MAX)  NOT NULL,
    pincode          CHAR(6)       NOT NULL,
    tehsil           VARCHAR(50)   NULL,
    village_ward     VARCHAR(100)  NULL,
    panchayat        VARCHAR(100)  NULL,
    area_type        VARCHAR(10)   NULL,
    -- Transfer
    old_card_number  VARCHAR(20)   NULL,
    -- Status
    status           VARCHAR(20)   NOT NULL DEFAULT 'active',
    suspend_reason   VARCHAR(MAX)  NULL,
    issue_date       DATE          NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    expiry_date      DATE          NULL,
    -- Audit
    approved_by      INT           NULL,              -- FK → admins
    created_at       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_rc_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_rc_district
        FOREIGN KEY (district_id) REFERENCES districts(district_id),
    CONSTRAINT fk_rc_approved_by
        FOREIGN KEY (approved_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_rc_category
        CHECK (card_category IN ('APL','BPL','AAY','PHH')),
    CONSTRAINT chk_rc_gender
        CHECK (gender IN ('M','F','Other')),
    CONSTRAINT chk_rc_aadhaar
        CHECK (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12),
    CONSTRAINT chk_rc_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_rc_alt_mobile
        CHECK (alternate_mobile IS NULL OR (alternate_mobile NOT LIKE '%[^0-9]%' AND LEN(alternate_mobile) = 10)),
    CONSTRAINT chk_rc_mobile_diff
        CHECK (alternate_mobile IS NULL OR mobile <> alternate_mobile),
    CONSTRAINT chk_rc_pincode
        CHECK (pincode NOT LIKE '%[^0-9]%' AND LEN(pincode) = 6),
    CONSTRAINT chk_rc_income
        CHECK (annual_income IS NULL OR annual_income >= 0),
    CONSTRAINT chk_rc_members
        CHECK (member_count BETWEEN 1 AND 20),
    CONSTRAINT chk_rc_area
        CHECK (area_type IS NULL OR area_type IN ('Urban','Rural')),
    CONSTRAINT chk_rc_status
        CHECK (status IN ('active','inactive','suspended','surrendered','expired')),
    CONSTRAINT chk_rc_date_logic
        CHECK (expiry_date IS NULL OR expiry_date >= issue_date),
    CONSTRAINT chk_rc_issue_date
        CHECK (issue_date <= CAST(GETDATE() AS DATE))
);
GO

CREATE INDEX idx_rc_aadhaar  ON ration_cards(aadhaar_number);
CREATE INDEX idx_rc_mobile   ON ration_cards(mobile);
CREATE INDEX idx_rc_category ON ration_cards(card_category);
CREATE INDEX idx_rc_status   ON ration_cards(status);
CREATE INDEX idx_rc_pincode  ON ration_cards(pincode);
CREATE INDEX idx_rc_district ON ration_cards(district_id);
GO


-- ==============================================================
-- TABLE 8 : rc_applications
-- Naye RC ke liye aavedan (RC Apply page — 4 steps)
-- ==============================================================
CREATE TABLE rc_applications (
    application_id     INT IDENTITY(1,1) PRIMARY KEY,
    application_number VARCHAR(30)   NOT NULL UNIQUE,
    -- Applicant Info
    applicant_name     VARCHAR(150)  NOT NULL,
    applicant_name_hi  NVARCHAR(150)  NULL,
    dob                DATE          NULL,
    gender             VARCHAR(10)   NOT NULL,
    aadhaar_number     CHAR(12)      NOT NULL,
    mobile             CHAR(10)      NOT NULL,
    email              VARCHAR(150)  NULL,
    -- Category & Background
    requested_category VARCHAR(10)   NOT NULL,
    caste_category     VARCHAR(20)   NULL,
    annual_income      DECIMAL(10,2) NULL,
    occupation         VARCHAR(50)   NULL,
    member_count       TINYINT       NOT NULL DEFAULT 1,
    -- Bank Details
    bank_account       VARCHAR(20)   NULL,
    ifsc_code          VARCHAR(11)   NULL,
    bank_name          VARCHAR(100)  NULL,
    -- Address
    address            VARCHAR(MAX)  NOT NULL,
    pincode            CHAR(6)       NOT NULL,
    district_id        INT           NOT NULL,
    tehsil             VARCHAR(50)   NULL,
    village_ward       VARCHAR(100)  NULL,
    panchayat          VARCHAR(100)  NULL,
    area_type          VARCHAR(10)   NULL,
    -- Depot Preference
    preferred_depot_id INT           NULL,
    -- Transfer Case
    old_card_number    VARCHAR(20)   NULL,
    -- Reason
    reason             VARCHAR(MAX)  NOT NULL,
    -- Status & Review
    status             VARCHAR(20)   NOT NULL DEFAULT 'new',
    admin_remark       VARCHAR(MAX)  NULL,
    card_id            INT           NULL,             -- Set when approved
    applied_at         DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    reviewed_at        DATETIME2     NULL,
    reviewed_by        INT           NULL,             -- FK → admins

    CONSTRAINT fk_rcapp_district
        FOREIGN KEY (district_id) REFERENCES districts(district_id),
    CONSTRAINT fk_rcapp_depot
        FOREIGN KEY (preferred_depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_rcapp_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_rcapp_reviewed_by
        FOREIGN KEY (reviewed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_app_gender
        CHECK (gender IN ('M','F','Other')),
    CONSTRAINT chk_app_aadhaar
        CHECK (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12),
    CONSTRAINT chk_app_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_app_pincode
        CHECK (pincode NOT LIKE '%[^0-9]%' AND LEN(pincode) = 6),
    CONSTRAINT chk_app_category
        CHECK (requested_category IN ('APL','BPL','AAY','PHH')),
    CONSTRAINT chk_app_income
        CHECK (annual_income IS NULL OR annual_income >= 0),
    CONSTRAINT chk_app_members
        CHECK (member_count BETWEEN 1 AND 20),
    CONSTRAINT chk_app_area
        CHECK (area_type IS NULL OR area_type IN ('Urban','Rural')),
    CONSTRAINT chk_app_status
        CHECK (status IN ('new','pending','approved','rejected','inactive'))
);
GO

CREATE INDEX idx_rcapp_aadhaar ON rc_applications(aadhaar_number);
CREATE INDEX idx_rcapp_mobile  ON rc_applications(mobile);
CREATE INDEX idx_rcapp_status  ON rc_applications(status);
CREATE INDEX idx_rcapp_dist    ON rc_applications(district_id);
GO


-- ==============================================================
-- TABLE 9 : rc_documents
-- RC Apply Step 4 — 8 documents upload
-- aadhaar, photo, income, residence, birth, bank, caste, marriage
-- ==============================================================
CREATE TABLE rc_documents (
    doc_id         INT IDENTITY(1,1) PRIMARY KEY,
    application_id INT          NOT NULL,
    doc_type       VARCHAR(20)  NOT NULL,
    file_path      VARCHAR(500) NOT NULL,
    file_name      VARCHAR(255) NULL,
    file_size      INT          NULL,
    uploaded_at    DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    verified       BIT          NOT NULL DEFAULT 0,
    verified_by    INT          NULL,               -- FK → admins

    CONSTRAINT fk_doc_app
        FOREIGN KEY (application_id) REFERENCES rc_applications(application_id),
    CONSTRAINT fk_doc_verified_by
        FOREIGN KEY (verified_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_doc_type
        CHECK (doc_type IN ('aadhaar','photo','income','residence','birth','bank','caste','marriage','other')),
    CONSTRAINT chk_doc_filesize
        CHECK (file_size IS NULL OR file_size <= 2097152),
    CONSTRAINT chk_doc_verified
        CHECK (verified IN (0,1))
);
GO

CREATE INDEX idx_doc_app ON rc_documents(application_id);
GO


-- ==============================================================
-- TABLE 10 : family_members
-- RC se jude sabhi family members (RC Apply Step 3)
-- ==============================================================
CREATE TABLE family_members (
    member_id      INT IDENTITY(1,1) PRIMARY KEY,
    card_id        INT          NOT NULL,
    full_name      VARCHAR(150) NOT NULL,
    full_name_hi   NVARCHAR(150) NULL,
    dob            DATE         NULL,
    age            TINYINT      NULL,
    gender         VARCHAR(10)  NOT NULL,
    relation       VARCHAR(50)  NOT NULL,
    aadhaar_number CHAR(12)     NULL,
    is_head        BIT          NOT NULL DEFAULT 0,
    is_active      BIT          NOT NULL DEFAULT 1,
    removed_at     DATETIME2    NULL,
    removed_by     INT          NULL,               -- FK → admins
    created_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_member_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_member_removed_by
        FOREIGN KEY (removed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_member_name
        CHECK (LEN(LTRIM(RTRIM(full_name))) > 2),
    CONSTRAINT chk_member_gender
        CHECK (gender IN ('M','F','Other')),
    CONSTRAINT chk_member_relation
        CHECK (LEN(LTRIM(RTRIM(relation))) > 1),
    CONSTRAINT chk_member_age
        CHECK (age IS NULL OR age BETWEEN 0 AND 120),
    CONSTRAINT chk_member_dob
        CHECK (dob IS NULL OR dob <= CAST(GETDATE() AS DATE)),
    CONSTRAINT chk_member_aadhaar
        CHECK (aadhaar_number IS NULL OR (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12)),
    CONSTRAINT chk_member_removed
        CHECK (
            (is_active = 1 AND removed_at IS NULL)
            OR
            (is_active = 0 AND removed_at IS NOT NULL)
        ),
    -- Adult (18+) ke liye Aadhaar zaroori
    CONSTRAINT chk_member_adult_aadhaar
        CHECK (
            dob IS NULL
            OR DATEDIFF(YEAR, dob, GETDATE()) < 18
            OR aadhaar_number IS NOT NULL
        )
);
GO

CREATE INDEX idx_member_card    ON family_members(card_id);
CREATE INDEX idx_member_aadhaar ON family_members(aadhaar_number);
GO

-- Ek card mein sirf ek head allowed
CREATE UNIQUE INDEX uq_one_head_per_card
    ON family_members(card_id)
    WHERE is_head = 1;
GO


-- ==============================================================
-- TABLE 11 : rc_update_requests
-- Consumer ki RC update requests
-- Admin Dashboard → Ration Update Requests section
-- ==============================================================
CREATE TABLE rc_update_requests (
    update_id        INT IDENTITY(1,1) PRIMARY KEY,
    update_number    VARCHAR(30)  NOT NULL UNIQUE,
    card_id          INT          NOT NULL,
    card_number      VARCHAR(20)  NOT NULL,           -- Denormalized
    mobile           CHAR(10)     NOT NULL,
    update_type      VARCHAR(30)  NOT NULL,
    update_type_hi   NVARCHAR(50)  NULL,
    update_type_en   VARCHAR(50)  NULL,
    detail           VARCHAR(MAX) NULL,
    detail_hi        NVARCHAR(MAX) NULL,
    doc_path         VARCHAR(500) NULL,
    status           VARCHAR(20)  NOT NULL DEFAULT 'pending',
    admin_remark     VARCHAR(MAX) NULL,
    requested_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    reviewed_at      DATETIME2    NULL,
    reviewed_by      INT          NULL,               -- FK → admins

    CONSTRAINT fk_upd_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_upd_reviewed_by
        FOREIGN KEY (reviewed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_upd_mobile
        CHECK (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10),
    CONSTRAINT chk_upd_type
        CHECK (update_type IN ('add_member','remove_member','name_change',
                               'address_change','category_change','mobile_change',
                               'depot_change','other')),
    CONSTRAINT chk_upd_status
        CHECK (status IN ('pending','reviewed','approved','rejected'))
);
GO

CREATE INDEX idx_upd_status ON rc_update_requests(status);
CREATE INDEX idx_upd_card   ON rc_update_requests(card_id);
GO


-- ==============================================================
-- TABLE 12 : rc_status_history
-- RC application ka status change audit log
-- ==============================================================
CREATE TABLE rc_status_history (
    log_id      INT IDENTITY(1,1) PRIMARY KEY,
    app_id      INT          NOT NULL,
    old_status  VARCHAR(20)  NULL,
    new_status  VARCHAR(20)  NOT NULL,
    changed_by  INT          NULL,                  -- FK → admins
    remark      VARCHAR(MAX) NULL,
    changed_at  DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_hist_app
        FOREIGN KEY (app_id) REFERENCES rc_applications(application_id),
    CONSTRAINT fk_hist_changed_by
        FOREIGN KEY (changed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_hist_old_status
        CHECK (old_status IS NULL OR old_status IN ('new','pending','approved','rejected','inactive')),
    CONSTRAINT chk_hist_new_status
        CHECK (new_status IN ('new','pending','approved','rejected','inactive')),
    CONSTRAINT chk_hist_no_same
        CHECK (old_status IS NULL OR old_status <> new_status)
);
GO

CREATE INDEX idx_hist_app ON rc_status_history(app_id);
GO




-- ==============================================================
-- TABLE 13 : commodity_catalog
-- Ration items — Wheat, Rice, Sugar, Dal, Oil
-- Category-wise alag prices
-- ==============================================================
CREATE TABLE commodity_catalog (
    commodity_id   SMALLINT IDENTITY(1,1) PRIMARY KEY,
    commodity_name VARCHAR(100) NOT NULL,
    commodity_name_hi NVARCHAR(100) NULL,
    unit           VARCHAR(20)  NOT NULL,
    -- Category-wise price
    price_aay      DECIMAL(6,2) NOT NULL,
    price_bpl      DECIMAL(6,2) NOT NULL,
    price_apl      DECIMAL(6,2) NOT NULL,
    price_phh      DECIMAL(6,2) NOT NULL,
    -- Per member quota
    min_qty_per_member DECIMAL(5,2) NULL,
    max_qty_per_member DECIMAL(5,2) NULL,
    icon           NVARCHAR(10)  NULL,
    is_active      BIT          NOT NULL DEFAULT 1,
    created_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT chk_commodity_unit
        CHECK (unit IN ('kg','litre','piece','bundle')),
    CONSTRAINT chk_commodity_price
        CHECK (price_aay >= 0 AND price_bpl >= 0 AND price_apl >= 0 AND price_phh >= 0),
    CONSTRAINT chk_commodity_qty_range
        CHECK (min_qty_per_member IS NULL OR max_qty_per_member IS NULL
               OR min_qty_per_member <= max_qty_per_member),
    CONSTRAINT chk_commodity_active
        CHECK (is_active IN (0,1))
);
GO

INSERT INTO commodity_catalog
    (commodity_name, commodity_name_hi, unit, price_aay, price_bpl, price_apl, price_phh,
     min_qty_per_member, max_qty_per_member, icon)
VALUES
('Wheat',   N'गेहूँ', 'kg',    2.00,  2.00,  8.00,  2.00,  2.5, 5.0, N'🌾'),
('Rice',    N'चावल', 'kg',    3.00,  3.00, 10.00,  3.00,  2.0, 4.0, N'🍚'),
('Sugar',   N'चीनी', 'kg',   13.50, 13.50, 30.00, 13.50,  0.4, 1.0, N'🍬'),
('Lentils', N'दाल',  'kg',    5.00,  5.00, 20.00,  5.00,  0.4, 1.0, N'🫘'),
('Oil',     N'तेल',  'litre',15.00, 15.00, 50.00, 15.00,  0.3, 0.5, N'🫙');
GO


-- ==============================================================
-- TABLE 14 : monthly_entitlements
-- Har RC ka monthly commodity-wise entitlement
-- ==============================================================
CREATE TABLE monthly_entitlements (
    entitlement_id   BIGINT IDENTITY(1,1) PRIMARY KEY,
    card_id          INT           NOT NULL,
    commodity_id     SMALLINT      NOT NULL,
    depot_id         INT           NOT NULL,
    year             SMALLINT      NOT NULL,
    month            TINYINT       NOT NULL,
    entitled_qty     DECIMAL(7,2)  NOT NULL,
    distributed_qty  DECIMAL(7,2)  NOT NULL DEFAULT 0,
    pending_qty      DECIMAL(7,2)  NOT NULL,
    status           VARCHAR(20)   NOT NULL DEFAULT 'pending',
    lapsed_at        DATETIME2     NULL,
    created_at       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_ent_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_ent_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),
    CONSTRAINT fk_ent_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT uq_entitlement
        UNIQUE (card_id, commodity_id, year, month),

    CONSTRAINT chk_ent_month
        CHECK (month BETWEEN 1 AND 12),
    CONSTRAINT chk_ent_year
        CHECK (year BETWEEN 2020 AND 2100),
    CONSTRAINT chk_ent_qty
        CHECK (entitled_qty >= 0 AND distributed_qty >= 0 AND pending_qty >= 0
               AND distributed_qty <= entitled_qty
               AND pending_qty = entitled_qty - distributed_qty),
    CONSTRAINT chk_ent_status
        CHECK (status IN ('pending','partial','completed','lapsed')),
    CONSTRAINT chk_ent_lapse_logic
        CHECK (
            (status = 'lapsed' AND lapsed_at IS NOT NULL)
            OR (status <> 'lapsed' AND lapsed_at IS NULL)
        )
);
GO

CREATE INDEX idx_ent_card  ON monthly_entitlements(card_id);
CREATE INDEX idx_ent_depot ON monthly_entitlements(depot_id, year, month);
GO


-- ==============================================================
-- TABLE 15 : depot_stock
-- Har depot ka monthly stock
-- Depot Dashboard → Stock Management
-- ==============================================================
CREATE TABLE depot_stock (
    stock_id        INT IDENTITY(1,1) PRIMARY KEY,
    depot_id        INT            NOT NULL,
    commodity_id    SMALLINT       NOT NULL,
    allotted_qty    DECIMAL(10,2)  NOT NULL DEFAULT 0,
    received_qty    DECIMAL(10,2)  NOT NULL DEFAULT 0,
    current_qty     DECIMAL(10,2)  NOT NULL DEFAULT 0,
    distributed_qty DECIMAL(10,2)  NOT NULL DEFAULT 0,
    month           TINYINT        NOT NULL,
    year            SMALLINT       NOT NULL,
    last_updated    DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_stock_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_stock_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),
    CONSTRAINT uq_stock
        UNIQUE (depot_id, commodity_id, month, year),

    CONSTRAINT chk_stock_month
        CHECK (month BETWEEN 1 AND 12),
    CONSTRAINT chk_stock_year
        CHECK (year BETWEEN 2020 AND 2100),
    CONSTRAINT chk_stock_qtys
        CHECK (allotted_qty >= 0 AND received_qty >= 0
               AND current_qty >= 0 AND distributed_qty >= 0)
);
GO

CREATE INDEX idx_stock_depot ON depot_stock(depot_id);
GO


-- ==============================================================
-- TABLE 16 : depot_allocations
-- Warehouse se depot tak stock supply
-- Admin approve karega
-- ==============================================================
CREATE TABLE depot_allocations (
    allocation_id  INT IDENTITY(1,1) PRIMARY KEY,
    depot_id       INT            NOT NULL,
    commodity_id   SMALLINT       NOT NULL,
    warehouse_name VARCHAR(150)   NOT NULL,
    allocated_qty  DECIMAL(10,2)  NOT NULL,
    dispatched_qty DECIMAL(10,2)  NULL,
    received_qty   DECIMAL(10,2)  NULL,
    vehicle_number VARCHAR(20)    NULL,
    bill_number    VARCHAR(50)    NULL,
    status         VARCHAR(20)    NOT NULL DEFAULT 'pending',
    dispatched_at  DATETIME2      NULL,
    received_at    DATETIME2      NULL,
    approved_by    INT            NULL,             -- FK → admins
    created_at     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_alloc_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_alloc_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),
    CONSTRAINT fk_alloc_admin
        FOREIGN KEY (approved_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_alloc_status
        CHECK (status IN ('pending','dispatched','received','rejected')),
    CONSTRAINT chk_alloc_qty
        CHECK (allocated_qty >= 0
               AND (dispatched_qty IS NULL OR dispatched_qty >= 0)
               AND (received_qty  IS NULL OR received_qty  >= 0))
);
GO


-- ==============================================================
-- TABLE 17 : stock_ledger
-- Har stock movement ka record (in/out)
-- ==============================================================
CREATE TABLE stock_ledger (
    ledger_id        BIGINT IDENTITY(1,1) PRIMARY KEY,
    depot_id         INT            NOT NULL,
    commodity_id     SMALLINT       NOT NULL,
    txn_type         VARCHAR(30)    NOT NULL,
    quantity         DECIMAL(10,2)  NOT NULL,
    balance_after    DECIMAL(10,2)  NOT NULL,
    reference_type   VARCHAR(30)    NULL,
    reference_id     BIGINT         NULL,
    notes            VARCHAR(MAX)   NULL,
    recorded_by_type VARCHAR(20)    NOT NULL,      -- 'operator' or 'admin'
    recorded_by_id   INT            NOT NULL,
    txn_at           DATETIME2      NOT NULL,
    created_at       DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_ledger_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_ledger_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),

    CONSTRAINT chk_ledger_txn_type
        CHECK (txn_type IN ('allocation_in','distribution_out',
                            'adjustment_in','adjustment_out',
                            'return_in','wastage_out')),
    CONSTRAINT chk_ledger_recorded_by
        CHECK (recorded_by_type IN ('operator','admin'))
);
GO

CREATE INDEX idx_ledger_depot ON stock_ledger(depot_id);
CREATE INDEX idx_ledger_txn   ON stock_ledger(txn_at);
GO


-- ==============================================================
-- TABLE 18 : distributions
-- Monthly ration collection records
-- Depot Dashboard → Distribution section
-- ==============================================================
CREATE TABLE distributions (
    distribution_id  BIGINT IDENTITY(1,1) PRIMARY KEY,
    card_id          INT            NOT NULL,
    depot_id         INT            NOT NULL,
    operator_id      INT            NOT NULL,       -- FK → depot_operators
    transaction_code VARCHAR(30)    NOT NULL UNIQUE,
    auth_method      VARCHAR(20)    NOT NULL DEFAULT 'otp',
    otp_session_id   INT            NULL,
    total_amount     DECIMAL(10,2)  NOT NULL,
    amount_paid      DECIMAL(10,2)  NOT NULL,
    payment_mode     VARCHAR(20)    NOT NULL DEFAULT 'cash',
    status           VARCHAR(20)    NOT NULL DEFAULT 'completed',
    remarks          VARCHAR(MAX)   NULL,
    distributed_at   DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    created_at       DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_dist_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_dist_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_dist_operator
        FOREIGN KEY (operator_id) REFERENCES depot_operators(operator_id),

    CONSTRAINT chk_dist_auth
        CHECK (auth_method IN ('otp','biometric','manual')),
    CONSTRAINT chk_dist_payment
        CHECK (payment_mode IN ('cash','upi','free')),
    CONSTRAINT chk_dist_status
        CHECK (status IN ('completed','partial','cancelled')),
    CONSTRAINT chk_dist_amounts
        CHECK (total_amount >= 0 AND amount_paid >= 0 AND amount_paid <= total_amount)
);
GO

CREATE INDEX idx_dist_card  ON distributions(card_id);
CREATE INDEX idx_dist_depot ON distributions(depot_id);
GO


-- ==============================================================
-- TABLE 19 : distribution_items
-- Har distribution ka commodity-wise breakup
-- ==============================================================
CREATE TABLE distribution_items (
    item_id          BIGINT IDENTITY(1,1) PRIMARY KEY,
    distribution_id  BIGINT         NOT NULL,
    commodity_id     SMALLINT       NOT NULL,
    entitlement_id   BIGINT         NOT NULL,
    entitled_qty     DECIMAL(7,2)   NOT NULL,
    distributed_qty  DECIMAL(7,2)   NOT NULL,
    unit_price       DECIMAL(6,2)   NOT NULL,
    total_amount     DECIMAL(10,2)  NOT NULL,
    created_at       DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_item_dist
        FOREIGN KEY (distribution_id) REFERENCES distributions(distribution_id),
    CONSTRAINT fk_item_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),
    CONSTRAINT fk_item_entitlement
        FOREIGN KEY (entitlement_id) REFERENCES monthly_entitlements(entitlement_id),

    CONSTRAINT chk_item_qty
        CHECK (entitled_qty >= 0 AND distributed_qty >= 0
               AND distributed_qty <= entitled_qty),
    CONSTRAINT chk_item_price
        CHECK (unit_price >= 0),
    CONSTRAINT chk_item_amount
        CHECK (total_amount = distributed_qty * unit_price)
);
GO


-- ==============================================================
-- TABLE 20 : complaints
-- Consumer complaints — Admin Dashboard → Complaints section
-- ==============================================================
CREATE TABLE complaints (
    complaint_id     INT IDENTITY(1,1) PRIMARY KEY,
    complaint_number VARCHAR(30)  NOT NULL UNIQUE,
    card_id          INT          NOT NULL,
    depot_id         INT           NULL,
    -- Complainant
    complainant_name VARCHAR(150) NULL,
    followup_mobile  CHAR(10)     NULL,
    -- Complaint
    category         VARCHAR(30)  NOT NULL,
    subject          VARCHAR(255) NOT NULL,
    description      VARCHAR(MAX) NOT NULL,
    has_proof        BIT          NOT NULL DEFAULT 0,
    proof_path       VARCHAR(500) NULL,
    -- Status
    status           VARCHAR(20)  NOT NULL DEFAULT 'open',
    priority         VARCHAR(20)  NOT NULL DEFAULT 'medium',
    assigned_to      INT          NULL,             -- FK → admins
    resolution_note  VARCHAR(MAX) NULL,
    is_satisfied     BIT          NULL,
    filed_at         DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    resolved_at      DATETIME2    NULL,
    created_at       DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    updated_at       DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_cmp_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_cmp_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_cmp_assigned
        FOREIGN KEY (assigned_to) REFERENCES admins(admin_id),

    CONSTRAINT chk_cmp_category
        CHECK (category IN ('less_ration','overcharge','bad_quality',
                            'closed','rude_behavior','other')),
    CONSTRAINT chk_cmp_status
        CHECK (status IN ('open','in_progress','resolved','closed')),
    CONSTRAINT chk_cmp_priority
        CHECK (priority IN ('low','medium','high','urgent')),
    CONSTRAINT chk_cmp_mobile
        CHECK (followup_mobile IS NULL OR (followup_mobile NOT LIKE '%[^0-9]%'
               AND LEN(followup_mobile) = 10))
);
GO




CREATE INDEX idx_cmp_status ON complaints(status);
CREATE INDEX idx_cmp_depot  ON complaints(depot_id);
GO


-- ==============================================================
-- TABLE 21 : depot_requests
-- Depot se Admin ko stock request
-- Depot Dashboard → Request section
-- ==============================================================
CREATE TABLE depot_requests (
    request_id     INT IDENTITY(1,1) PRIMARY KEY,
    request_number VARCHAR(30)    NOT NULL UNIQUE,
    depot_id       INT            NOT NULL,
    commodity_id   SMALLINT       NOT NULL,
    requested_qty  DECIMAL(10,2)  NOT NULL,
    approved_qty   DECIMAL(10,2)  NULL,
    current_stock  DECIMAL(10,2)  NOT NULL,
    reason         VARCHAR(MAX)   NULL,
    status         VARCHAR(20)    NOT NULL DEFAULT 'pending',
    admin_note     VARCHAR(MAX)   NULL,
    reviewed_by    INT            NULL,             -- FK → admins
    allocation_id  INT            NULL,
    requested_at   DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    reviewed_at    DATETIME2      NULL,
    created_at     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_dreq_depot
        FOREIGN KEY (depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_dreq_commodity
        FOREIGN KEY (commodity_id) REFERENCES commodity_catalog(commodity_id),
    CONSTRAINT fk_dreq_admin
        FOREIGN KEY (reviewed_by) REFERENCES admins(admin_id),
    CONSTRAINT fk_dreq_allocation
        FOREIGN KEY (allocation_id) REFERENCES depot_allocations(allocation_id),

    CONSTRAINT chk_dreq_status
        CHECK (status IN ('pending','approved','rejected','fulfilled')),
    CONSTRAINT chk_dreq_qty
        CHECK (requested_qty >= 0 AND current_stock >= 0
               AND (approved_qty IS NULL OR approved_qty >= 0))
);
GO

CREATE INDEX idx_dreq_status ON depot_requests(status);
CREATE INDEX idx_dreq_depot  ON depot_requests(depot_id);
GO


-- ==============================================================
-- TABLE 22 : card_transfer_log
-- RC ka ek depot se doosre depot mein transfer
-- ==============================================================
CREATE TABLE card_transfer_log (
    transfer_id    INT IDENTITY(1,1) PRIMARY KEY,
    card_id        INT          NOT NULL,
    from_depot_id  INT          NOT NULL,
    to_depot_id    INT          NOT NULL,
    reason         VARCHAR(30)  NOT NULL,
    remarks        VARCHAR(MAX) NULL,
    approved_by    INT          NOT NULL,           -- FK → admins
    effective_date DATE         NOT NULL,
    transferred_at DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    created_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_transfer_card
        FOREIGN KEY (card_id) REFERENCES ration_cards(card_id),
    CONSTRAINT fk_transfer_from
        FOREIGN KEY (from_depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_transfer_to
        FOREIGN KEY (to_depot_id) REFERENCES depots(depot_id),
    CONSTRAINT fk_transfer_admin
        FOREIGN KEY (approved_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_transfer_reason
        CHECK (reason IN ('relocation','depot_closed','consumer_request','admin_override')),
    CONSTRAINT chk_transfer_not_same
        CHECK (from_depot_id <> to_depot_id)
);
GO


-- ==============================================================
-- TABLE 23 : otp_sessions
-- OTP for distribution authentication + RC status check
-- ==============================================================
CREATE TABLE otp_sessions
(
    otp_id INT IDENTITY(1,1) PRIMARY KEY,

    -------------------------------------------------
    -- ENTITY REFERENCES
    -------------------------------------------------

    card_id INT NULL,
    depot_id INT NULL,
    admin_id INT NULL,

    -------------------------------------------------
    -- OTP DETAILS
    -------------------------------------------------

    mobile VARCHAR(10) NOT NULL,
    otp_code CHAR(6) NOT NULL,

    purpose VARCHAR(50) NOT NULL,

    -------------------------------------------------
    -- SECURITY / TRACKING
    -------------------------------------------------

    ip_address VARCHAR(45) NULL,

    attempt_count TINYINT NOT NULL
        DEFAULT 0,

    is_used BIT NOT NULL
        DEFAULT 0,

    expires_at DATETIME2 NOT NULL,

    verified_at DATETIME2 NULL,

    created_at DATETIME2 NOT NULL
        DEFAULT GETDATE(),

    -------------------------------------------------
    -- FOREIGN KEYS
    -------------------------------------------------

    CONSTRAINT fk_otp_card
        FOREIGN KEY (card_id)
        REFERENCES ration_cards(card_id),

    CONSTRAINT fk_otp_depot
        FOREIGN KEY (depot_id)
        REFERENCES depots(depot_id),

    CONSTRAINT fk_otp_admin
        FOREIGN KEY (admin_id)
        REFERENCES admins(admin_id),

    -------------------------------------------------
    -- VALIDATIONS
    -------------------------------------------------

    CONSTRAINT chk_otp_mobile
        CHECK (
            mobile NOT LIKE '%[^0-9]%'
            AND LEN(mobile) = 10
        ),

    CONSTRAINT chk_otp_code
        CHECK (
            otp_code NOT LIKE '%[^0-9]%'
            AND LEN(otp_code) = 6
        ),

    CONSTRAINT chk_otp_purpose
        CHECK (
            purpose IN
            (
                'CONSUMER_LOGIN',
                'DEPOT_LOGIN',
                'ADMIN_LOGIN',
                'DISTRIBUTION_AUTH',
                'RC_STATUS_CHECK',
                'CARD_UPDATE'
            )
        ),

    CONSTRAINT chk_otp_attempt
        CHECK (
            attempt_count BETWEEN 0 AND 5
        ),

    CONSTRAINT chk_otp_time
        CHECK (
            expires_at > created_at
        ),

    -------------------------------------------------
    -- ONLY ONE ENTITY SHOULD EXIST
    -------------------------------------------------

    CONSTRAINT chk_otp_single_entity
        CHECK
        (
            (
                CASE WHEN card_id IS NOT NULL THEN 1 ELSE 0 END
              + CASE WHEN depot_id IS NOT NULL THEN 1 ELSE 0 END
              + CASE WHEN admin_id IS NOT NULL THEN 1 ELSE 0 END
            ) = 1
        )
);
GO







CREATE INDEX idx_otp_mobile  ON otp_sessions(mobile);
CREATE INDEX idx_otp_expiry  ON otp_sessions(expires_at);
GO


-- ==============================================================
-- TABLE 24 : blacklist
-- Fraud / duplicate Aadhaar blacklist
-- ==============================================================
CREATE TABLE blacklist (
    blacklist_id   INT IDENTITY(1,1) PRIMARY KEY,
    aadhaar_number CHAR(12)     NOT NULL UNIQUE,
    entity_type    VARCHAR(20)  NOT NULL,
    entity_id      INT          NULL,
    reason         VARCHAR(MAX) NOT NULL,
    case_reference VARCHAR(100) NULL,
    blacklisted_by INT          NOT NULL,           -- FK → admins
    is_active      BIT          NOT NULL DEFAULT 1,
    expires_at     DATETIME2    NULL,
    blacklisted_at DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    removed_at     DATETIME2    NULL,
    removed_by     INT          NULL,               -- FK → admins
    created_at     DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT fk_bl_admin
        FOREIGN KEY (blacklisted_by) REFERENCES admins(admin_id),
    CONSTRAINT fk_bl_removed_by
        FOREIGN KEY (removed_by) REFERENCES admins(admin_id),

    CONSTRAINT chk_bl_aadhaar
        CHECK (aadhaar_number NOT LIKE '%[^0-9]%' AND LEN(aadhaar_number) = 12),
    CONSTRAINT chk_bl_entity
        CHECK (entity_type IN ('card','member','applicant')),
    CONSTRAINT chk_bl_dates
        CHECK (removed_at IS NULL OR removed_at > blacklisted_at)
);
GO


-- ==============================================================
-- TABLE 25 : notifications
-- SMS / Push / Email alerts
-- ==============================================================
CREATE TABLE notifications (
    notification_id  BIGINT IDENTITY(1,1) PRIMARY KEY,
    recipient_type   VARCHAR(20)  NOT NULL,
    recipient_id     INT          NOT NULL,
    mobile           CHAR(10)     NULL,
    channel          VARCHAR(10)  NOT NULL,
    template_id      VARCHAR(50)  NULL,
    subject          VARCHAR(255) NULL,
    message          VARCHAR(MAX) NOT NULL,
    status           VARCHAR(20)  NOT NULL DEFAULT 'pending',
    provider_msg_id  VARCHAR(100) NULL,
    retry_count      TINYINT      NOT NULL DEFAULT 0,
    event_type       VARCHAR(50)  NOT NULL,
    reference_type   VARCHAR(30)  NULL,
    reference_id     BIGINT       NULL,
    scheduled_at     DATETIME2    NULL,
    sent_at          DATETIME2    NULL,
    created_at       DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT chk_notif_recipient
        CHECK (recipient_type IN ('card','operator','admin')),
    CONSTRAINT chk_notif_channel
        CHECK (channel IN ('sms','push','email')),
    CONSTRAINT chk_notif_status
        CHECK (status IN ('pending','sent','delivered','failed')),
    CONSTRAINT chk_notif_mobile
        CHECK (mobile IS NULL OR (mobile NOT LIKE '%[^0-9]%' AND LEN(mobile) = 10)),
    CONSTRAINT chk_notif_retry
        CHECK (retry_count BETWEEN 0 AND 3)
);
GO

CREATE INDEX idx_notif_mobile ON notifications(mobile);
CREATE INDEX idx_notif_status ON notifications(status);
GO


-- ==============================================================
-- TABLE 26 : audit_log
-- Har important action ka record
-- ==============================================================
CREATE TABLE audit_log (
    log_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    actor_type  VARCHAR(20)  NOT NULL,
    actor_id    INT          NOT NULL,
    actor_name  VARCHAR(150) NULL,
    action      VARCHAR(20)  NOT NULL,
    table_name  VARCHAR(60)  NOT NULL,
    record_id   BIGINT       NOT NULL,
    old_values  NVARCHAR(MAX) NULL,
    new_values  NVARCHAR(MAX) NULL,
    ip_address  VARCHAR(45)  NULL,
    user_agent  VARCHAR(500) NULL,
    session_id  VARCHAR(100) NULL,
    logged_at   DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT chk_audit_actor
        CHECK (actor_type IN ('admin','operator','system')),
    CONSTRAINT chk_audit_action
        CHECK (action IN ('INSERT','UPDATE','DELETE','APPROVE','REJECT'))
);
GO

CREATE INDEX idx_audit_actor ON audit_log(actor_id);
CREATE INDEX idx_audit_table ON audit_log(table_name);
CREATE INDEX idx_audit_time  ON audit_log(logged_at);
GO


-- ==============================================================
-- USEFUL VIEWS
-- ==============================================================

-- View 1: Active ration cards with depot info
CREATE VIEW vw_active_ration_cards AS
SELECT
    rc.card_id, rc.card_number, rc.card_category,
    rc.head_name, rc.head_name_hi,
    rc.mobile, rc.member_count, rc.status,
    d.depot_code, d.depot_name, d.depot_name_hi,
    di.district_name, s.state_name
FROM ration_cards rc
JOIN depots    d  ON rc.depot_id    = d.depot_id
JOIN districts di ON rc.district_id = di.district_id
JOIN states    s  ON di.state_id    = s.state_id
WHERE rc.status = 'active';
GO

-- View 2: Pending complaints with details
CREATE VIEW vw_pending_complaints AS
SELECT
    c.complaint_id, c.complaint_number,
    c.category, c.subject, c.status, c.priority,
    c.filed_at, c.complainant_name,
    rc.card_number, rc.head_name,
    d.depot_name, d.depot_code
FROM complaints c
JOIN ration_cards rc ON c.card_id  = rc.card_id
JOIN depots       d  ON c.depot_id = d.depot_id
WHERE c.status IN ('open','in_progress');
GO

-- View 3: Low stock depots (< 15% remaining)
CREATE VIEW vw_low_stock_depots AS
SELECT
    d.depot_id, d.depot_code, d.depot_name,
    cc.commodity_name, cc.unit,
    ds.allotted_qty, ds.current_qty,
    CAST(ROUND(CAST(ds.current_qty AS FLOAT)
         / ds.allotted_qty * 100, 1) AS DECIMAL(5,1)) AS stock_pct,
    ds.month, ds.year
FROM depot_stock ds
JOIN depots           d  ON ds.depot_id     = d.depot_id
JOIN commodity_catalog cc ON ds.commodity_id = cc.commodity_id
WHERE ds.allotted_qty > 0
  AND CAST(ds.current_qty AS FLOAT) / ds.allotted_qty < 0.15;
GO


-- ==============================================================
--  FINAL SUMMARY
-- ==============================================================
--  Total Tables   : 26
--  Total Views    : 3
--  Total Sequences: 5
--
--  USER HIERARCHY (Future Ready):
--  admins          → super_admin / state_admin / district_admin
--  depot_operators → owner / manager / assistant
--  password_hash   → NULL abhi, BCrypt jab login feature aaye
--  Consumer        → koi login nahi, RC Number + OTP se kaam
--
--  TABLE LIST:
--  01. states                  09. rc_documents
--  02. districts               10. family_members
--  03. admins                  11. rc_update_requests
--  04. depots                  12. rc_status_history
--  05. depot_operators         13. commodity_catalog
--  06. depot_applications      14. monthly_entitlements
--  07. ration_cards            15. depot_stock
--  08. rc_applications         16. depot_allocations
--                              17. stock_ledger
--                              18. distributions
--                              19. distribution_items
--                              20. complaints
--                              21. depot_requests
--                              22. card_transfer_log
--                              23. otp_sessions
--                              24. blacklist
--                              25. notifications
--                              26. audit_log
-- ==============================================================










-- ==============================================================
-- 1. RC_STATUS_CHK
-- CHECK_RC_STATUS.HTML — RC number se status check
-- ==============================================================
CREATE OR ALTER PROCEDURE RC_STATUS_CHK
(
    @CARD_NUMBER VARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        -- VALIDATION
        IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
            THROW 50003, 'INVALID CARD NUMBER', 1;

        -- CARD EXISTS?
        IF NOT EXISTS (
            SELECT 1 FROM ration_cards
            WHERE card_number = @CARD_NUMBER
        )
            THROW 50001, 'CARD NOT FOUND', 1;

        -- RETURN STATUS
        SELECT
            rc.card_number,
            rc.head_name,
            rc.head_name_hi,
            rc.card_category,
            rc.member_count,
            rc.status,
            rc.suspend_reason,
            d.depot_name,
            d.depot_code,
            di.district_name,
            s.state_name,
            CASE rc.status
                WHEN 'active'      THEN 'CARD IS ACTIVE'
                WHEN 'inactive'    THEN 'CARD IS INACTIVE'
                WHEN 'suspended'   THEN 'CARD IS SUSPENDED'
                WHEN 'surrendered' THEN 'CARD IS SURRENDERED'
                WHEN 'expired'     THEN 'CARD IS EXPIRED'
                ELSE 'STATUS UNKNOWN'
            END AS status_message
        FROM ration_cards rc
        LEFT JOIN depots    d  ON rc.depot_id    = d.depot_id
        LEFT JOIN districts di ON rc.district_id = di.district_id
        LEFT JOIN states    s  ON di.state_id    = s.state_id
        WHERE rc.card_number = @CARD_NUMBER;

    END TRY
    BEGIN CATCH
        THROW;
    END CATCH

END;
GO


-- ==============================================================
-- 2. LOGIN_OTP_SEND_PROC
-- Consumer login — OTP generate karke save karo
-- Input: RC Number + Mobile
-- ==============================================================
CREATE OR ALTER PROCEDURE LOGIN_OTP_SEND_PROC
(
    @CARD_NUMBER VARCHAR(20),
    @MOBILE      CHAR(10),
    @OTP_CODE    CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 50003, 'INVALID CARD NUMBER', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CARD_ID INT;

        SELECT @CARD_ID = card_id
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER
          AND mobile      = @MOBILE
          AND status NOT IN ('suspended', 'surrendered', 'expired');

        IF @CARD_ID IS NULL
            THROW 50006, 'INVALID DETAILS OR CARD NOT ELIGIBLE', 1;

        UPDATE otp_sessions
        SET is_used = 1
        WHERE card_id = @CARD_ID
          AND purpose = 'CONSUMER_LOGIN'
          AND is_used = 0;

        INSERT INTO otp_sessions
            (mobile, otp_code, card_id, depot_id, admin_id, purpose,
             ip_address, attempt_count, is_used, expires_at, verified_at, created_at)
        VALUES
            (@MOBILE, @OTP_CODE, @CARD_ID, NULL, NULL, 'CONSUMER_LOGIN',
             NULL, 0, 0, DATEADD(MINUTE, 3, GETDATE()), NULL, GETDATE());

        COMMIT TRANSACTION;

        SELECT 'OTP SENT' AS MESSAGE, @CARD_ID AS CARD_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO





-- ==============================================================
-- 3. CONSUMER_LOGIN_PROC
-- Consumer login — OTP validate karo
-- Input: RC Number + Mobile + OTP
-- ==============================================================
CREATE OR ALTER PROCEDURE CONSUMER_LOGIN_PROC
(
    @CARD_NUMBER VARCHAR(20),
    @MOBILE      CHAR(10),
    @OTP_CODE    CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- VALIDATIONS
    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 50003, 'INVALID CARD NUMBER', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CARD_ID INT;

        SELECT @CARD_ID = card_id
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER;

        IF @CARD_ID IS NULL
            THROW 50001, 'CARD NOT FOUND', 1;

        -- OTP valid hai? (unexpired + unused + match)
        IF NOT EXISTS (
            SELECT 1
            FROM otp_sessions
            WHERE card_id      = @CARD_ID
              AND mobile       = @MOBILE
              AND otp_code     = @OTP_CODE
              AND purpose      = 'CONSUMER_LOGIN'
              AND is_used      = 0
              AND expires_at   > GETDATE()
        )
            THROW 50007, 'OTP EXPIRED OR INVALID', 1;

        -- OTP mark as used
        UPDATE otp_sessions
        SET is_used    = 1,
            verified_at = GETDATE()
        WHERE card_id   = @CARD_ID
          AND mobile    = @MOBILE
          AND otp_code  = @OTP_CODE
          AND purpose   = 'CONSUMER_LOGIN'
          AND is_used   = 0
          AND expires_at > GETDATE();

        IF @@ROWCOUNT = 0
            THROW 50011, 'LOGIN FAILED', 1;

        COMMIT TRANSACTION;

        -- Consumer details return karo
        SELECT
            rc.card_id,
            rc.card_number,
            rc.head_name,
            rc.head_name_hi,
            rc.card_category,
            rc.member_count,
            rc.status,
            d.depot_name,
            d.depot_code,
            'LOGIN SUCCESS' AS message
        FROM ration_cards rc
        LEFT JOIN depots d ON rc.depot_id = d.depot_id
        WHERE rc.card_id = @CARD_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

END;
GO





-- ==============================================================
-- 4. DEPOT_OTP_SEND_PROC

-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_OTP_SEND_PROC
(
    @DEPOT_CODE VARCHAR(20),
    @MOBILE     CHAR(10),
    @OTP_CODE   CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- VALIDATIONS
    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 50003, 'INVALID DEPOT CODE', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;

        -- Depot + Mobile match karo, active/inactive hona chahiye
        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND mobile     = @MOBILE
          AND status     IN ('active', 'inactive');

        IF @DEPOT_ID IS NULL
            THROW 50008, 'DEPOT NOT FOUND OR NOT ELIGIBLE', 1;

        -- Purane unused OTPs expire karo
        UPDATE otp_sessions
        SET is_used = 1
        WHERE depot_id = @DEPOT_ID
          AND purpose  = 'DEPOT_LOGIN'
          AND is_used  = 0;

        -- Naya OTP insert karo
        INSERT INTO otp_sessions
            (mobile, otp_code, card_id, depot_id, admin_id, purpose,
             ip_address, attempt_count, is_used, expires_at, verified_at, created_at)
        VALUES
            (@MOBILE, @OTP_CODE, NULL, @DEPOT_ID, NULL, 'DEPOT_LOGIN',
             NULL, 0, 0, DATEADD(MINUTE, 3, GETDATE()), NULL, GETDATE());

        COMMIT TRANSACTION;

        SELECT 'OTP SENT' AS MESSAGE, @DEPOT_ID AS DEPOT_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

END;
GO


-- ==============================================================
-- 5. DEPOT_LOGIN_PROC
-- Depot login — OTP validate karo
-- Input: Depot Code + Mobile + OTP
-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_LOGIN_PROC
(
    @DEPOT_CODE VARCHAR(20),
    @MOBILE     CHAR(10),
    @OTP_CODE   CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- VALIDATIONS
    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 50003, 'INVALID DEPOT CODE', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND mobile     = @MOBILE;

        IF @DEPOT_ID IS NULL
            THROW 50008, 'DEPOT NOT FOUND', 1;

        -- Depot suspended/closed nahi hona chahiye
        IF NOT EXISTS (
            SELECT 1 FROM depots
            WHERE depot_id = @DEPOT_ID
              AND status   IN ('active', 'inactive')
        )
            THROW 50009, 'DEPOT IS SUSPENDED OR CLOSED', 1;

        -- OTP valid hai?
        IF NOT EXISTS (
            SELECT 1
            FROM otp_sessions
            WHERE depot_id   = @DEPOT_ID
              AND mobile     = @MOBILE
              AND otp_code   = @OTP_CODE
              AND purpose    = 'DEPOT_LOGIN'
              AND is_used    = 0
              AND expires_at > GETDATE()
        )
            THROW 50007, 'OTP EXPIRED OR INVALID', 1;

        -- OTP mark as used
        UPDATE otp_sessions
        SET is_used    = 1,
            verified_at = GETDATE()
        WHERE depot_id   = @DEPOT_ID
          AND mobile     = @MOBILE
          AND otp_code   = @OTP_CODE
          AND purpose    = 'DEPOT_LOGIN'
          AND is_used    = 0
          AND expires_at > GETDATE();

        IF @@ROWCOUNT = 0
            THROW 50011, 'LOGIN FAILED', 1;

        COMMIT TRANSACTION;

        -- Depot details return karo
        SELECT
            d.depot_id,
            d.depot_code,
            d.depot_name,
            d.depot_name_hi,
            d.owner_name,
            d.status,
            d.families_active,
            d.families_inactive,
            d.total_consumers,
            d.next_distribution,
            di.district_name,
            s.state_name,
            'LOGIN SUCCESS' AS message
        FROM depots d
        LEFT JOIN districts di ON d.district_id = di.district_id
        LEFT JOIN states    s  ON di.state_id   = s.state_id
        WHERE d.depot_id = @DEPOT_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

END;
GO


-- ==============================================================
-- 6. ADMIN_OTP_SEND_PROC
-- Admin login — OTP generate karke save karo
-- Input: Employee ID + Mobile
-- ==============================================================
CREATE OR ALTER PROCEDURE ADMIN_OTP_SEND_PROC
(
    @EMPLOYEE_ID VARCHAR(50),
    @MOBILE      CHAR(10),
    @OTP_CODE    CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- VALIDATIONS
    IF @EMPLOYEE_ID IS NULL OR LEN(TRIM(@EMPLOYEE_ID)) = 0
        THROW 50003, 'INVALID EMPLOYEE ID', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @ADMIN_ID INT;

        -- Employee ID + Mobile match karo, active hona chahiye
        SELECT @ADMIN_ID = admin_id
        FROM admins
        WHERE employee_id = @EMPLOYEE_ID
          AND mobile      = @MOBILE
          AND is_active   = 1;

        IF @ADMIN_ID IS NULL
            THROW 50010, 'ADMIN NOT FOUND OR INACTIVE', 1;

        -- Purane unused OTPs expire karo
        UPDATE otp_sessions
        SET is_used = 1
        WHERE admin_id = @ADMIN_ID
          AND purpose  = 'ADMIN_LOGIN'
          AND is_used  = 0;

        -- Naya OTP insert karo
        INSERT INTO otp_sessions
            (mobile, otp_code, card_id, depot_id, admin_id, purpose,
             ip_address, attempt_count, is_used, expires_at, verified_at, created_at)
        VALUES
            (@MOBILE, @OTP_CODE, NULL, NULL, @ADMIN_ID, 'ADMIN_LOGIN',
             NULL, 0, 0, DATEADD(MINUTE, 3, GETDATE()), NULL, GETDATE());

        COMMIT TRANSACTION;

        SELECT 'OTP SENT' AS MESSAGE, @ADMIN_ID AS ADMIN_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

END;
GO


-- ==============================================================
-- 7. ADMIN_LOGIN_PROC
-- ==============================================================
CREATE OR ALTER PROCEDURE ADMIN_LOGIN_PROC
(
    @EMPLOYEE_ID VARCHAR(50),
    @MOBILE      CHAR(10),
    @OTP_CODE    CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- VALIDATIONS
    IF @EMPLOYEE_ID IS NULL OR LEN(TRIM(@EMPLOYEE_ID)) = 0
        THROW 50003, 'INVALID EMPLOYEE ID', 1;

    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        THROW 50004, 'INVALID MOBILE NUMBER', 1;

    IF @OTP_CODE IS NULL OR LEN(TRIM(@OTP_CODE)) <> 6
        THROW 50005, 'INVALID OTP', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @ADMIN_ID INT;

        SELECT @ADMIN_ID = admin_id
        FROM admins
        WHERE employee_id = @EMPLOYEE_ID
          AND mobile      = @MOBILE
          AND is_active   = 1;

        IF @ADMIN_ID IS NULL
            THROW 50010, 'ADMIN NOT FOUND OR INACTIVE', 1;

        -- OTP valid hai?
        IF NOT EXISTS (
            SELECT 1
            FROM otp_sessions
            WHERE admin_id   = @ADMIN_ID
              AND mobile     = @MOBILE
              AND otp_code   = @OTP_CODE
              AND purpose    = 'ADMIN_LOGIN'
              AND is_used    = 0
              AND expires_at > GETDATE()
        )
            THROW 50007, 'OTP EXPIRED OR INVALID', 1;

        -- OTP mark as used
        UPDATE otp_sessions
        SET is_used    = 1,
            verified_at = GETDATE()
        WHERE admin_id   = @ADMIN_ID
          AND mobile     = @MOBILE
          AND otp_code   = @OTP_CODE
          AND purpose    = 'ADMIN_LOGIN'
          AND is_used    = 0
          AND expires_at > GETDATE();

        IF @@ROWCOUNT = 0
            THROW 5011, 'LOGIN FAILED', 1;

        -- Last login update karo
        UPDATE admins
        SET last_login_at = GETDATE()
        WHERE admin_id = @ADMIN_ID;

        COMMIT TRANSACTION;

        -- Admin details return karo
        SELECT
            a.admin_id,
            a.full_name,
            a.employee_id,
            a.email,
            a.mobile,
            a.role,
            s.state_name,
            di.district_name,
            'LOGIN SUCCESS' AS message
        FROM admins a
        LEFT JOIN states    s  ON a.state_id    = s.state_id
        LEFT JOIN districts di ON a.district_id = di.district_id
        WHERE a.admin_id = @ADMIN_ID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

END;
GO






-- ==============================================================
-- LOGIN PROCESS ENDS HERE--
-- ==============================================================




SELECT * FROM rc_applications

-- ==============================================================
-- RC APPLY PROC                         STAGE -1
-- ==============================================================
CREATE OR ALTER PROCEDURE RC_APP_STEP1_PROC
(
    @CATEGORY        VARCHAR(10),
    @NAME_HI         NVARCHAR(150),
    @NAME_EN         VARCHAR(150),
    @DOB             DATE,
    @GENDER          VARCHAR(10),
    @AADHAAR         CHAR(12),
    @MOBILE          CHAR(10),
    @EMAIL           VARCHAR(150)  = NULL,
    @CASTE_CATEGORY  VARCHAR(20)   = NULL,
    @ANNUAL_INCOME   DECIMAL(10,2) = NULL,
    @OCCUPATION      VARCHAR(50)   = NULL,
    @BANK_ACCOUNT    VARCHAR(20)   = NULL,
    @IFSC_CODE       VARCHAR(11)   = NULL,
    @BANK_NAME       VARCHAR(100)  = NULL
 
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
 
    -- -------------------------
    -- VALIDATIONS
    -- -------------------------
    IF @CATEGORY IS NULL OR @CATEGORY NOT IN ('APL','BPL','AAY','PHH')
        THROW 50100, 'INVALID CATEGORY — APL/BPL/AAY/PHH', 1;
 
    IF @NAME_EN IS NULL OR LEN(TRIM(@NAME_EN)) < 3
        THROW 50100, 'INVALID NAME', 1;
 
    IF @GENDER IS NULL OR @GENDER NOT IN ('M','F','Other')
        THROW 50100, 'INVALID GENDER', 1;
 
    IF @AADHAAR IS NULL OR LEN(TRIM(@AADHAAR)) <> 12
        OR @AADHAAR LIKE '%[^0-9]%'
        THROW 50105, 'INVALID AADHAAR NUMBER', 1;
 
    IF @MOBILE IS NULL OR LEN(TRIM(@MOBILE)) <> 10
        OR @MOBILE LIKE '%[^0-9]%'
        THROW 50104, 'INVALID MOBILE NUMBER', 1;
 
    IF @ANNUAL_INCOME IS NOT NULL AND @ANNUAL_INCOME < 0
        THROW 50100, 'INVALID ANNUAL INCOME', 1;
 
    BEGIN TRY
        BEGIN TRANSACTION;
 
        -- Aadhaar blacklist check
        IF EXISTS (
            SELECT 1 FROM blacklist
            WHERE aadhaar_number = @AADHAAR
              AND is_active = 1
              AND (expires_at IS NULL OR expires_at > GETDATE())
        )
            THROW 50103, 'AADHAAR IS BLACKLISTED', 1;
 
        -- Aadhaar already active RC mein hai?
        IF EXISTS (
            SELECT 1 FROM ration_cards
            WHERE aadhaar_number = @AADHAAR
              AND status NOT IN ('surrendered','expired')
        )
            THROW 50101, 'AADHAAR ALREADY HAS AN ACTIVE RATION CARD', 1;
 
        -- Aadhaar already pending application mein hai?
        IF EXISTS (
            SELECT 1 FROM rc_applications
            WHERE aadhaar_number = @AADHAAR
              AND status IN ('new','pending')
        )
            THROW 50102, 'AADHAAR ALREADY HAS A PENDING APPLICATION', 1;
 
        -- Application number generate karo
       DECLARE @APP_NUMBER VARCHAR(20);

SET @APP_NUMBER =
    'APP' +
    CONVERT(VARCHAR(8), GETDATE(), 112) +
    RIGHT('0000' + CAST(NEXT VALUE FOR dbo.SEQ_APP_NUMBER AS VARCHAR(10)), 4);
 
        -- Step 1 data insert karo
        INSERT INTO rc_applications
        (
            application_number,
            applicant_name, applicant_name_hi,
            dob, gender,
            aadhaar_number, mobile, email,
            requested_category,
            caste_category, annual_income, occupation,
            bank_account, ifsc_code, bank_name,
            -- Baaki fields Step 2 mein aayengi
            address, pincode, district_id,
            member_count, reason,
            status, applied_at
        )
       VALUES
(
    @APP_NUMBER,
    @NAME_EN, @NAME_HI,
    @DOB, @GENDER,
    @AADHAAR, @MOBILE, @EMAIL,
    @CATEGORY,
    @CASTE_CATEGORY, @ANNUAL_INCOME, @OCCUPATION,
    @BANK_ACCOUNT, @IFSC_CODE, @BANK_NAME,

   -- Placeholders — Step 2 update karega
'PENDING', '000000', NULL,
1, 'PENDING',
'new', GETDATE()
);

        COMMIT TRANSACTION;
        SELECT @APP_NUMBER AS APPLICATION_NUMBER,
        'STEP 1 SAVED' AS MESSAGE;

        END TRY
          BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
 
END;
GO



-- ==============================================================
-- RC APPLY PROC                         STAGE - 2
-- ==============================================================
CREATE OR ALTER PROCEDURE RC_APP_STEP2_PROC
(
@APP_NUMBER VARCHAR(20),
@STATE_NAME VARCHAR(50),
@DISTRICT_NAME VARCHAR(50),
@TEHSIL VARCHAR(50),
@VILLAGE VARCHAR(150),
@PANCHAYAT VARCHAR(50),
@PINCODE CHAR (6),
@ADRESS VARCHAR(MAX),
@AREA_TYPE VARCHAR(10),
@DEPOT_CODE VARCHAR(30),
@OLD_RATION_CARD_NUMBER VARCHAR(30),
@REASON VARCHAR(MAX)
)
AS BEGIN 
SET NOCOUNT ON
SET XACT_ABORT ON

 IF @APP_NUMBER IS NULL OR LEN(TRIM(@APP_NUMBER)) = 0
        THROW 50100, 'INVALID APPLICATION NUMBER', 1;


           IF @PINCODE IS NULL OR LEN(TRIM(@PINCODE)) <> 6
        OR @PINCODE LIKE '%[^0-9]%'
        THROW 50106, 'INVALID PINCODE', 1;


          IF @ADRESS IS NULL OR LEN(TRIM(@ADRESS)) < 5
        THROW 50100, 'INVALID ADDRESS', 1;


        BEGIN TRY
        BEGIN TRANSACTION

    
    IF NOT EXISTS(
    SELECT 1 FROM 
    rc_applications
    WHERE 
    application_number=@APP_NUMBER AND
    status='new'
    
    )
     THROW 50107, 'APPLICATION NOT FOUND OR ALREADY SUBMITTED', 1;

    
    DECLARE @DISTRICT_ID INT
    
    SELECT
    @DISTRICT_ID=district_id
    FROM districts
    WHERE district_name=@DISTRICT_NAME

     IF @DISTRICT_ID IS NULL
      THROW 50109, 'DISTRICT NOT FOUND', 1;

      DECLARE @DEPOT_ID INT

      SELECT
      @DEPOT_ID=depot_id
      FROM depots
      WHERE depot_code=@DEPOT_CODE

      IF @DEPOT_ID IS NULL
      THROW 50100, 'SELECTED DEPOT NOT FOUND OR INACTIVE', 1;

      UPDATE rc_applications
      SET 
      district_id=@DISTRICT_ID,
      tehsil=@TEHSIL,
      village_ward=@VILLAGE,
      panchayat=@PANCHAYAT,
      pincode=@PINCODE,
      address=@ADRESS,
      area_type=@AREA_TYPE,
      preferred_depot_id=@DEPOT_ID,
      old_card_number=@OLD_RATION_CARD_NUMBER,
      reason=@REASON,
      status='new'

  WHERE 
  application_number=@APP_NUMBER AND
  status='new' ;

  IF @@ROWCOUNT=0
  THROW 50107, 'APPLICATION UPDATE FAILED', 1;

  COMMIT TRANSACTION ;

  SELECT 
  @APP_NUMBER AS APPLICATION_NUMBER,
  'STEP 2 SAVED' AS MESSAGE;

  END TRY

  BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  THROW ;
  END CATCH;

  END;
  GO






  -- ==============================================================
-- RC APPLY PROC                         STAGE - 3
-- ==============================================================

CREATE OR ALTER PROCEDURE RC_APP_STEP3_PROC
(
    @APP_NUMBER      VARCHAR(20),

    -- Head of family
    @HEAD_NAME       VARCHAR(150),
    @HEAD_NAME_HI    NVARCHAR(150) = NULL,
    @HEAD_DOB        DATE = NULL,
    @HEAD_GENDER     VARCHAR(10),
    @HEAD_AADHAAR    CHAR(12) = NULL,

    -- Other family members JSON
    -- Format:
    -- [
    --   {
    --     "name":"Ram Kumar",
    --     "name_hi":"राम कुमार",
    --     "dob":"1990-01-01",
    --     "gender":"M",
    --     "relation":"Son",
    --     "aadhaar":"123456789012"
    --   }
    -- ]
    @MEMBERS_JSON    NVARCHAR(MAX) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- BASIC VALIDATIONS
    ----------------------------------------------------
    IF @APP_NUMBER IS NULL OR LEN(TRIM(@APP_NUMBER)) = 0
        THROW 50100, 'INVALID APPLICATION NUMBER', 1;

    IF @HEAD_NAME IS NULL OR LEN(TRIM(@HEAD_NAME)) < 3
        THROW 50100, 'INVALID HEAD NAME', 1;

    IF @HEAD_GENDER IS NULL OR @HEAD_GENDER NOT IN ('M','F','Other')
        THROW 50100, 'INVALID HEAD GENDER', 1;

    IF @HEAD_AADHAAR IS NOT NULL
       AND (
            LEN(TRIM(@HEAD_AADHAAR)) <> 12
            OR @HEAD_AADHAAR LIKE '%[^0-9]%'
       )
        THROW 50105, 'INVALID HEAD AADHAAR', 1;

    IF @MEMBERS_JSON IS NOT NULL
       AND LEN(TRIM(@MEMBERS_JSON)) > 0
       AND ISJSON(@MEMBERS_JSON) <> 1
        THROW 50100, 'INVALID MEMBERS JSON', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- APPLICATION FIND
        ----------------------------------------------------
        DECLARE 
            @APP_ID INT,
            @APP_AADHAAR CHAR(12);

        SELECT
            @APP_ID      = application_id,
            @APP_AADHAAR = aadhaar_number
        FROM rc_applications
        WHERE application_number = @APP_NUMBER
          AND status = 'new';

        IF @APP_ID IS NULL
            THROW 50107, 'APPLICATION NOT FOUND OR INVALID STATUS', 1;

        ----------------------------------------------------
        -- HEAD AADHAAR MUST MATCH APPLICANT AADHAAR
        ----------------------------------------------------
        IF @HEAD_AADHAAR IS NOT NULL 
           AND @HEAD_AADHAAR <> @APP_AADHAAR
            THROW 50105, 'HEAD AADHAAR MUST MATCH APPLICANT AADHAAR', 1;

        ----------------------------------------------------
        -- DELETE OLD MEMBERS FOR THIS APPLICATION
        -- Application stage me:
        -- family_members.card_id = rc_applications.application_id
        ----------------------------------------------------
        DELETE FROM family_members
        WHERE card_id = @APP_ID;

        ----------------------------------------------------
        -- INSERT HEAD MEMBER
        -- IMPORTANT:
        -- Jab tak application approve nahi hoti,
        -- is_active = 0 hi rahega.
        ----------------------------------------------------
        INSERT INTO family_members
        (
            card_id,
            full_name,
            full_name_hi,
            dob,
            gender,
            relation,
            aadhaar_number,
            is_head,
            is_active,
            removed_at,
            removed_by
        )
        VALUES
        (
            @APP_ID,
            TRIM(@HEAD_NAME),
            NULLIF(TRIM(@HEAD_NAME_HI), ''),
            @HEAD_DOB,
            @HEAD_GENDER,
            'Head',
            @HEAD_AADHAAR,
            1,
            0,
            NULL,
            NULL
        );

        ----------------------------------------------------
        -- INSERT OTHER FAMILY MEMBERS
        ----------------------------------------------------
        IF @MEMBERS_JSON IS NOT NULL AND LEN(TRIM(@MEMBERS_JSON)) > 2
        BEGIN

            ------------------------------------------------
            -- JSON DATA VALIDATION
            ------------------------------------------------
            IF EXISTS
            (
                SELECT 1
                FROM OPENJSON(@MEMBERS_JSON)
                WITH
                (
                    name     VARCHAR(150) '$.name',
                    gender   VARCHAR(10)  '$.gender',
                    relation VARCHAR(50)  '$.relation',
                    aadhaar  VARCHAR(12)  '$.aadhaar'
                ) AS m
                WHERE 
                    m.name IS NULL 
                    OR LEN(TRIM(m.name)) < 2
                    OR m.gender IS NULL
                    OR m.gender NOT IN ('M','F','Other')
                    OR m.relation IS NULL
                    OR LEN(TRIM(m.relation)) = 0
                    OR (
                        NULLIF(TRIM(m.aadhaar), '') IS NOT NULL
                        AND (
                            LEN(TRIM(m.aadhaar)) <> 12
                            OR m.aadhaar LIKE '%[^0-9]%'
                        )
                    )
            )
                THROW 50100, 'INVALID FAMILY MEMBER DETAILS', 1;

            ------------------------------------------------
            -- INSERT VALID MEMBERS
            -- IMPORTANT:
            -- Application approve hone tak is_active = 0
            ------------------------------------------------
            INSERT INTO family_members
            (
                card_id,
                full_name,
                full_name_hi,
                dob,
                gender,
                relation,
                aadhaar_number,
                is_head,
                is_active,
                removed_at,
                removed_by
            )
            SELECT
                @APP_ID,
                TRIM(m.name),
                NULLIF(TRIM(m.name_hi), ''),
                TRY_CAST(m.dob AS DATE),
                m.gender,
                TRIM(m.relation),
                NULLIF(TRIM(m.aadhaar), ''),
                0,
                0,
                NULL,
                NULL
            FROM OPENJSON(@MEMBERS_JSON)
            WITH
            (
                name     VARCHAR(150) '$.name',
                name_hi  NVARCHAR(150) '$.name_hi',
                dob      VARCHAR(20)  '$.dob',
                gender   VARCHAR(10)  '$.gender',
                relation VARCHAR(50)  '$.relation',
                aadhaar  VARCHAR(12)  '$.aadhaar'
            ) AS m;
        END;

        ----------------------------------------------------
        -- SAFETY FIX:
        -- new application ke members active nahi rehne chahiye.
        -- Agar kisi purane/manual insert ki wajah se active ho gaya,
        -- yahan force inactive kar denge.
        ----------------------------------------------------
        UPDATE family_members
        SET 
            is_active = 0,
            removed_at = NULL,
            removed_by = NULL
        WHERE card_id = @APP_ID;

        ----------------------------------------------------
        -- UPDATE MEMBER COUNT
        ----------------------------------------------------
        DECLARE @MEMBER_COUNT INT;

        SELECT @MEMBER_COUNT = COUNT(*)
        FROM family_members
        WHERE card_id = @APP_ID;

        UPDATE rc_applications
        SET member_count = @MEMBER_COUNT
        WHERE application_id = @APP_ID;

        COMMIT TRANSACTION;

        SELECT
            @APP_NUMBER   AS application_number,
            @MEMBER_COUNT AS total_members,
            'STEP 3 SAVED' AS message;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO
 
-- ==============================================================
-- RC APPLY PROC                         STAGE - 4

-- ==============================================================
CREATE OR ALTER PROCEDURE RC_APP_DOC_UPLOAD_PROC
(
    @APP_NUMBER  VARCHAR(20),
    @DOC_TYPE    VARCHAR(20),
    @FILE_PATH   VARCHAR(500),
    @FILE_NAME   VARCHAR(255) = NULL,
    @FILE_SIZE   INT          = NULL,
    @IS_FINAL    BIT          = 0    
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
 
    -- VALIDATIONS
    IF @APP_NUMBER IS NULL OR LEN(TRIM(@APP_NUMBER)) = 0
        THROW 50100, 'INVALID APPLICATION NUMBER', 1;
 
    IF @DOC_TYPE IS NULL OR @DOC_TYPE NOT IN
        ('aadhaar','photo','income','residence','birth','bank','caste','marriage','other')
        THROW 50111, 'INVALID DOCUMENT TYPE', 1;
 
    IF @FILE_PATH IS NULL OR LEN(TRIM(@FILE_PATH)) = 0
        THROW 50100, 'INVALID FILE PATH', 1;
 
    IF @FILE_SIZE IS NOT NULL AND @FILE_SIZE > 2097152
        THROW 50100, 'FILE SIZE EXCEEDS 2MB LIMIT', 1;
 
    BEGIN TRY
        BEGIN TRANSACTION;
 
       
        DECLARE @APP_ID INT;
 
        SELECT @APP_ID = application_id
        FROM rc_applications
        WHERE application_number = @APP_NUMBER
          AND status = 'new';
 
        IF @APP_ID IS NULL
            THROW 50107, 'APPLICATION NOT FOUND OR INVALID STATUS', 1;
 
        
        IF EXISTS (
            SELECT 1 FROM rc_documents
            WHERE application_id = @APP_ID
              AND doc_type = @DOC_TYPE
        )
        BEGIN
            UPDATE rc_documents
            SET file_path   = @FILE_PATH,
                file_name   = @FILE_NAME,
                file_size   = @FILE_SIZE,
                uploaded_at = GETDATE(),
                verified    = 0
            WHERE application_id = @APP_ID
              AND doc_type = @DOC_TYPE;
        END
        ELSE
        BEGIN
            INSERT INTO rc_documents
                (application_id, doc_type, file_path,
                 file_name, file_size, uploaded_at, verified)
            VALUES
                (@APP_ID, @DOC_TYPE, @FILE_PATH,
                 @FILE_NAME, @FILE_SIZE, GETDATE(), 0);
        END;
 
        IF @IS_FINAL = 1
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM rc_documents
        WHERE application_id = @APP_ID 
          AND doc_type = 'aadhaar'
    )
        THROW 50100, 'AADHAAR DOCUMENT IS MANDATORY', 1;

    IF NOT EXISTS (
        SELECT 1 FROM rc_documents
        WHERE application_id = @APP_ID 
          AND doc_type = 'photo'
    )
        THROW 50100, 'PHOTO DOCUMENT IS MANDATORY', 1;

    UPDATE rc_applications
    SET status = 'pending'
    WHERE application_id = @APP_ID;

    INSERT INTO rc_status_history
        (app_id, old_status, new_status, changed_by, remark, changed_at)
    VALUES
        (@APP_ID, 'new', 'pending', NULL, 'APPLICATION SUBMITTED BY APPLICANT', GETDATE());
END;
 
        COMMIT TRANSACTION;
 
        SELECT
            @APP_NUMBER                     AS application_number,
            @DOC_TYPE                       AS doc_type,
            CASE WHEN @IS_FINAL = 1
                THEN 'APPLICATION SUBMITTED SUCCESSFULLY'
                ELSE 'DOCUMENT UPLOADED'
            END                             AS message;
 
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
 
END;
GO


-- ==============================================================
-- RATION CARD APPLY PROCESS END HERE--
-- ==============================================================



-- ==============================================================
-- RATION CARD APPROVAL PROCESS START HERE
-- ==============================================================

CREATE OR ALTER PROCEDURE RATION_CARD_REVIEW_PROCESS
(
    @ADMIN_ID            INT,
    @APPLICATION_NUMBER  VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- VALIDATION: INPUT CHECK
    ----------------------------------------------------
    IF @ADMIN_ID IS NULL
        THROW 6001, 'INVALID ADMIN ID', 1;

    IF @APPLICATION_NUMBER IS NULL OR LEN(TRIM(@APPLICATION_NUMBER)) = 0
        THROW 6002, 'RC APPLICATION NOT FOUND OR INVALID', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- VALIDATION: ADMIN CHECK
        ----------------------------------------------------
        IF NOT EXISTS (
            SELECT 1 
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 6003, 'ADMIN NOT FOUND OR INACTIVE', 1;

        ----------------------------------------------------
        -- VALIDATION: APPLICATION CHECK
        ----------------------------------------------------
        IF NOT EXISTS (
            SELECT 1
            FROM rc_applications
            WHERE application_number = @APPLICATION_NUMBER
              AND status = 'pending'
        )
            THROW 6004, 'APPLICATION NOT FOUND OR NOT IN PENDING STATE', 1;

        ----------------------------------------------------
        -- UPDATE REVIEW DETAILS
        ----------------------------------------------------
        UPDATE rc_applications
        SET 
            reviewed_by = @ADMIN_ID,
            reviewed_at = GETDATE()
        WHERE application_number = @APPLICATION_NUMBER
          AND status = 'pending';

        IF @@ROWCOUNT = 0
            THROW 6005, 'UPDATE FAILED', 1;

        ----------------------------------------------------
        -- COMMIT TRANSACTION
        ----------------------------------------------------
        COMMIT TRANSACTION;

        ----------------------------------------------------
        -- SUCCESS RESPONSE
        ----------------------------------------------------
        SELECT 
            @APPLICATION_NUMBER AS application_number,
            'APPLICATION REVIEWED SUCCESSFULLY' AS message;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO





CREATE OR ALTER PROCEDURE RATION_CARD_REJECT_PROCESS
(
    @APPLICATION_NUMBER VARCHAR(30),
    @ADMIN_ID           INT,
    @REASON             VARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- VALIDATION: INPUT CHECK
    ----------------------------------------------------
    IF @ADMIN_ID IS NULL
        THROW 6006, 'INVALID ADMIN ID', 1;

    IF @APPLICATION_NUMBER IS NULL OR LEN(TRIM(@APPLICATION_NUMBER)) = 0
        THROW 6007, 'RC APPLICATION NOT FOUND OR INVALID', 1;

    IF @REASON IS NULL OR LEN(TRIM(@REASON)) = 0
        THROW 6008, 'REASON IS REQUIRED FOR REJECTION', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- VALIDATION: ADMIN CHECK
        ----------------------------------------------------
        IF NOT EXISTS (
            SELECT 1 
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 6009, 'ADMIN NOT FOUND OR INACTIVE', 1;

        ----------------------------------------------------
        -- FETCH APPLICATION ID WITH LOCK
        ----------------------------------------------------
        DECLARE @APPLICATION_ID INT;

        SELECT 
            @APPLICATION_ID = application_id
        FROM rc_applications WITH (UPDLOCK, ROWLOCK)
        WHERE application_number = @APPLICATION_NUMBER
          AND status = 'pending';

        IF @APPLICATION_ID IS NULL
            THROW 6010, 'APPLICATION NOT FOUND OR NOT IN PENDING STATE', 1;

        ----------------------------------------------------
        -- UPDATE APPLICATION AS REJECTED
        ----------------------------------------------------
        UPDATE rc_applications
        SET 
            status       = 'rejected',
            reason       = @REASON,
            admin_remark = @REASON,
            reviewed_by  = @ADMIN_ID,
            reviewed_at  = GETDATE()
        WHERE application_id = @APPLICATION_ID
          AND status = 'pending';

        IF @@ROWCOUNT = 0
            THROW 6011, 'APPLICATION UPDATE FAILED', 1;

        ----------------------------------------------------
        -- DEACTIVATE MEMBERS ADDED FOR THIS APPLICATION
        -- Application stage me family_members.card_id = rc_applications.application_id
        ----------------------------------------------------
        UPDATE family_members
        SET 
            is_active  = 0,
            removed_at = GETDATE(),
            removed_by = @ADMIN_ID
        WHERE card_id = @APPLICATION_ID;

        ----------------------------------------------------
        -- MARK UPLOADED DOCUMENTS AS NOT VERIFIED
        ----------------------------------------------------
        UPDATE rc_documents
        SET 
            verified    = 0,
            verified_by = NULL
        WHERE application_id = @APPLICATION_ID;

        ----------------------------------------------------
        -- STATUS HISTORY LOG
        ----------------------------------------------------
        INSERT INTO rc_status_history (
            app_id,
            old_status,
            new_status,
            changed_by,
            remark,
            changed_at
        )
        VALUES (
            @APPLICATION_ID,
            'pending',
            'rejected',
            @ADMIN_ID,
            @REASON,
            GETDATE()
        );

        ----------------------------------------------------
        -- COMMIT TRANSACTION
        ----------------------------------------------------
        COMMIT TRANSACTION;

        ----------------------------------------------------
        -- SUCCESS RESPONSE
        ----------------------------------------------------
        SELECT 
            @APPLICATION_NUMBER AS application_number,
            @APPLICATION_ID AS application_id,
            'APPLICATION REJECTED SUCCESSFULLY' AS message;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO












    CREATE OR ALTER PROCEDURE RATION_CARD_APPROVE_PROCESS
(
    @APPLICATION_NUMBER VARCHAR(30),
    @ADMIN_ID INT
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- VALIDATION
    ----------------------------------------------------
    IF @ADMIN_ID IS NULL
        THROW 6011, 'INVALID ADMIN ID', 1;

    IF @APPLICATION_NUMBER IS NULL OR LEN(TRIM(@APPLICATION_NUMBER)) = 0
        THROW 6012, 'INVALID APPLICATION NUMBER', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- STEP 1: FETCH APPLICATION (LOCKED)
        ----------------------------------------------------
        DECLARE 
            @APPLICATION_ID INT,
            @DEPOT_ID INT,
            @DISTRICT_ID INT,
            @CARD_CATEGORY VARCHAR(10),
            @HEAD_NAME VARCHAR(150),
            @HEAD_NAME_HI NVARCHAR(150),
            @DOB DATE,
            @GENDER VARCHAR(10),
            @AADHAAR_NUMBER VARCHAR(12),
            @MOBILE VARCHAR(10),
            @EMAIL VARCHAR(150),
            @CASTE VARCHAR(20),
            @ANNUAL_INCOME DECIMAL(10,2),
            @OCCUPATION VARCHAR(50),
            @MEMBER_COUNT INT,
            @BANK_ACC VARCHAR(20),
            @IFSC_CODE VARCHAR(11),
            @BANK_NAME VARCHAR(100),
            @ADDRESS VARCHAR(MAX),
            @PINCODE CHAR(6),
            @TEHSIL VARCHAR(50),
            @VILLAGE_WARD VARCHAR(100),
            @PANCHAYAT VARCHAR(100),
            @AREA_TYPE VARCHAR(10),
            @OLD_CARD_NUMBER VARCHAR(20);

        SELECT
            @APPLICATION_ID = application_id,
            @DEPOT_ID = preferred_depot_id,
            @DISTRICT_ID = district_id,
            @CARD_CATEGORY = requested_category,
            @HEAD_NAME = applicant_name,
            @HEAD_NAME_HI = applicant_name_hi,
            @DOB = dob,
            @GENDER = gender,
            @AADHAAR_NUMBER = aadhaar_number,
            @MOBILE = mobile,
            @EMAIL = email,
            @CASTE = caste_category,
            @ANNUAL_INCOME = annual_income,
            @OCCUPATION = occupation,
            @MEMBER_COUNT = member_count,
            @BANK_ACC = bank_account,
            @IFSC_CODE = ifsc_code,
            @BANK_NAME = bank_name,
            @ADDRESS = address,
            @PINCODE = pincode,
            @TEHSIL = tehsil,
            @VILLAGE_WARD = village_ward,
            @PANCHAYAT = panchayat,
            @AREA_TYPE = area_type,
            @OLD_CARD_NUMBER = old_card_number
        FROM rc_applications WITH (UPDLOCK, ROWLOCK)
        WHERE application_number = @APPLICATION_NUMBER
          AND status = 'pending';

        IF @APPLICATION_ID IS NULL
            THROW 6014, 'APPLICATION NOT FOUND OR NOT IN PENDING STATE', 1;

        ----------------------------------------------------
        -- STEP 2: ADMIN VALIDATION
        ----------------------------------------------------
        IF NOT EXISTS (
            SELECT 1 FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 6013, 'ADMIN NOT FOUND OR INACTIVE', 1;

        ----------------------------------------------------
        -- STEP 3: VERIFY DOCUMENTS FIRST
        ----------------------------------------------------
        UPDATE rc_documents
        SET verified = 1,
            verified_by = @ADMIN_ID
        WHERE application_id = @APPLICATION_ID;

        ----------------------------------------------------
        -- STEP 4: FINAL DOCUMENT CHECK
        ----------------------------------------------------
        IF NOT EXISTS (
            SELECT 1 FROM rc_documents
            WHERE application_id = @APPLICATION_ID
              AND doc_type IN ('aadhaar','photo')
              AND verified = 1
        )
            THROW 7001, 'MANDATORY DOCUMENTS NOT VERIFIED', 1;

        ----------------------------------------------------
        -- STEP 5: INSERT RATION CARD
        ----------------------------------------------------
        DECLARE @CARD_ID INT;

        INSERT INTO ration_cards (
            card_category,
            card_number,
            depot_id,
            district_id,
            head_name,
            head_name_hi,
            dob,
            gender,
            aadhaar_number,
            mobile,
            alternate_mobile,
            email,
            caste_category,
            annual_income,
            occupation,
            member_count,
            bank_account,
            ifsc_code,
            bank_name,
            address,
            pincode,
            tehsil,
            village_ward,
            panchayat,
            area_type,
            old_card_number,
            status,
            issue_date,
            expiry_date,
            approved_by,
            created_at,
            updated_at
        )
        VALUES (
            @CARD_CATEGORY,
            'RC' + RIGHT('000000' + CAST(NEXT VALUE FOR SEQ_RC_NUMBER AS VARCHAR(20)), 6),
            @DEPOT_ID,
            @DISTRICT_ID,
            @HEAD_NAME,
            @HEAD_NAME_HI,
            @DOB,
            @GENDER,
            @AADHAAR_NUMBER,
            @MOBILE,
            NULL,
            @EMAIL,
            @CASTE,
            @ANNUAL_INCOME,
            @OCCUPATION,
            @MEMBER_COUNT,
            @BANK_ACC,
            @IFSC_CODE,
            @BANK_NAME,
            @ADDRESS,
            @PINCODE,
            @TEHSIL,
            @VILLAGE_WARD,
            @PANCHAYAT,
            @AREA_TYPE,
            @OLD_CARD_NUMBER,
            'active',
            GETDATE(),
            NULL,
            @ADMIN_ID,
            GETDATE(),
            GETDATE()
        );

        SET @CARD_ID = SCOPE_IDENTITY();

        ----------------------------------------------------
        -- STEP 6: LINK FAMILY MEMBERS
        ----------------------------------------------------
        UPDATE family_members
        SET card_id = @CARD_ID,is_active=1
        WHERE card_id = @APPLICATION_ID;

        ----------------------------------------------------
        -- STEP 7: UPDATE APPLICATION STATUS (LAST STEP)
        ----------------------------------------------------
        UPDATE rc_applications
        SET status = 'approved',
            card_id = @CARD_ID,
            reviewed_by = @ADMIN_ID,
            reviewed_at = GETDATE()
        WHERE application_id = @APPLICATION_ID;

        ----------------------------------------------------
        -- STEP 8: STATUS HISTORY LOG
        ----------------------------------------------------
        INSERT INTO rc_status_history (
            app_id,
            old_status,
            new_status,
            changed_by,
            remark,
            changed_at
        )
        VALUES (
            @APPLICATION_ID,
            'pending',
            'approved',
            @ADMIN_ID,
            'APPLICATION APPROVED',
            GETDATE()
        );

        ----------------------------------------------------
        -- SUCCESS
        ----------------------------------------------------
        COMMIT TRANSACTION;

        SELECT
            @APPLICATION_NUMBER AS application_number,
            @CARD_ID AS card_id,
            'APPLICATION APPROVED SUCCESSFULLY' AS message;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

END;
GO







-- ==============================================================
-- RATION CARD UPDATE REQUEST START HERE
-- ==============================================================
CREATE OR ALTER PROCEDURE RC_UPDATE_REQUEST_ADD_MEMBER_PROC
(
@INPUT_DETAILS VARCHAR(MAX),
@RELATION VARCHAR(150),
@DOB DATE,
@AADHAR_NUMBER VARCHAR(12),
@CARD_NUMBER VARCHAR(30)

)
AS BEGIN


SET NOCOUNT ON 
SET XACT_ABORT ON

 IF @CARD_NUMBER IS NULL
 THROW 7002,'INVALID CARD NUMBER',1;

 IF @RELATION IS NULL
 THROW 7003,'INVALID RELATION',1;
 

 IF @DOB IS NULL
 THROW 7004,'INVALID DOB',1;

IF @AADHAR_NUMBER LIKE '%[^0-9]%'
   OR LEN(@AADHAR_NUMBER) <> 12
THROW 7005,'INVALID AADHAAR FORMAT',1;

 BEGIN TRY
 BEGIN TRANSACTION

 IF NOT EXISTS(
 SELECT 1 FROM
            ration_cards
            WHERE card_number=@CARD_NUMBER AND 
            status='active'
 )

 THROW 7006,'INVALID DETAILS',1;



 DECLARE @CARD_ID INT
 DECLARE @MOBILE VARCHAR(10)

 SELECT
 @CARD_ID=card_id,
 @MOBILE=mobile
 FROM ration_cards
 WHERE card_number=@CARD_NUMBER

 IF @CARD_ID IS NULL
 THROW 7007 ,'INVALID CARD NUMBER',1;

 IF @MOBILE IS NULL
 THROW 7008,'INVALID MOBILE NO',1;


 IF EXISTS (
    SELECT 1
    FROM family_members
    WHERE aadhaar_number = @AADHAR_NUMBER
      AND is_active = 1
)
THROW 7010,'MEMBER ALREADY EXISTS',1;




IF EXISTS (
    SELECT 1
    FROM rc_update_requests
    WHERE card_id = @CARD_ID
      AND update_type = 'add_member'
      AND detail LIKE '%' + @AADHAR_NUMBER + '%'
      AND status IN ('pending','reviewed')
)
THROW 7011,'ADD MEMBER REQUEST ALREADY PENDING',1;
 





   DECLARE @UPDATE_NUMBER VARCHAR(30);

        SET @UPDATE_NUMBER =
            'UPD' +
            RIGHT(
                '000000' +
                CAST(NEXT VALUE FOR SEQ_UPDATE_REQUEST AS VARCHAR(20)),
                6
            );



            DECLARE @DETAILS VARCHAR(MAX)

            SET @DETAILS=
            @INPUT_DETAILS+','+@RELATION+','+CAST(@DOB AS VARCHAR(20))+','+@AADHAR_NUMBER





 INSERT INTO rc_update_requests(
 update_number,
 card_id,
 card_number,
 mobile,
 update_type,
 update_type_hi,
 update_type_en,
 detail,
 detail_hi,
 doc_path,
 status,
 admin_remark,
 requested_at,
 reviewed_at,
 reviewed_by 
 )
 VALUES(
 @UPDATE_NUMBER,
 @CARD_ID,
 @CARD_NUMBER,
 @MOBILE,
 'add_member',
 NULL,
 NULL,
 @DETAILS,
 NULL,
 NULL,
 'pending',
 NULL,
SYSUTCDATETIME(),
 NULL,
 NULL
 )

 COMMIT TRANSACTION

 SELECT @UPDATE_NUMBER AS UPDATE_REQUEST_NUMBER,
 'UPDATE REQUEST SENT'
 AS MESSAGE;


 END TRY


 BEGIN CATCH

 IF @@TRANCOUNT>0
 ROLLBACK TRANSACTION;
 THROW ;

 END CATCH
 END


 





 -- ==============================================================
-- RATION CARD UPDATE REQUEST  REJECT START HERE
-- ==============================================================

CREATE OR ALTER PROCEDURE RC_UPDATE_REQUEST_ADD_MEMBER_REJECT_PROC
(
    @ADMIN_ID       INT,
    @UPDATE_NUMBER  VARCHAR(30),
    @ADMIN_REMARKS  VARCHAR(500)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- INPUT VALIDATION
    ----------------------------------------------------
    IF @ADMIN_ID IS NULL
        THROW 59101, 'INVALID ADMIN ID', 1;

    IF @UPDATE_NUMBER IS NULL OR LEN(TRIM(@UPDATE_NUMBER)) = 0
        THROW 59102, 'INVALID UPDATE NUMBER', 1;

    IF @ADMIN_REMARKS IS NULL OR LEN(TRIM(@ADMIN_REMARKS)) < 3
        THROW 59103, 'REJECTION REMARK IS REQUIRED', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- ADMIN VALIDATION
        ----------------------------------------------------
        IF NOT EXISTS
        (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
        BEGIN
            THROW 59104, 'ADMIN DOES NOT EXIST OR INACTIVE', 1;
        END;

        ----------------------------------------------------
        -- REQUEST VALIDATION
        ----------------------------------------------------
        IF NOT EXISTS
        (
            SELECT 1
            FROM rc_update_requests
            WHERE update_number = @UPDATE_NUMBER
              AND status = 'pending'
              AND update_type = 'add_member'
        )
        BEGIN
            THROW 59105, 'UPDATE REQUEST NOT FOUND OR ALREADY PROCESSED', 1;
        END;

        ----------------------------------------------------
        -- REJECT REQUEST
        ----------------------------------------------------
        UPDATE rc_update_requests
        SET
            status = 'rejected',
            reviewed_at = SYSUTCDATETIME(),
            reviewed_by = @ADMIN_ID,
            admin_remark = TRIM(@ADMIN_REMARKS)
        WHERE update_number = @UPDATE_NUMBER
          AND status = 'pending'
          AND update_type = 'add_member';

        IF @@ROWCOUNT = 0
        BEGIN
            THROW 59106, 'UPDATE REQUEST PROCESS FAILED', 1;
        END;

        COMMIT TRANSACTION;

        SELECT
            @UPDATE_NUMBER AS UPDATE_NUMBER,
            'UPDATE REQUEST REJECTED' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO








-- ==============================================================
-- RATION CARD UPDATE REQUEST APPROVE PROCESS
-- ADD MEMBER APPROVAL
-- ==============================================================
CREATE OR ALTER PROCEDURE RC_UPDATE_REQUEST_ADD_MEMBER_APPROVE_PROC
(
    @ADMIN_ID       INT,
    @UPDATE_NUMBER  VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- INPUT VALIDATION
    ----------------------------------------------------
    IF @ADMIN_ID IS NULL
        THROW 59001, 'INVALID ADMIN ID', 1;

    IF @UPDATE_NUMBER IS NULL OR LEN(TRIM(@UPDATE_NUMBER)) = 0
        THROW 59002, 'INVALID UPDATE NUMBER', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- ADMIN VALIDATION
        ----------------------------------------------------
        IF NOT EXISTS
        (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
        BEGIN
            THROW 59003, 'ADMIN NOT FOUND OR INACTIVE', 1;
        END;

        ----------------------------------------------------
        -- REQUEST VALIDATION
        ----------------------------------------------------
        IF NOT EXISTS
        (
            SELECT 1
            FROM rc_update_requests
            WHERE update_number = @UPDATE_NUMBER
              AND status = 'pending'
              AND update_type = 'add_member'
        )
        BEGIN
            THROW 59004, 'UPDATE REQUEST NOT FOUND OR ALREADY PROCESSED', 1;
        END;

        ----------------------------------------------------
        -- FETCH REQUEST DATA
        ----------------------------------------------------
        DECLARE @CARD_ID INT;
        DECLARE @DETAIL VARCHAR(MAX);

        SELECT
            @CARD_ID = card_id,
            @DETAIL = detail
        FROM rc_update_requests
        WHERE update_number = @UPDATE_NUMBER;

        IF @CARD_ID IS NULL
            THROW 59005, 'CARD ID NOT FOUND IN REQUEST', 1;

        IF @DETAIL IS NULL OR LEN(TRIM(@DETAIL)) = 0
            THROW 59006, 'REQUEST DETAIL NOT FOUND', 1;

        ----------------------------------------------------
        -- SPLIT DETAILS
        -- Expected format:
        -- NAME,RELATION,DOB,AADHAAR
        -- Example:
        -- SATYAM KUMAR JHA,son,2006-09-02,554454422245
        ----------------------------------------------------
        DECLARE @NAME VARCHAR(150);
        DECLARE @RELATION VARCHAR(100);
        DECLARE @DOB DATE;
        DECLARE @AADHAAR VARCHAR(12);

        DECLARE @P1 INT;
        DECLARE @P2 INT;
        DECLARE @P3 INT;

        SET @P1 = CHARINDEX(',', @DETAIL);
        SET @P2 = CHARINDEX(',', @DETAIL, @P1 + 1);
        SET @P3 = CHARINDEX(',', @DETAIL, @P2 + 1);

        IF @P1 = 0 OR @P2 = 0 OR @P3 = 0
            THROW 59007, 'INVALID REQUEST DETAIL FORMAT', 1;

        SET @NAME = TRIM(SUBSTRING(@DETAIL, 1, @P1 - 1));

        SET @RELATION = TRIM(
            SUBSTRING(@DETAIL, @P1 + 1, @P2 - @P1 - 1)
        );

        SET @DOB = TRY_CAST(
            TRIM(SUBSTRING(@DETAIL, @P2 + 1, @P3 - @P2 - 1))
            AS DATE
        );

        SET @AADHAAR = TRIM(
            SUBSTRING(@DETAIL, @P3 + 1, LEN(@DETAIL))
        );

        ----------------------------------------------------
        -- PARSED VALUE VALIDATION
        ----------------------------------------------------
        IF @NAME IS NULL OR LEN(TRIM(@NAME)) = 0
            THROW 59008, 'INVALID MEMBER NAME IN REQUEST', 1;

        IF @RELATION IS NULL OR LEN(TRIM(@RELATION)) = 0
            THROW 59009, 'INVALID RELATION IN REQUEST', 1;

        IF @DOB IS NULL
            THROW 59010, 'INVALID DOB IN REQUEST', 1;

        IF @AADHAAR IS NULL
           OR @AADHAAR LIKE '%[^0-9]%'
           OR LEN(@AADHAAR) <> 12
            THROW 59011, 'INVALID AADHAAR IN REQUEST', 1;

        ----------------------------------------------------
        -- DUPLICATE MEMBER CHECK
        ----------------------------------------------------
        IF EXISTS
        (
            SELECT 1
            FROM family_members
            WHERE aadhaar_number = @AADHAAR
              AND is_active = 1
        )
        BEGIN
            THROW 59012, 'MEMBER ALREADY EXISTS', 1;
        END;

        ----------------------------------------------------
        -- INSERT NEW MEMBER
        -- UI me gender nahi hai, so default 'Other'
        ----------------------------------------------------
        INSERT INTO family_members
        (
            card_id,
            full_name,
            full_name_hi,
            dob,
            age,
            gender,
            relation,
            aadhaar_number,
            is_head,
            is_active,
            removed_at,
            removed_by,
            created_at
        )
        VALUES
        (
            @CARD_ID,
            @NAME,
            @NAME,
            @DOB,
            DATEDIFF(YEAR, @DOB, CAST(GETDATE() AS DATE)),
            'Other',
            @RELATION,
            @AADHAAR,
            0,
            1,
            NULL,
            NULL,
            SYSUTCDATETIME()
        );

        ----------------------------------------------------
        -- UPDATE REQUEST STATUS
        ----------------------------------------------------
        UPDATE rc_update_requests
        SET
            status = 'approved',
            admin_remark = 'Member added successfully',
            reviewed_at = SYSUTCDATETIME(),
            reviewed_by = @ADMIN_ID
        WHERE update_number = @UPDATE_NUMBER;

        ----------------------------------------------------
        -- UPDATE MEMBER COUNT
        ----------------------------------------------------
        UPDATE ration_cards
        SET member_count =
        (
            SELECT COUNT(*)
            FROM family_members
            WHERE card_id = @CARD_ID
              AND is_active = 1
        )
        WHERE card_id = @CARD_ID;

        ----------------------------------------------------
        -- COMMIT
        ----------------------------------------------------
        COMMIT TRANSACTION;

        SELECT
            @UPDATE_NUMBER AS UPDATE_NUMBER,
            @CARD_ID AS CARD_ID,
            @NAME AS MEMBER_NAME,
            @RELATION AS RELATION,
            @DOB AS DOB,
            'Other' AS GENDER,
            @AADHAAR AS AADHAAR_NUMBER,
            'MEMBER ADDED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO






-- ==============================================================
-- DEPOT SECTION START HERE 
-- ==============================================================




-- ==============================================================
-- DEPOT APPLY PROCESS START HERE
-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_APPLY_PROC
(
    @APPLICANT_NAME            VARCHAR(150),
    @APPLICANT_NAME_HINDI      VARCHAR(150) = NULL,
    @MOBILE_NO                 VARCHAR(10),
    @AADHAR_NUMBER             VARCHAR(12),
    @PROPROSED_LOCATION        VARCHAR(MAX),
    @PROPROSED_LOCATION_HINDI  VARCHAR(MAX) = NULL,
    @DISTRICT_NAME             VARCHAR(150),
    @PINCODE                   CHAR(6),
    @EXPERIENCE_YEARS          INT,
    @EXPECTED_FAMILIES         INT = NULL,
    @DOCUMENTS                 VARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    ----------------------------------------------------
    -- VALIDATION : APPLICANT NAME
    ----------------------------------------------------
    IF @APPLICANT_NAME IS NULL
       OR LEN(TRIM(@APPLICANT_NAME)) < 3
    BEGIN
        THROW 51001, 'INVALID APPLICANT NAME', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : MOBILE NUMBER
    ----------------------------------------------------
    IF @MOBILE_NO IS NULL
       OR LEN(TRIM(@MOBILE_NO)) <> 10
       OR @MOBILE_NO LIKE '%[^0-9]%'
    BEGIN
        THROW 51002, 'INVALID MOBILE NUMBER', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : AADHAAR NUMBER
    ----------------------------------------------------
    IF @AADHAR_NUMBER IS NULL
       OR LEN(TRIM(@AADHAR_NUMBER)) <> 12
       OR @AADHAR_NUMBER LIKE '%[^0-9]%'
    BEGIN
        THROW 51003, 'INVALID AADHAAR NUMBER', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : LOCATION
    ----------------------------------------------------
    IF @PROPROSED_LOCATION IS NULL
       OR LEN(TRIM(@PROPROSED_LOCATION)) < 5
    BEGIN
        THROW 51004, 'INVALID PROPOSED LOCATION', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : DISTRICT NAME
    ----------------------------------------------------
    IF @DISTRICT_NAME IS NULL
       OR LEN(TRIM(@DISTRICT_NAME)) = 0
    BEGIN
        THROW 51005, 'INVALID DISTRICT NAME', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : PINCODE
    ----------------------------------------------------
    IF @PINCODE IS NULL
       OR LEN(TRIM(@PINCODE)) <> 6
       OR @PINCODE LIKE '%[^0-9]%'
    BEGIN
        THROW 51012, 'INVALID PINCODE', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : EXPERIENCE
    ----------------------------------------------------
    IF @EXPERIENCE_YEARS IS NULL
       OR @EXPERIENCE_YEARS < 0
    BEGIN
        THROW 51006, 'INVALID EXPERIENCE YEARS', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : EXPECTED FAMILIES
    -- Optional hai, but agar value aaye to 0 se badi honi chahiye
    ----------------------------------------------------
    IF @EXPECTED_FAMILIES IS NOT NULL
       AND @EXPECTED_FAMILIES <= 0
    BEGIN
        THROW 51011, 'INVALID EXPECTED FAMILIES', 1;
    END;

    ----------------------------------------------------
    -- VALIDATION : DOCUMENTS
    ----------------------------------------------------
    IF @DOCUMENTS IS NULL
       OR LEN(TRIM(@DOCUMENTS)) = 0
    BEGIN
        THROW 51007, 'DOCUMENTS REQUIRED', 1;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        ----------------------------------------------------
        -- DISTRICT CHECK
        ----------------------------------------------------
        DECLARE @DISTRICT_ID INT;

        SELECT
            @DISTRICT_ID = district_id
        FROM districts
        WHERE LOWER(TRIM(district_name)) = LOWER(TRIM(@DISTRICT_NAME));

        IF @DISTRICT_ID IS NULL
        BEGIN
            THROW 51010, 'DISTRICT NOT EXISTS', 1;
        END;

        ----------------------------------------------------
        -- DUPLICATE ACTIVE APPLICATION CHECK
        ----------------------------------------------------
        IF EXISTS
        (
            SELECT 1
            FROM depot_applications
            WHERE aadhaar_number = @AADHAR_NUMBER
              AND mobile = @MOBILE_NO
              AND status IN ('new', 'pending')
        )
        BEGIN
            THROW 51008, 'ALREADY HAS REQUEST', 1;
        END;

        ----------------------------------------------------
        -- GENERATE APPLICATION NUMBER
        ----------------------------------------------------
        DECLARE @APP_NUMBER VARCHAR(30);

        SET @APP_NUMBER =
            'DPT' + RIGHT(
                '000000' +
                CAST(NEXT VALUE FOR SEQ_DEPOT_APP_NUMBER AS VARCHAR(30)),
                6
            );

        ----------------------------------------------------
        -- INSERT DEPOT APPLICATION
        ----------------------------------------------------
        INSERT INTO depot_applications
        (
            app_number,
            applicant_name,
            applicant_name_hi,
            mobile,
            aadhaar_number,
            proposed_location,
            proposed_location_hi,
            district_id,
            pincode,
            experience_years,
            expected_families,
            documents,
            status,
            admin_remark,
            approved_depot_id,
            applied_at,
            reviewed_at,
            reviewed_by
        )
        VALUES
        (
            @APP_NUMBER,
            @APPLICANT_NAME,
            @APPLICANT_NAME_HINDI,
            @MOBILE_NO,
            @AADHAR_NUMBER,
            @PROPROSED_LOCATION,
            @PROPROSED_LOCATION_HINDI,
            @DISTRICT_ID,
            @PINCODE,
            @EXPERIENCE_YEARS,
            @EXPECTED_FAMILIES,
            @DOCUMENTS,
            'pending',
            NULL,
            NULL,
            SYSUTCDATETIME(),
            NULL,
            NULL
        );

        COMMIT TRANSACTION;

        SELECT
            @APP_NUMBER AS APPLICATION_NUMBER,
            'APPLICATION SUBMITTED' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO
  -- ==============================================================
-- DEPOT APPLY PROCESS REJECT PROCESS START HERE
-- ==============================================================

CREATE OR ALTER PROCEDURE DEPOT_APPLY_REJECT_PROCESS
(
@APP_NUMBER VARCHAR(30),
@ADMIN_ID INT,
@ADMIN_REMARK VARCHAR(MAX)
)
AS BEGIN
SET NOCOUNT ON
SET XACT_ABORT ON



IF @APP_NUMBER IS NULL
THROW 11001,'INVALID APPLICATION NUMBER',1;

IF @ADMIN_ID IS NULL
THROW 11002,'INVALID ADMIN ID',1;

BEGIN TRY
BEGIN TRANSACTION


IF NOT EXISTS(
SELECT 1 FROM 
depot_applications
WHERE app_number=@APP_NUMBER
AND status IN ('new','pending')
)
THROW 11003,'APPLICATION NOT FOUND',1;

IF NOT EXISTS(
SELECT 1 FROM
admins
WHERE admin_id=@ADMIN_ID AND
is_active=1
)
THROW 11004,'ADMIN NOT EXISTS OR INACTIVE',1;

UPDATE depot_applications
SET status='rejected',
admin_remark=@ADMIN_REMARK,
reviewed_at=SYSUTCDATETIME(),
reviewed_by=@ADMIN_ID
WHERE app_number=@APP_NUMBER AND
status IN ('new','pending')

IF @@ROWCOUNT=0
THROW 11005,'UPDATE FAILED',1;

COMMIT TRANSACTION

SELECT
@APP_NUMBER AS APPLICATION_NUMBER,
'APPLICATION REJECTED' AS MESSAGE;

END TRY

BEGIN CATCH

IF @@TRANCOUNT>0
ROLLBACK TRANSACTION;
THROW;

END CATCH

END;
GO









 -- ==============================================================
-- DEPOT APPLY PROCESS APPROVE PROCESS START HERE
-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_APPLY_APPROVE_PROCESS
(
    @APP_NUMBER      VARCHAR(30),
    @ADMIN_ID        INT,
    @DEPOT_NAME      VARCHAR(150),
    @CAPACITY_KG     INT,
    @DEPOT_NAME_HI   NVARCHAR(150) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @APP_NUMBER IS NULL OR LEN(TRIM(@APP_NUMBER)) = 0
        THROW 51201, 'INVALID APPLICATION NUMBER', 1;

    IF @ADMIN_ID IS NULL
        THROW 51202, 'INVALID ADMIN ID', 1;

    IF @DEPOT_NAME IS NULL OR LEN(TRIM(@DEPOT_NAME)) < 3
        THROW 51203, 'INVALID DEPOT NAME', 1;

    IF @CAPACITY_KG IS NULL OR @CAPACITY_KG <= 0
        THROW 51209, 'INVALID DEPOT CAPACITY', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1
            FROM depot_applications
            WHERE app_number = @APP_NUMBER
              AND status IN ('new', 'pending')
        )
            THROW 51204, 'APPLICATION NOT FOUND OR ALREADY CLOSED', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 51205, 'ADMIN NOT FOUND OR INACTIVE', 1;

        DECLARE
            @OWNER_NAME        VARCHAR(150),
            @OWNER_NAME_HI     NVARCHAR(150),
            @MOBILE            VARCHAR(10),
            @LOCATION          VARCHAR(MAX),
            @DISTRICT_ID       INT,
            @PINCODE           CHAR(6),
            @EXPERIENCE_YEARS  INT,
            @EXPECTED_FAMILIES INT;

        SELECT
            @OWNER_NAME        = applicant_name,
            @OWNER_NAME_HI     = applicant_name_hi,
            @MOBILE            = mobile,
            @LOCATION          = proposed_location,
            @DISTRICT_ID       = district_id,
            @PINCODE           = pincode,
            @EXPERIENCE_YEARS  = experience_years,
            @EXPECTED_FAMILIES = expected_families
        FROM depot_applications WITH (UPDLOCK, ROWLOCK)
        WHERE app_number = @APP_NUMBER
          AND status IN ('new', 'pending');

        IF @DISTRICT_ID IS NULL
            THROW 51207, 'DISTRICT ID NOT FOUND IN APPLICATION', 1;

        IF @PINCODE IS NULL OR LEN(@PINCODE) <> 6 OR @PINCODE LIKE '%[^0-9]%'
            THROW 51208, 'PINCODE NOT FOUND OR INVALID IN APPLICATION', 1;

        DECLARE @DEPOT_CODE VARCHAR(20);

        SET @DEPOT_CODE =
            'DPO' + RIGHT(
                '000000' + CAST(NEXT VALUE FOR SEQ_DEPOT_CODE AS VARCHAR(20)),
                6
            );

        DECLARE @LICENSE_NUMBER VARCHAR(50);
        DECLARE @LICENSE_EXPIRY DATE;

        SET @LICENSE_NUMBER =
            'LIC-' + @DEPOT_CODE + '-' + CONVERT(VARCHAR(4), YEAR(GETDATE()));

        SET @LICENSE_EXPIRY =
            DATEADD(YEAR, 5, CAST(GETDATE() AS DATE));

        INSERT INTO depots
        (
            depot_code,
            depot_name,
            depot_name_hi,
            owner_name,
            owner_name_hi,
            mobile,
            alternate_mobile,
            email,
            address,
            district_id,
            pincode,
            zone,
            latitude,
            longitude,
            capacity_kg,
            license_number,
            license_expiry,
            status,
            total_consumers,
            families_active,
            families_inactive,
            experience_years,
            next_distribution,
            added_by,
            created_at,
            updated_at
        )
        VALUES
        (
            @DEPOT_CODE,
            @DEPOT_NAME,
            ISNULL(@DEPOT_NAME_HI, @DEPOT_NAME),
            @OWNER_NAME,
            @OWNER_NAME_HI,
            @MOBILE,
            NULL,
            NULL,
            @LOCATION,
            @DISTRICT_ID,
            @PINCODE,
            NULL,
            NULL,
            NULL,
            @CAPACITY_KG,
            @LICENSE_NUMBER,
            @LICENSE_EXPIRY,
            'active',
            0,
            ISNULL(@EXPECTED_FAMILIES, 0),
            0,
            @EXPERIENCE_YEARS,
            NULL,
            @ADMIN_ID,
            SYSUTCDATETIME(),
            SYSUTCDATETIME()
        );

        DECLARE @DEPOT_ID INT;
        SET @DEPOT_ID = SCOPE_IDENTITY();

        UPDATE depot_applications
        SET
            status = 'approved',
            approved_depot_id = @DEPOT_ID,
            reviewed_at = SYSUTCDATETIME(),
            reviewed_by = @ADMIN_ID
        WHERE app_number = @APP_NUMBER
          AND status IN ('new', 'pending');

        IF @@ROWCOUNT = 0
            THROW 51206, 'APPLICATION UPDATE FAILED', 1;

        COMMIT TRANSACTION;

        SELECT
            @APP_NUMBER AS APPLICATION_NUMBER,
            @DEPOT_ID AS DEPOT_ID,
            @DEPOT_CODE AS DEPOT_CODE,
            @LICENSE_NUMBER AS LICENSE_NUMBER,
            @LICENSE_EXPIRY AS LICENSE_EXPIRY,
            'DEPOT APPLICATION APPROVED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

-- ==============================================================
-- COMPLAINT FILE PROCESS START HERE (USER)
-- ==============================================================


CREATE OR ALTER PROCEDURE USER_COMPLAINT_FILE_PROC
(
    @CATEGORY         VARCHAR(30),
    @SUBJECT          VARCHAR(255),
    @DESCRIPTION      VARCHAR(MAX),
    @FOLLOW_UP_MOBILE VARCHAR(10),
    @CARD_NUMBER      VARCHAR(20)
)
AS
BEGIN

SET NOCOUNT ON;
SET XACT_ABORT ON;

---------------------------------------------------
-- VALIDATION : CARD NUMBER
---------------------------------------------------
IF @CARD_NUMBER IS NULL
   OR LEN(TRIM(@CARD_NUMBER)) = 0
BEGIN
    THROW 13000, 'INVALID CARD NUMBER', 1;
END;

---------------------------------------------------
-- VALIDATION : CATEGORY
---------------------------------------------------
IF @CATEGORY IS NULL
   OR LEN(TRIM(@CATEGORY)) = 0
BEGIN
    THROW 13001, 'INVALID COMPLAINT CATEGORY', 1;
END;

IF @CATEGORY NOT IN (
    'less_ration',
    'overcharge',
    'bad_quality',
    'closed',
    'rude_behavior',
    'card_issue',
    'application_issue',
    'portal_issue',
    'other'
)
BEGIN
    THROW 13002, 'INVALID CATEGORY TYPE', 1;
END;

---------------------------------------------------
-- VALIDATION : SUBJECT
---------------------------------------------------
IF @SUBJECT IS NULL
   OR LEN(TRIM(@SUBJECT)) < 5
BEGIN
    THROW 13003, 'INVALID SUBJECT', 1;
END;

---------------------------------------------------
-- VALIDATION : DESCRIPTION
---------------------------------------------------
IF @DESCRIPTION IS NULL
   OR LEN(TRIM(@DESCRIPTION)) < 10
BEGIN
    THROW 13004, 'INVALID DESCRIPTION', 1;
END;

---------------------------------------------------
-- VALIDATION : FOLLOW-UP MOBILE
---------------------------------------------------
IF @FOLLOW_UP_MOBILE IS NOT NULL
AND (
    LEN(@FOLLOW_UP_MOBILE) <> 10
    OR @FOLLOW_UP_MOBILE LIKE '%[^0-9]%'
)
BEGIN
    THROW 13005, 'INVALID FOLLOW-UP MOBILE NUMBER', 1;
END;

BEGIN TRY
BEGIN TRANSACTION;

---------------------------------------------------
-- CARD VALIDATION
---------------------------------------------------
IF NOT EXISTS(
    SELECT 1
    FROM ration_cards
    WHERE card_number = @CARD_NUMBER
    AND status = 'active'
)
BEGIN
    THROW 13006, 'RATION CARD NOT FOUND OR INACTIVE', 1;
END;

---------------------------------------------------
-- GET CARD DETAILS
---------------------------------------------------
DECLARE @CARD_ID INT;
DECLARE @DEPOT_ID INT;
DECLARE @COMPLAINANT_NAME VARCHAR(150);

SELECT
    @CARD_ID = card_id,
    @DEPOT_ID = depot_id,
    @COMPLAINANT_NAME = head_name
FROM ration_cards
WHERE card_number = @CARD_NUMBER;

---------------------------------------------------
-- DUPLICATE ACTIVE COMPLAINT CHECK
---------------------------------------------------
IF EXISTS(
    SELECT 1
    FROM complaints
    WHERE card_id = @CARD_ID
    AND category = @CATEGORY
    AND status IN ('open','in_progress')
)
BEGIN
    THROW 13007, 'SIMILAR COMPLAINT ALREADY EXISTS', 1;
END;

---------------------------------------------------
-- GENERATE COMPLAINT NUMBER
---------------------------------------------------
DECLARE @COMPLAINT_NUMBER VARCHAR(30);

SET @COMPLAINT_NUMBER =
'COMP' + RIGHT(
    '000000' +
    CAST(NEXT VALUE FOR SEQ_COMPLAINT_NUMBER AS VARCHAR(20)),
    6
);

---------------------------------------------------
-- INSERT COMPLAINT
---------------------------------------------------
INSERT INTO complaints
(
    complaint_number,
    card_id,
    depot_id,
    complainant_name,
    followup_mobile,
    category,
    subject,
    description,
    has_proof,
    proof_path,
    status,
    priority,
    assigned_to,
    resolution_note,
    is_satisfied,
    filed_at,
    resolved_at,
    created_at,
    updated_at
)
VALUES
(
    @COMPLAINT_NUMBER,
    @CARD_ID,
    @DEPOT_ID,
    @COMPLAINANT_NAME,
    @FOLLOW_UP_MOBILE,
    @CATEGORY,
    @SUBJECT,
    @DESCRIPTION,
    0,
    NULL,
    'open',
    'medium',
    NULL,
    NULL,
    NULL,
    SYSUTCDATETIME(),
    NULL,
    SYSUTCDATETIME(),
    SYSUTCDATETIME()
);

COMMIT TRANSACTION;

---------------------------------------------------
-- SUCCESS RESPONSE
---------------------------------------------------
SELECT
    @COMPLAINT_NUMBER AS COMPLAINT_NUMBER,
    'COMPLAINT FILED SUCCESSFULLY' AS MESSAGE;

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH

END;






 -- ==============================================================
-- COMPLAINT APPROVE PROCESS START HERE (USER)
-- ==============================================================

CREATE OR ALTER PROCEDURE USER_COMPLAINT_APPROVE_PROC
(
    @COMPLAINT_NUMBER VARCHAR(30),
    @ADMIN_ID         INT,
    @ADMIN_REPLY      VARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @COMPLAINT_NUMBER IS NULL OR LEN(TRIM(@COMPLAINT_NUMBER)) = 0
        THROW 14001, 'INVALID COMPLAINT NUMBER', 1;

    IF @ADMIN_ID IS NULL
        THROW 14002, 'INVALID ADMIN ID', 1;

    IF @ADMIN_REPLY IS NULL OR LEN(TRIM(@ADMIN_REPLY)) < 5
        THROW 14006, 'INVALID ADMIN REPLY', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1
            FROM complaints
            WHERE complaint_number = @COMPLAINT_NUMBER
              AND status IN ('open', 'in_progress')
        )
            THROW 14003, 'COMPLAINT NOT FOUND OR ALREADY CLOSED', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 14004, 'ADMIN NOT FOUND OR INACTIVE', 1;

        UPDATE complaints
        SET
            assigned_to     = @ADMIN_ID,
            resolution_note = @ADMIN_REPLY,
            resolved_at     = SYSUTCDATETIME(),
            updated_at      = SYSUTCDATETIME(),
            status          = 'resolved'
        WHERE complaint_number = @COMPLAINT_NUMBER
          AND status IN ('open', 'in_progress');

        IF @@ROWCOUNT = 0
            THROW 14005, 'UPDATE FAILED', 1;

        COMMIT TRANSACTION;

        SELECT
            @COMPLAINT_NUMBER AS COMPLAINT_NUMBER,
            'COMPLAINT RESOLVED' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO



 -- ==============================================================
-- DEPOT COMPALINT REQUEST PROC
-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_COMPLAINT_REQUEST_PROC
(
    @DEPOT_CODE      VARCHAR(30),
    @REQUEST_TYPE    VARCHAR(150),
    @DETAILS         VARCHAR(MAX),
    @DATE_OF_ISSUE   DATE,
    @PRIORITY        VARCHAR(20) = 'medium'
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 55001, 'INVALID DEPOT CODE', 1;

    IF @REQUEST_TYPE IS NULL OR LEN(TRIM(@REQUEST_TYPE)) = 0
        THROW 55002, 'INVALID REQUEST TYPE', 1;

    IF @DATE_OF_ISSUE IS NULL
        THROW 55003, 'INVALID DATE', 1;

    IF @DETAILS IS NULL OR LEN(TRIM(@DETAILS)) < 5
        THROW 55004, 'INVALID DETAILS', 1;

    IF @PRIORITY IS NULL OR @PRIORITY NOT IN ('low', 'medium', 'high', 'urgent')
        SET @PRIORITY = 'medium';

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @OWNER_NAME VARCHAR(150);
        DECLARE @FOLLOW_UP_MOBILE CHAR(10);
        DECLARE @COMPLAINT_NUMBER VARCHAR(30);
        DECLARE @CATEGORY VARCHAR(30);
        DECLARE @SUBJECT VARCHAR(255);
        DECLARE @FINAL_DESCRIPTION VARCHAR(MAX);

        SELECT
            @DEPOT_ID = depot_id,
            @OWNER_NAME = owner_name,
            @FOLLOW_UP_MOBILE = mobile
        FROM depots
        WHERE depot_code = @DEPOT_CODE;

        IF @DEPOT_ID IS NULL
            THROW 55005, 'DEPOT NOT FOUND', 1;

        SET @CATEGORY =
            CASE
                WHEN LOWER(TRIM(@REQUEST_TYPE)) IN ('depot closed', 'depot_closed', 'closed')
                    THEN 'closed'
                WHEN LOWER(TRIM(@REQUEST_TYPE)) IN ('ration shortage', 'ration_shortage', 'shortage')
                    THEN 'other'
                ELSE 'other'
            END;

        SET @SUBJECT =
            CASE
                WHEN LOWER(TRIM(@REQUEST_TYPE)) IN ('depot closed', 'depot_closed', 'closed')
                    THEN 'Depot Closed Request'
                WHEN LOWER(TRIM(@REQUEST_TYPE)) IN ('ration shortage', 'ration_shortage', 'shortage')
                    THEN 'Ration Shortage Request'
                ELSE 'Depot Request'
            END;

        SET @FINAL_DESCRIPTION =
            CONCAT(
                'Date of Issue: ',
                CONVERT(VARCHAR(10), @DATE_OF_ISSUE, 120),
                CHAR(13) + CHAR(10),
                'Request Type: ',
                @REQUEST_TYPE,
                CHAR(13) + CHAR(10),
                'Details: ',
                TRIM(@DETAILS)
            );

        SET @COMPLAINT_NUMBER = 'DREQ' + RIGHT(
            '000000' + CAST(NEXT VALUE FOR SEQ_COMPLAINT_NUMBER AS VARCHAR(30)),
            6
        );

        INSERT INTO complaints
        (
            complaint_number,
            card_id,
            depot_id,
            complainant_name,
            followup_mobile,
            category,
            subject,
            description,
            has_proof,
            proof_path,
            status,
            priority,
            assigned_to,
            resolution_note,
            is_satisfied,
            filed_at,
            resolved_at,
            created_at,
            updated_at
        )
        VALUES
        (
            @COMPLAINT_NUMBER,
            NULL,
            @DEPOT_ID,
            @OWNER_NAME,
            @FOLLOW_UP_MOBILE,
            @CATEGORY,
            @SUBJECT,
            @FINAL_DESCRIPTION,
            0,
            NULL,
            'open',
            @PRIORITY,
            NULL,
            NULL,
            NULL,
            SYSUTCDATETIME(),
            NULL,
            SYSUTCDATETIME(),
            SYSUTCDATETIME()
        );

        COMMIT TRANSACTION;

        SELECT
            @COMPLAINT_NUMBER AS COMPLAINT_NUMBER,
            'REQUEST SUBMITTED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO



 -- ==============================================================
-- DEPOT COMPALINT REQUEST PROC REPLY
-- ==============================================================


CREATE OR ALTER PROCEDURE DEPOT_COMPLAINT_REPLY_PROC
(
    @COMPLAINT_NUMBER VARCHAR(30),
    @ADMIN_ID INT,
    @RESOLUTION_NOTE VARCHAR(MAX),
    @STATUS VARCHAR(20) = 'resolved'
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @COMPLAINT_NUMBER IS NULL OR LEN(TRIM(@COMPLAINT_NUMBER)) = 0
        THROW 56001, 'INVALID COMPLAINT NUMBER', 1;

    IF @ADMIN_ID IS NULL
        THROW 56002, 'INVALID ADMIN ID', 1;

    IF @RESOLUTION_NOTE IS NULL OR LEN(TRIM(@RESOLUTION_NOTE)) < 3
        THROW 56003, 'RESOLUTION NOTE REQUIRED', 1;

    IF @STATUS IS NULL OR @STATUS NOT IN ('in_progress', 'resolved', 'closed')
        SET @STATUS = 'resolved';

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
        BEGIN
            THROW 56004, 'ADMIN NOT FOUND OR INACTIVE', 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM complaints
            WHERE complaint_number = @COMPLAINT_NUMBER
              AND complaint_number LIKE 'DREQ%'
        )
        BEGIN
            THROW 56005, 'DEPOT REQUEST NOT FOUND', 1;
        END;

        UPDATE complaints
        SET
            status = @STATUS,
            assigned_to = @ADMIN_ID,
            resolution_note = @RESOLUTION_NOTE,
            resolved_at = CASE
                WHEN @STATUS IN ('resolved', 'closed') THEN SYSUTCDATETIME()
                ELSE NULL
            END,
            updated_at = SYSUTCDATETIME()
        WHERE complaint_number = @COMPLAINT_NUMBER
          AND complaint_number LIKE 'DREQ%';

        COMMIT TRANSACTION;

        SELECT
            @COMPLAINT_NUMBER AS COMPLAINT_NUMBER,
            @STATUS AS STATUS,
            'DEPOT REQUEST UPDATED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO



 -- ==============================================================
-- DEPOT DASHBOARD
-- ==============================================================
CREATE OR ALTER PROCEDURE DEPOT_DASHBOARD_PROC
(
    @DEPOT_CODE VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 16001, 'INVALID DEPOT CODE', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM depots
        WHERE depot_code = @DEPOT_CODE
    )
        THROW 16002, 'DEPOT NOT FOUND', 1;

    SELECT
        d.depot_code,
        d.depot_name,
        d.depot_name_hi,
        d.owner_name,
        d.mobile,
        d.email,
        d.address,
        d.pincode,
        d.zone,
        d.status,
        d.total_consumers,
        d.families_active,
        d.families_inactive,
        d.capacity_kg,
        d.license_number,
        d.license_expiry,
        d.next_distribution,
        dis.district_name,
        s.state_name
    FROM depots d
    LEFT JOIN districts dis
        ON d.district_id = dis.district_id
    LEFT JOIN states s
        ON dis.state_id = s.state_id
    WHERE d.depot_code = @DEPOT_CODE;

    SELECT TOP 10
        rc.card_number,
        rc.head_name,
        rc.mobile,
        rc.card_category,
        rc.member_count,
        rc.status
    FROM ration_cards rc
    INNER JOIN depots d
        ON rc.depot_id = d.depot_id
    WHERE d.depot_code = @DEPOT_CODE
    ORDER BY rc.created_at DESC;

    SELECT TOP 10
        c.complaint_number,
        c.category,
        c.subject,
        c.status,
        c.priority,
        c.filed_at
    FROM complaints c
    LEFT JOIN depots d
        ON c.depot_id = d.depot_id
    WHERE d.depot_code = @DEPOT_CODE
       OR c.depot_id IS NULL
    ORDER BY c.filed_at DESC;
END;
GO





 -- ==============================================================
-- ADMIN DASHBOARD
-- ==============================================================


CREATE OR ALTER PROCEDURE ADMIN_DASHBOARD_PROC
(
    @EMPLOYEE_ID VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @EMPLOYEE_ID IS NULL OR LEN(LTRIM(RTRIM(@EMPLOYEE_ID))) = 0
    BEGIN
        THROW 51001, 'EMPLOYEE ID IS REQUIRED', 1;
    END;

    ---------------------------------------------------
    -- 1. ADMIN PROFILE
    ---------------------------------------------------
    SELECT TOP 1
        a.admin_id,
        a.employee_id,
        a.full_name,
        a.mobile,
        a.email,
        a.role,
        'active' AS status,
        a.created_at
    FROM admins a
    WHERE a.employee_id = @EMPLOYEE_ID;

    ---------------------------------------------------
    -- 2. DASHBOARD STATS
    ---------------------------------------------------
    SELECT
        (SELECT COUNT(*) FROM depots) AS total_depots,
        (SELECT COUNT(*) FROM depots WHERE status = 'active') AS active_depots,
        (SELECT COUNT(*) FROM depots WHERE status <> 'active') AS inactive_depots,

        (SELECT COUNT(*) FROM ration_cards) AS total_ration_cards,
        (SELECT COUNT(*) FROM ration_cards WHERE status = 'active') AS active_ration_cards,
        (SELECT COUNT(*) FROM ration_cards WHERE status <> 'active') AS inactive_ration_cards,

        (SELECT COUNT(*) FROM rc_applications) AS total_rc_applications,
        (SELECT COUNT(*) FROM rc_applications WHERE status IN ('new', 'pending')) AS pending_rc_applications,
        (SELECT COUNT(*) FROM rc_applications WHERE status = 'approved') AS approved_rc_applications,
        (SELECT COUNT(*) FROM rc_applications WHERE status = 'rejected') AS rejected_rc_applications,

        (SELECT COUNT(*) FROM complaints) AS total_complaints,
        (SELECT COUNT(*) FROM complaints WHERE status = 'pending') AS pending_complaints,
        (SELECT COUNT(*) FROM complaints WHERE status = 'resolved') AS resolved_complaints;

    ---------------------------------------------------
    -- 3. RECENT COMPLAINTS
    ---------------------------------------------------
    SELECT TOP 20
        c.complaint_id,
        c.complaint_number,
        c.card_id,
        rc.card_number,
        rc.head_name,
        c.category,
        c.subject,
        c.description,
        c.priority,
        c.status,
        c.filed_at,
        c.resolved_at
    FROM complaints c
    LEFT JOIN ration_cards rc
        ON c.card_id = rc.card_id
    ORDER BY c.filed_at DESC;

    ---------------------------------------------------
    -- 4. RECENT RATION CARDS
    ---------------------------------------------------
    SELECT TOP 20
        rc.card_id,
        rc.card_number,
        rc.head_name,
        rc.mobile,
        rc.card_category,
        rc.member_count,
        rc.status,
        rc.created_at,
        d.depot_code,
        d.depot_name
    FROM ration_cards rc
    LEFT JOIN depots d
        ON rc.depot_id = d.depot_id
    ORDER BY rc.created_at DESC;

    ---------------------------------------------------
    -- 5. DEPOTS
    ---------------------------------------------------
    SELECT TOP 50
        d.depot_id,
        d.depot_code,
        d.depot_name,
        d.owner_name,
        d.mobile,
        d.status,
        d.created_at,
        dis.district_name,
        COUNT(CASE WHEN rc.status = 'active' THEN 1 END) AS families_active,
        COUNT(CASE WHEN rc.status <> 'active' THEN 1 END) AS families_inactive,
        ISNULL(SUM(rc.member_count), 0) AS total_consumers
    FROM depots d
    LEFT JOIN districts dis
        ON d.district_id = dis.district_id
    LEFT JOIN ration_cards rc
        ON d.depot_id = rc.depot_id
    GROUP BY
        d.depot_id,
        d.depot_code,
        d.depot_name,
        d.owner_name,
        d.mobile,
        d.status,
        d.created_at,
        dis.district_name
    ORDER BY d.created_at DESC;

    ---------------------------------------------------
    -- 6. RECENT RATION CARD APPLICATIONS
    ---------------------------------------------------
    SELECT TOP 50
        ra.application_id,
        ra.application_number,
        ra.applicant_name,
        ra.applicant_name_hi,
        ra.mobile,
        ra.aadhaar_number,
        ra.requested_category,
        ra.member_count,
        ra.annual_income,
        ra.address AS full_address,
        ra.status,
        ra.applied_at,
        dis.district_name,
        d.depot_code,
        d.depot_name
    FROM rc_applications ra
    LEFT JOIN districts dis
        ON ra.district_id = dis.district_id
    LEFT JOIN depots d
        ON ra.preferred_depot_id = d.depot_id
    WHERE ra.status IN ('new', 'pending', 'approved', 'rejected')
    ORDER BY ra.applied_at DESC;

END;
GO




CREATE OR ALTER PROCEDURE RC_APP_DETAIL_FOR_ADMIN_PROC
(
    @APPLICATION_NUMBER VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @APPLICATION_NUMBER IS NULL OR LEN(TRIM(@APPLICATION_NUMBER)) = 0
        THROW 6301, 'APPLICATION NUMBER IS REQUIRED', 1;

    DECLARE @APPLICATION_ID INT;

    SELECT @APPLICATION_ID = application_id
    FROM rc_applications
    WHERE application_number = @APPLICATION_NUMBER;

    IF @APPLICATION_ID IS NULL
        THROW 6302, 'APPLICATION NOT FOUND', 1;

    ---------------------------------------------------
    -- 1. APPLICATION FULL DETAIL
    ---------------------------------------------------
    SELECT TOP 1
        ra.application_id,
        ra.application_number,
        ra.applicant_name,
        ra.applicant_name_hi,
        ra.dob,
        ra.gender,
        ra.aadhaar_number,
        ra.mobile,
        ra.email,
        ra.requested_category,
        ra.caste_category,
        ra.annual_income,
        ra.occupation,
        ra.member_count,
        ra.bank_account,
        ra.ifsc_code,
        ra.bank_name,
        ra.address,
        ra.pincode,
        ra.tehsil,
        ra.village_ward,
        ra.panchayat,
        ra.area_type,
        ra.old_card_number,
        ra.reason,
        ra.admin_remark,
        ra.status,
        ra.applied_at,
        ra.reviewed_by,
        ra.reviewed_at,
        dis.district_name,
        d.depot_code,
        d.depot_name
    FROM rc_applications ra
    LEFT JOIN districts dis
        ON ra.district_id = dis.district_id
    LEFT JOIN depots d
        ON ra.preferred_depot_id = d.depot_id
    WHERE ra.application_id = @APPLICATION_ID;

    ---------------------------------------------------
    -- 2. FAMILY MEMBERS
    -- Current design: application stage me card_id = application_id
    ---------------------------------------------------
    SELECT
        member_id,
        card_id,
        full_name,
        full_name_hi,
        relation,
        dob,
        gender,
        aadhaar_number,
        is_active
    FROM family_members
    WHERE card_id = @APPLICATION_ID
    ORDER BY member_id;

    ---------------------------------------------------
    -- 3. DOCUMENTS
    ---------------------------------------------------
    SELECT
        doc_id,
        application_id,
        doc_type,
        file_path,
        file_name,
        file_size,
        uploaded_at,
        verified,
        verified_by
    FROM rc_documents
    WHERE application_id = @APPLICATION_ID
    ORDER BY uploaded_at DESC;

END;
GO

















IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'distributions'
      AND COLUMN_NAME = 'operator_id'
      AND IS_NULLABLE = 'NO'
)
BEGIN
    ALTER TABLE distributions
    ALTER COLUMN operator_id INT NULL;
END;
GO

IF EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = 'chk_ledger_recorded_by'
)
BEGIN
    ALTER TABLE stock_ledger
    DROP CONSTRAINT chk_ledger_recorded_by;
END;
GO

ALTER TABLE stock_ledger
ADD CONSTRAINT chk_ledger_recorded_by
CHECK (recorded_by_type IN ('operator', 'admin', 'depot'));
GO


/* ============================================================
   1. REQUIRED SEQUENCES
============================================================ */

IF OBJECT_ID('SEQ_DISTRIBUTION_NUMBER', 'SO') IS NULL
BEGIN
    CREATE SEQUENCE SEQ_DISTRIBUTION_NUMBER
    AS INT
    START WITH 1
    INCREMENT BY 1;
END;
GO

IF OBJECT_ID('SEQ_DEPOT_STOCK_REQUEST', 'SO') IS NULL
BEGIN
    CREATE SEQUENCE SEQ_DEPOT_STOCK_REQUEST
    AS INT
    START WITH 1
    INCREMENT BY 1;
END;
GO


/* ============================================================
   2. DEPOT STOCK OVERVIEW
   Stock Info page
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_OVERVIEW_PROC
(
    @DEPOT_CODE VARCHAR(30),
    @MONTH      TINYINT = NULL,
    @YEAR       SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60001, 'INVALID DEPOT CODE', 1;

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    IF @MONTH NOT BETWEEN 1 AND 12
        THROW 60002, 'INVALID MONTH', 1;

    IF @YEAR NOT BETWEEN 2020 AND 2100
        THROW 60003, 'INVALID YEAR', 1;

    DECLARE @DEPOT_ID INT;

    SELECT @DEPOT_ID = depot_id
    FROM depots
    WHERE depot_code = @DEPOT_CODE;

    IF @DEPOT_ID IS NULL
        THROW 60004, 'DEPOT NOT FOUND', 1;

    SELECT
        c.commodity_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        c.icon,
        ISNULL(s.allotted_qty, 0) AS allotted_qty,
        ISNULL(s.received_qty, 0) AS received_qty,
        ISNULL(s.current_qty, 0) AS current_qty,
        ISNULL(s.distributed_qty, 0) AS distributed_qty,
        @MONTH AS month,
        @YEAR AS year,
        CASE
            WHEN ISNULL(s.allotted_qty, 0) = 0 THEN 0
            ELSE CAST((ISNULL(s.current_qty, 0) * 100.0 / NULLIF(s.allotted_qty, 0)) AS DECIMAL(6,2))
        END AS stock_percent,
        CASE
            WHEN ISNULL(s.current_qty, 0) <= 0 THEN 'out_of_stock'
            WHEN ISNULL(s.allotted_qty, 0) = 0 THEN 'no_allocation'
            WHEN (ISNULL(s.current_qty, 0) * 100.0 / NULLIF(s.allotted_qty, 0)) < 15 THEN 'critical'
            WHEN (ISNULL(s.current_qty, 0) * 100.0 / NULLIF(s.allotted_qty, 0)) < 40 THEN 'low'
            ELSE 'normal'
        END AS stock_status
    FROM commodity_catalog c
    LEFT JOIN depot_stock s
        ON s.commodity_id = c.commodity_id
       AND s.depot_id = @DEPOT_ID
       AND s.month = @MONTH
       AND s.year = @YEAR
    WHERE c.is_active = 1
    ORDER BY c.commodity_id;
END;
GO


/* ============================================================
   3. DEPOT STOCK RECEIVE SINGLE
   Receive Stock item-wise
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_RECEIVE_PROC
(
    @DEPOT_CODE       VARCHAR(30),
    @COMMODITY_ID     SMALLINT,
    @RECEIVED_QTY     DECIMAL(10,2),
    @WAREHOUSE_NAME   VARCHAR(150) = 'Main Warehouse',
    @VEHICLE_NUMBER   VARCHAR(20) = NULL,
    @BILL_NUMBER      VARCHAR(50) = NULL,
    @ALLOCATION_ID    INT = NULL,
    @MONTH            TINYINT = NULL,
    @YEAR             SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60101, 'INVALID DEPOT CODE', 1;

    IF @COMMODITY_ID IS NULL
        THROW 60102, 'INVALID COMMODITY', 1;

    IF @RECEIVED_QTY IS NULL OR @RECEIVED_QTY <= 0
        THROW 60103, 'INVALID RECEIVED QTY', 1;

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @NEW_ALLOCATION_ID INT;
        DECLARE @BALANCE_AFTER DECIMAL(10,2);

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND status = 'active';

        IF @DEPOT_ID IS NULL
            THROW 60104, 'DEPOT NOT FOUND OR INACTIVE', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM commodity_catalog
            WHERE commodity_id = @COMMODITY_ID
              AND is_active = 1
        )
            THROW 60105, 'COMMODITY NOT FOUND OR INACTIVE', 1;

        IF @ALLOCATION_ID IS NOT NULL
        BEGIN
            IF NOT EXISTS
            (
                SELECT 1
                FROM depot_allocations
                WHERE allocation_id = @ALLOCATION_ID
                  AND depot_id = @DEPOT_ID
                  AND commodity_id = @COMMODITY_ID
                  AND status IN ('pending', 'dispatched')
            )
                THROW 60106, 'VALID ALLOCATION NOT FOUND', 1;

            UPDATE depot_allocations
            SET
                received_qty = @RECEIVED_QTY,
                status = 'received',
                vehicle_number = ISNULL(@VEHICLE_NUMBER, vehicle_number),
                bill_number = ISNULL(@BILL_NUMBER, bill_number),
                received_at = SYSUTCDATETIME()
            WHERE allocation_id = @ALLOCATION_ID;

            SET @NEW_ALLOCATION_ID = @ALLOCATION_ID;
        END
        ELSE
        BEGIN
            INSERT INTO depot_allocations
            (
                depot_id,
                commodity_id,
                warehouse_name,
                allocated_qty,
                dispatched_qty,
                received_qty,
                vehicle_number,
                bill_number,
                status,
                dispatched_at,
                received_at,
                approved_by,
                created_at
            )
            VALUES
            (
                @DEPOT_ID,
                @COMMODITY_ID,
                ISNULL(NULLIF(TRIM(@WAREHOUSE_NAME), ''), 'Main Warehouse'),
                @RECEIVED_QTY,
                @RECEIVED_QTY,
                @RECEIVED_QTY,
                @VEHICLE_NUMBER,
                @BILL_NUMBER,
                'received',
                SYSUTCDATETIME(),
                SYSUTCDATETIME(),
                NULL,
                SYSUTCDATETIME()
            );

            SET @NEW_ALLOCATION_ID = SCOPE_IDENTITY();
        END;

        IF EXISTS
        (
            SELECT 1
            FROM depot_stock
            WHERE depot_id = @DEPOT_ID
              AND commodity_id = @COMMODITY_ID
              AND month = @MONTH
              AND year = @YEAR
        )
        BEGIN
            UPDATE depot_stock
            SET
                allotted_qty = allotted_qty + @RECEIVED_QTY,
                received_qty = received_qty + @RECEIVED_QTY,
                current_qty = current_qty + @RECEIVED_QTY,
                last_updated = SYSUTCDATETIME()
            WHERE depot_id = @DEPOT_ID
              AND commodity_id = @COMMODITY_ID
              AND month = @MONTH
              AND year = @YEAR;
        END
        ELSE
        BEGIN
            INSERT INTO depot_stock
            (
                depot_id,
                commodity_id,
                allotted_qty,
                received_qty,
                current_qty,
                distributed_qty,
                month,
                year,
                last_updated
            )
            VALUES
            (
                @DEPOT_ID,
                @COMMODITY_ID,
                @RECEIVED_QTY,
                @RECEIVED_QTY,
                @RECEIVED_QTY,
                0,
                @MONTH,
                @YEAR,
                SYSUTCDATETIME()
            );
        END;

        SELECT @BALANCE_AFTER = current_qty
        FROM depot_stock
        WHERE depot_id = @DEPOT_ID
          AND commodity_id = @COMMODITY_ID
          AND month = @MONTH
          AND year = @YEAR;

        INSERT INTO stock_ledger
        (
            depot_id,
            commodity_id,
            txn_type,
            quantity,
            balance_after,
            reference_type,
            reference_id,
            notes,
            recorded_by_type,
            recorded_by_id,
            txn_at
        )
        VALUES
        (
            @DEPOT_ID,
            @COMMODITY_ID,
            'allocation_in',
            @RECEIVED_QTY,
            @BALANCE_AFTER,
            'depot_allocations',
            @NEW_ALLOCATION_ID,
            CONCAT('Stock received. Bill: ', ISNULL(@BILL_NUMBER, '-'), ', Vehicle: ', ISNULL(@VEHICLE_NUMBER, '-')),
            'depot',
            @DEPOT_ID,
            SYSUTCDATETIME()
        );

        UPDATE depot_requests
        SET status = 'fulfilled'
        WHERE allocation_id = @NEW_ALLOCATION_ID
          AND status = 'approved';

        COMMIT TRANSACTION;

        SELECT
            @NEW_ALLOCATION_ID AS ALLOCATION_ID,
            @DEPOT_ID AS DEPOT_ID,
            @COMMODITY_ID AS COMMODITY_ID,
            @RECEIVED_QTY AS RECEIVED_QTY,
            @BALANCE_AFTER AS CURRENT_QTY,
            'STOCK RECEIVED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO


/* ============================================================
   4. BULK STOCK RECEIVE
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_BULK_RECEIVE_PROC
(
    @DEPOT_CODE       VARCHAR(30),
    @ITEMS_JSON       NVARCHAR(MAX),
    @WAREHOUSE_NAME   VARCHAR(150) = 'Main Warehouse',
    @VEHICLE_NUMBER   VARCHAR(20) = NULL,
    @BILL_NUMBER      VARCHAR(50) = NULL,
    @MONTH            TINYINT = NULL,
    @YEAR             SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60201, 'INVALID DEPOT CODE', 1;

    IF @ITEMS_JSON IS NULL OR ISJSON(@ITEMS_JSON) <> 1
        THROW 60202, 'INVALID ITEMS JSON', 1;

    DECLARE @COMMODITY_ID SMALLINT;
    DECLARE @RECEIVED_QTY DECIMAL(10,2);

    DECLARE item_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            commodity_id,
            received_qty
        FROM OPENJSON(@ITEMS_JSON)
        WITH
        (
            commodity_id SMALLINT '$.commodity_id',
            received_qty DECIMAL(10,2) '$.received_qty'
        )
        WHERE received_qty > 0;

    OPEN item_cursor;

    FETCH NEXT FROM item_cursor INTO @COMMODITY_ID, @RECEIVED_QTY;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC DEPOT_STOCK_RECEIVE_PROC
            @DEPOT_CODE = @DEPOT_CODE,
            @COMMODITY_ID = @COMMODITY_ID,
            @RECEIVED_QTY = @RECEIVED_QTY,
            @WAREHOUSE_NAME = @WAREHOUSE_NAME,
            @VEHICLE_NUMBER = @VEHICLE_NUMBER,
            @BILL_NUMBER = @BILL_NUMBER,
            @ALLOCATION_ID = NULL,
            @MONTH = @MONTH,
            @YEAR = @YEAR;

        FETCH NEXT FROM item_cursor INTO @COMMODITY_ID, @RECEIVED_QTY;
    END;

    CLOSE item_cursor;
    DEALLOCATE item_cursor;

    SELECT 'BULK STOCK RECEIVED SUCCESSFULLY' AS MESSAGE;
END;
GO


/* ============================================================
   5. MONTHLY ENTITLEMENT GENERATE
============================================================ */

CREATE OR ALTER PROCEDURE RC_MONTHLY_ENTITLEMENT_GENERATE_PROC
(
    @CARD_NUMBER VARCHAR(20),
    @MONTH       TINYINT = NULL,
    @YEAR        SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 60301, 'INVALID CARD NUMBER', 1;

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CARD_ID INT;
        DECLARE @DEPOT_ID INT;
        DECLARE @MEMBER_COUNT INT;

        SELECT
            @CARD_ID = card_id,
            @DEPOT_ID = depot_id,
            @MEMBER_COUNT = member_count
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER
          AND status = 'active';

        IF @CARD_ID IS NULL
            THROW 60302, 'RATION CARD NOT FOUND OR INACTIVE', 1;

        INSERT INTO monthly_entitlements
        (
            card_id,
            commodity_id,
            depot_id,
            year,
            month,
            entitled_qty,
            distributed_qty,
            pending_qty,
            status,
            lapsed_at,
            created_at,
            updated_at
        )
        SELECT
            @CARD_ID,
            c.commodity_id,
            @DEPOT_ID,
            @YEAR,
            @MONTH,
            CAST(ISNULL(c.max_qty_per_member, 0) * @MEMBER_COUNT AS DECIMAL(7,2)),
            0,
            CAST(ISNULL(c.max_qty_per_member, 0) * @MEMBER_COUNT AS DECIMAL(7,2)),
            'pending',
            NULL,
            SYSUTCDATETIME(),
            SYSUTCDATETIME()
        FROM commodity_catalog c
        WHERE c.is_active = 1
          AND ISNULL(c.max_qty_per_member, 0) > 0
          AND NOT EXISTS
          (
              SELECT 1
              FROM monthly_entitlements me
              WHERE me.card_id = @CARD_ID
                AND me.commodity_id = c.commodity_id
                AND me.month = @MONTH
                AND me.year = @YEAR
          );

        COMMIT TRANSACTION;

        SELECT
            @CARD_NUMBER AS CARD_NUMBER,
            @MONTH AS MONTH,
            @YEAR AS YEAR,
            'MONTHLY ENTITLEMENT GENERATED' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ============================================================
   6. CARD LOOKUP FOR DISTRIBUTION
   Shows consumer + entitlement before OTP.
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_DISTRIBUTION_CARD_LOOKUP_PROC
(
    @DEPOT_CODE  VARCHAR(30),
    @CARD_NUMBER VARCHAR(20),
    @MONTH       TINYINT = NULL,
    @YEAR        SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60401, 'INVALID DEPOT CODE', 1;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 60402, 'INVALID CARD NUMBER', 1;

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    DECLARE @DEPOT_ID INT;
    DECLARE @CARD_ID INT;

    SELECT @DEPOT_ID = depot_id
    FROM depots
    WHERE depot_code = @DEPOT_CODE
      AND status = 'active';

    IF @DEPOT_ID IS NULL
        THROW 60403, 'DEPOT NOT FOUND OR INACTIVE', 1;

    SELECT @CARD_ID = card_id
    FROM ration_cards
    WHERE card_number = @CARD_NUMBER
      AND depot_id = @DEPOT_ID
      AND status = 'active';

    IF @CARD_ID IS NULL
        THROW 60404, 'RATION CARD NOT FOUND FOR THIS DEPOT', 1;

    EXEC RC_MONTHLY_ENTITLEMENT_GENERATE_PROC
        @CARD_NUMBER = @CARD_NUMBER,
        @MONTH = @MONTH,
        @YEAR = @YEAR;

    -- Card details
    SELECT
        rc.card_id,
        rc.card_number,
        rc.head_name,
        rc.head_name_hi,
        rc.card_category,
        rc.member_count,
        rc.mobile,
        rc.address,
        rc.pincode,
        d.depot_code,
        d.depot_name
    FROM ration_cards rc
    INNER JOIN depots d
        ON rc.depot_id = d.depot_id
    WHERE rc.card_id = @CARD_ID;

    -- Family members
    SELECT
        member_id,
        full_name,
        full_name_hi,
        relation,
        gender,
        dob,
        aadhaar_number,
        is_head,
        is_active
    FROM family_members
    WHERE card_id = @CARD_ID
      AND is_active = 1
    ORDER BY is_head DESC, full_name;

    -- Entitlements
    SELECT
        me.entitlement_id,
        me.commodity_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        c.icon,
        me.entitled_qty,
        me.distributed_qty,
        me.pending_qty,
        me.status,
        CASE rc.card_category
            WHEN 'AAY' THEN c.price_aay
            WHEN 'BPL' THEN c.price_bpl
            WHEN 'APL' THEN c.price_apl
            WHEN 'PHH' THEN c.price_phh
            ELSE c.price_phh
        END AS unit_price,
        CAST(me.pending_qty *
            CASE rc.card_category
                WHEN 'AAY' THEN c.price_aay
                WHEN 'BPL' THEN c.price_bpl
                WHEN 'APL' THEN c.price_apl
                WHEN 'PHH' THEN c.price_phh
                ELSE c.price_phh
            END AS DECIMAL(10,2)
        ) AS amount
    FROM monthly_entitlements me
    INNER JOIN commodity_catalog c
        ON me.commodity_id = c.commodity_id
    INNER JOIN ration_cards rc
        ON me.card_id = rc.card_id
    WHERE me.card_id = @CARD_ID
      AND me.month = @MONTH
      AND me.year = @YEAR
    ORDER BY c.commodity_id;
END;
GO

/* ============================================================
   7. SEND OTP FOR RATION DISTRIBUTION
   Purpose uses existing constraint value: DISTRIBUTION_AUTH
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_DISTRIBUTION_SEND_OTP_PROC
(
    @DEPOT_CODE  VARCHAR(30),
    @CARD_NUMBER VARCHAR(20),
    @IP_ADDRESS  VARCHAR(45) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 61301, 'INVALID DEPOT CODE', 1;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 61302, 'INVALID CARD NUMBER', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @CARD_ID INT;
        DECLARE @MOBILE VARCHAR(10);
        DECLARE @OTP_CODE CHAR(6);

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND status = 'active';

        IF @DEPOT_ID IS NULL
            THROW 61303, 'DEPOT NOT FOUND OR INACTIVE', 1;

        SELECT
            @CARD_ID = card_id,
            @MOBILE = mobile
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER
          AND depot_id = @DEPOT_ID
          AND status = 'active';

        IF @CARD_ID IS NULL
            THROW 61304, 'RATION CARD NOT FOUND FOR THIS DEPOT', 1;

        IF @MOBILE IS NULL OR @MOBILE LIKE '%[^0-9]%' OR LEN(@MOBILE) <> 10
            THROW 61305, 'VALID MOBILE NOT FOUND', 1;

        UPDATE otp_sessions
        SET is_used = 1
        WHERE card_id = @CARD_ID
          AND purpose = 'DISTRIBUTION_AUTH'
          AND is_used = 0
          AND verified_at IS NULL;

        SET @OTP_CODE =
            RIGHT('000000' + CAST(ABS(CHECKSUM(NEWID())) % 1000000 AS VARCHAR(6)), 6);

        INSERT INTO otp_sessions
        (
            card_id,
            depot_id,
            admin_id,
            mobile,
            otp_code,
            purpose,
            ip_address,
            attempt_count,
            is_used,
            expires_at,
            verified_at,
            created_at
        )
        VALUES
        (
            @CARD_ID,
            NULL,
            NULL,
            @MOBILE,
            @OTP_CODE,
            'DISTRIBUTION_AUTH',
            @IP_ADDRESS,
            0,
            0,
            DATEADD(MINUTE, 10, GETDATE()),
            NULL,
            GETDATE()
        );

        DECLARE @OTP_ID INT = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT
            @OTP_ID AS OTP_ID,
            @CARD_ID AS CARD_ID,
            @MOBILE AS MOBILE,
            @OTP_CODE AS OTP_CODE,
            'OTP SENT SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ============================================================
   8. VERIFY OTP FOR RATION DISTRIBUTION
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_DISTRIBUTION_VERIFY_OTP_PROC
(
    @DEPOT_CODE  VARCHAR(30),
    @CARD_NUMBER VARCHAR(20),
    @OTP_CODE    CHAR(6)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 61401, 'INVALID DEPOT CODE', 1;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 61402, 'INVALID CARD NUMBER', 1;

    IF @OTP_CODE IS NULL OR @OTP_CODE LIKE '%[^0-9]%' OR LEN(@OTP_CODE) <> 6
        THROW 61403, 'INVALID OTP OR RATION CODE', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @CARD_ID INT;
        DECLARE @OTP_ID INT;

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND status = 'active';

        IF @DEPOT_ID IS NULL
            THROW 61404, 'DEPOT NOT FOUND OR INACTIVE', 1;

        SELECT @CARD_ID = card_id
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER
          AND depot_id = @DEPOT_ID
          AND status = 'active';

        IF @CARD_ID IS NULL
            THROW 61405, 'RATION CARD NOT FOUND FOR THIS DEPOT', 1;

        SELECT TOP 1
            @OTP_ID = otp_id
        FROM otp_sessions
        WHERE card_id = @CARD_ID
          AND purpose = 'DISTRIBUTION_AUTH'
          AND otp_code = @OTP_CODE
          AND is_used = 0
          AND expires_at >= GETDATE()
        ORDER BY created_at DESC;

        IF @OTP_ID IS NULL
            THROW 61406, 'INVALID OR EXPIRED OTP/RATION CODE', 1;

        IF EXISTS
        (
            SELECT 1
            FROM otp_sessions
            WHERE otp_id = @OTP_ID
              AND attempt_count >= 5
        )
            THROW 61407, 'OTP ATTEMPT LIMIT EXCEEDED', 1;

        UPDATE otp_sessions
        SET verified_at = ISNULL(verified_at, SYSUTCDATETIME())
        WHERE otp_id = @OTP_ID;

        COMMIT TRANSACTION;

        SELECT
            'OTP VERIFIED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO

/* ============================================================
   9. OTP VERIFIED RATION DISTRIBUTION
   FINAL DISTRIBUTION PROC
   Direct manual distribution blocked.
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_RATION_DISTRIBUTE_PROC
(
    @DEPOT_CODE    VARCHAR(30),
    @CARD_NUMBER   VARCHAR(20),
    @OTP_CODE      CHAR(6),
    @ITEMS_JSON    NVARCHAR(MAX) = NULL,
    @PAYMENT_MODE  VARCHAR(20) = 'cash',
    @AMOUNT_PAID   DECIMAL(10,2) = NULL,
    @REMARKS       VARCHAR(MAX) = NULL,
    @MONTH         TINYINT = NULL,
    @YEAR          SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60501, 'INVALID DEPOT CODE', 1;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 60502, 'INVALID CARD NUMBER', 1;

    IF @OTP_CODE IS NULL OR @OTP_CODE LIKE '%[^0-9]%' OR LEN(@OTP_CODE) <> 6
        THROW 60503, 'OTP OR RATION CODE REQUIRED', 1;

    IF @PAYMENT_MODE NOT IN ('cash','upi','free')
        SET @PAYMENT_MODE = 'cash';

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @CARD_ID INT;
        DECLARE @CATEGORY VARCHAR(10);
        DECLARE @OTP_ID INT;
        DECLARE @DISTRIBUTION_ID BIGINT;
        DECLARE @TRANSACTION_CODE VARCHAR(30);
        DECLARE @TOTAL_AMOUNT DECIMAL(10,2) = 0;

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND status = 'active';

        IF @DEPOT_ID IS NULL
            THROW 60504, 'DEPOT NOT FOUND OR INACTIVE', 1;

        SELECT
            @CARD_ID = card_id,
            @CATEGORY = card_category
        FROM ration_cards
        WHERE card_number = @CARD_NUMBER
          AND depot_id = @DEPOT_ID
          AND status = 'active';

        IF @CARD_ID IS NULL
            THROW 60505, 'RATION CARD NOT FOUND FOR THIS DEPOT', 1;

        SELECT TOP 1
            @OTP_ID = otp_id
        FROM otp_sessions
        WHERE card_id = @CARD_ID
          AND purpose = 'DISTRIBUTION_AUTH'
          AND otp_code = @OTP_CODE
          AND is_used = 0
          AND expires_at >= GETDATE()
        ORDER BY created_at DESC;

        IF @OTP_ID IS NULL
            THROW 60506, 'VALID VERIFIED OTP/RATION CODE NOT FOUND', 1;

        UPDATE otp_sessions
        SET verified_at = ISNULL(verified_at, SYSUTCDATETIME())
        WHERE otp_id = @OTP_ID;

        EXEC RC_MONTHLY_ENTITLEMENT_GENERATE_PROC
            @CARD_NUMBER = @CARD_NUMBER,
            @MONTH = @MONTH,
            @YEAR = @YEAR;

        IF EXISTS
        (
            SELECT 1
            FROM distributions
            WHERE card_id = @CARD_ID
              AND depot_id = @DEPOT_ID
              AND MONTH(distributed_at) = @MONTH
              AND YEAR(distributed_at) = @YEAR
              AND status IN ('completed','partial')
        )
            THROW 60507, 'RATION ALREADY DISTRIBUTED THIS MONTH', 1;

        DECLARE @DIST_ITEMS TABLE
        (
            commodity_id SMALLINT,
            qty DECIMAL(7,2)
        );

        IF @ITEMS_JSON IS NOT NULL AND ISJSON(@ITEMS_JSON) = 1
        BEGIN
            INSERT INTO @DIST_ITEMS (commodity_id, qty)
            SELECT commodity_id, qty
            FROM OPENJSON(@ITEMS_JSON)
            WITH
            (
                commodity_id SMALLINT '$.commodity_id',
                qty DECIMAL(7,2) '$.qty'
            )
            WHERE qty > 0;
        END
        ELSE
        BEGIN
            INSERT INTO @DIST_ITEMS (commodity_id, qty)
            SELECT commodity_id, pending_qty
            FROM monthly_entitlements
            WHERE card_id = @CARD_ID
              AND depot_id = @DEPOT_ID
              AND month = @MONTH
              AND year = @YEAR
              AND pending_qty > 0;
        END;

        IF NOT EXISTS (SELECT 1 FROM @DIST_ITEMS)
            THROW 60508, 'NO DISTRIBUTION ITEMS FOUND', 1;

        IF EXISTS
        (
            SELECT 1
            FROM @DIST_ITEMS di
            INNER JOIN monthly_entitlements me
                ON me.card_id = @CARD_ID
               AND me.depot_id = @DEPOT_ID
               AND me.commodity_id = di.commodity_id
               AND me.month = @MONTH
               AND me.year = @YEAR
            WHERE di.qty > me.pending_qty
        )
            THROW 60509, 'DISTRIBUTION QTY EXCEEDS PENDING ENTITLEMENT', 1;

        IF EXISTS
        (
            SELECT 1
            FROM @DIST_ITEMS di
            LEFT JOIN depot_stock ds
                ON ds.depot_id = @DEPOT_ID
               AND ds.commodity_id = di.commodity_id
               AND ds.month = @MONTH
               AND ds.year = @YEAR
            WHERE ISNULL(ds.current_qty, 0) < di.qty
        )
            THROW 60510, 'INSUFFICIENT DEPOT STOCK', 1;

        SELECT @TOTAL_AMOUNT =
            SUM(
                di.qty *
                CASE @CATEGORY
                    WHEN 'AAY' THEN c.price_aay
                    WHEN 'BPL' THEN c.price_bpl
                    WHEN 'APL' THEN c.price_apl
                    WHEN 'PHH' THEN c.price_phh
                    ELSE c.price_phh
                END
            )
        FROM @DIST_ITEMS di
        INNER JOIN commodity_catalog c
            ON di.commodity_id = c.commodity_id;

        IF @AMOUNT_PAID IS NULL
            SET @AMOUNT_PAID = @TOTAL_AMOUNT;

        IF @AMOUNT_PAID < 0 OR @AMOUNT_PAID > @TOTAL_AMOUNT
            THROW 60511, 'INVALID AMOUNT PAID', 1;

        SET @TRANSACTION_CODE =
            'DIST' + RIGHT(
                '000000' + CAST(NEXT VALUE FOR SEQ_DISTRIBUTION_NUMBER AS VARCHAR(20)),
                6
            );

        INSERT INTO distributions
        (
            card_id,
            depot_id,
            operator_id,
            transaction_code,
            auth_method,
            otp_session_id,
            total_amount,
            amount_paid,
            payment_mode,
            status,
            remarks,
            distributed_at,
            created_at
        )
        VALUES
        (
            @CARD_ID,
            @DEPOT_ID,
            NULL,
            @TRANSACTION_CODE,
            'otp',
            @OTP_ID,
            @TOTAL_AMOUNT,
            @AMOUNT_PAID,
            @PAYMENT_MODE,
            'completed',
            @REMARKS,
            SYSUTCDATETIME(),
            SYSUTCDATETIME()
        );

        SET @DISTRIBUTION_ID = SCOPE_IDENTITY();

        INSERT INTO distribution_items
        (
            distribution_id,
            commodity_id,
            entitlement_id,
            entitled_qty,
            distributed_qty,
            unit_price,
            total_amount,
            created_at
        )
        SELECT
            @DISTRIBUTION_ID,
            di.commodity_id,
            me.entitlement_id,
            me.entitled_qty,
            di.qty,
            CASE @CATEGORY
                WHEN 'AAY' THEN c.price_aay
                WHEN 'BPL' THEN c.price_bpl
                WHEN 'APL' THEN c.price_apl
                WHEN 'PHH' THEN c.price_phh
                ELSE c.price_phh
            END,
            CAST(di.qty *
                CASE @CATEGORY
                    WHEN 'AAY' THEN c.price_aay
                    WHEN 'BPL' THEN c.price_bpl
                    WHEN 'APL' THEN c.price_apl
                    WHEN 'PHH' THEN c.price_phh
                    ELSE c.price_phh
                END AS DECIMAL(10,2)),
            SYSUTCDATETIME()
        FROM @DIST_ITEMS di
        INNER JOIN monthly_entitlements me
            ON me.card_id = @CARD_ID
           AND me.depot_id = @DEPOT_ID
           AND me.commodity_id = di.commodity_id
           AND me.month = @MONTH
           AND me.year = @YEAR
        INNER JOIN commodity_catalog c
            ON di.commodity_id = c.commodity_id;

        UPDATE me
        SET
            distributed_qty = me.distributed_qty + di.qty,
            pending_qty = me.pending_qty - di.qty,
            status =
                CASE
                    WHEN me.pending_qty - di.qty = 0 THEN 'completed'
                    ELSE 'partial'
                END,
            updated_at = SYSUTCDATETIME()
        FROM monthly_entitlements me
        INNER JOIN @DIST_ITEMS di
            ON me.commodity_id = di.commodity_id
        WHERE me.card_id = @CARD_ID
          AND me.depot_id = @DEPOT_ID
          AND me.month = @MONTH
          AND me.year = @YEAR;

        UPDATE ds
        SET
            current_qty = ds.current_qty - di.qty,
            distributed_qty = ds.distributed_qty + di.qty,
            last_updated = SYSUTCDATETIME()
        FROM depot_stock ds
        INNER JOIN @DIST_ITEMS di
            ON ds.commodity_id = di.commodity_id
        WHERE ds.depot_id = @DEPOT_ID
          AND ds.month = @MONTH
          AND ds.year = @YEAR;

        INSERT INTO stock_ledger
        (
            depot_id,
            commodity_id,
            txn_type,
            quantity,
            balance_after,
            reference_type,
            reference_id,
            notes,
            recorded_by_type,
            recorded_by_id,
            txn_at
        )
        SELECT
            @DEPOT_ID,
            di.commodity_id,
            'distribution_out',
            di.qty,
            ds.current_qty,
            'distributions',
            @DISTRIBUTION_ID,
            CONCAT('Ration distributed to card ', @CARD_NUMBER, ', transaction ', @TRANSACTION_CODE),
            'depot',
            @DEPOT_ID,
            SYSUTCDATETIME()
        FROM @DIST_ITEMS di
        INNER JOIN depot_stock ds
            ON ds.depot_id = @DEPOT_ID
           AND ds.commodity_id = di.commodity_id
           AND ds.month = @MONTH
           AND ds.year = @YEAR;

        UPDATE otp_sessions
        SET is_used = 1
        WHERE otp_id = @OTP_ID;

        COMMIT TRANSACTION;

        SELECT
            @DISTRIBUTION_ID AS DISTRIBUTION_ID,
            @TRANSACTION_CODE AS TRANSACTION_CODE,
            @TOTAL_AMOUNT AS TOTAL_AMOUNT,
            @AMOUNT_PAID AS AMOUNT_PAID,
            'RATION DISTRIBUTED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO




/* ============================================================
   10. DEPOT DISTRIBUTION HISTORY
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_DISTRIBUTION_HISTORY_PROC
(
    @DEPOT_CODE VARCHAR(30),
    @MONTH      TINYINT = NULL,
    @YEAR       SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60601, 'INVALID DEPOT CODE', 1;

    DECLARE @DEPOT_ID INT;

    SELECT @DEPOT_ID = depot_id
    FROM depots
    WHERE depot_code = @DEPOT_CODE;

    IF @DEPOT_ID IS NULL
        THROW 60602, 'DEPOT NOT FOUND', 1;

    SELECT
        d.distribution_id,
        d.transaction_code,
        rc.card_number,
        rc.head_name,
        rc.card_category,
        rc.member_count,
        d.total_amount,
        d.amount_paid,
        d.payment_mode,
        d.status,
        d.distributed_at,
        d.auth_method,
        d.otp_session_id
    FROM distributions d
    INNER JOIN ration_cards rc
        ON d.card_id = rc.card_id
    WHERE d.depot_id = @DEPOT_ID
      AND (@MONTH IS NULL OR MONTH(d.distributed_at) = @MONTH)
      AND (@YEAR IS NULL OR YEAR(d.distributed_at) = @YEAR)
    ORDER BY d.distributed_at DESC;

    SELECT
        d.transaction_code,
        di.distribution_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        di.entitled_qty,
        di.distributed_qty,
        di.unit_price,
        di.total_amount
    FROM distribution_items di
    INNER JOIN distributions d
        ON di.distribution_id = d.distribution_id
    INNER JOIN commodity_catalog c
        ON di.commodity_id = c.commodity_id
    WHERE d.depot_id = @DEPOT_ID
      AND (@MONTH IS NULL OR MONTH(d.distributed_at) = @MONTH)
      AND (@YEAR IS NULL OR YEAR(d.distributed_at) = @YEAR)
    ORDER BY d.distributed_at DESC, c.commodity_id;
END;
GO


/* ============================================================
   11. CONSUMER RATION HISTORY
============================================================ */

CREATE OR ALTER PROCEDURE CONSUMER_RATION_HISTORY_PROC
(
    @CARD_NUMBER VARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @CARD_NUMBER IS NULL OR LEN(TRIM(@CARD_NUMBER)) = 0
        THROW 60701, 'INVALID CARD NUMBER', 1;

    DECLARE @CARD_ID INT;

    SELECT @CARD_ID = card_id
    FROM ration_cards
    WHERE card_number = @CARD_NUMBER;

    IF @CARD_ID IS NULL
        THROW 60702, 'RATION CARD NOT FOUND', 1;

    SELECT
        d.distribution_id,
        d.transaction_code,
        dp.depot_code,
        dp.depot_name,
        d.total_amount,
        d.amount_paid,
        d.payment_mode,
        d.status,
        d.auth_method,
        d.distributed_at
    FROM distributions d
    INNER JOIN depots dp
        ON d.depot_id = dp.depot_id
    WHERE d.card_id = @CARD_ID
    ORDER BY d.distributed_at DESC;

    SELECT
        d.transaction_code,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        di.entitled_qty,
        di.distributed_qty,
        di.unit_price,
        di.total_amount,
        d.distributed_at
    FROM distribution_items di
    INNER JOIN distributions d
        ON di.distribution_id = d.distribution_id
    INNER JOIN commodity_catalog c
        ON di.commodity_id = c.commodity_id
    WHERE d.card_id = @CARD_ID
    ORDER BY d.distributed_at DESC, c.commodity_id;
END;
GO


/* ============================================================
   12. STOCK LEDGER
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_LEDGER_PROC
(
    @DEPOT_CODE   VARCHAR(30),
    @COMMODITY_ID SMALLINT = NULL,
    @DATE_FROM    DATE = NULL,
    @DATE_TO      DATE = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60801, 'INVALID DEPOT CODE', 1;

    DECLARE @DEPOT_ID INT;

    SELECT @DEPOT_ID = depot_id
    FROM depots
    WHERE depot_code = @DEPOT_CODE;

    IF @DEPOT_ID IS NULL
        THROW 60802, 'DEPOT NOT FOUND', 1;

    SELECT
        l.ledger_id,
        l.txn_type,
        l.quantity,
        l.balance_after,
        l.reference_type,
        l.reference_id,
        l.notes,
        l.recorded_by_type,
        l.recorded_by_id,
        l.txn_at,
        c.commodity_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit
    FROM stock_ledger l
    INNER JOIN commodity_catalog c
        ON l.commodity_id = c.commodity_id
    WHERE l.depot_id = @DEPOT_ID
      AND (@COMMODITY_ID IS NULL OR l.commodity_id = @COMMODITY_ID)
      AND (@DATE_FROM IS NULL OR CAST(l.txn_at AS DATE) >= @DATE_FROM)
      AND (@DATE_TO IS NULL OR CAST(l.txn_at AS DATE) <= @DATE_TO)
    ORDER BY l.txn_at DESC;
END;
GO


/* ============================================================
   13. DEPOT STOCK REQUEST
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_REQUEST_PROC
(
    @DEPOT_CODE    VARCHAR(30),
    @COMMODITY_ID  SMALLINT,
    @REQUESTED_QTY DECIMAL(10,2),
    @REASON        VARCHAR(MAX) = NULL,
    @MONTH         TINYINT = NULL,
    @YEAR          SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 60901, 'INVALID DEPOT CODE', 1;

    IF @COMMODITY_ID IS NULL
        THROW 60902, 'INVALID COMMODITY', 1;

    IF @REQUESTED_QTY IS NULL OR @REQUESTED_QTY <= 0
        THROW 60903, 'INVALID REQUESTED QTY', 1;

    IF @MONTH IS NULL
        SET @MONTH = MONTH(GETDATE());

    IF @YEAR IS NULL
        SET @YEAR = YEAR(GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DEPOT_ID INT;
        DECLARE @CURRENT_STOCK DECIMAL(10,2) = 0;
        DECLARE @REQUEST_NUMBER VARCHAR(30);

        SELECT @DEPOT_ID = depot_id
        FROM depots
        WHERE depot_code = @DEPOT_CODE
          AND status = 'active';

        IF @DEPOT_ID IS NULL
            THROW 60904, 'DEPOT NOT FOUND OR INACTIVE', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM commodity_catalog
            WHERE commodity_id = @COMMODITY_ID
              AND is_active = 1
        )
            THROW 60905, 'COMMODITY NOT FOUND OR INACTIVE', 1;

        SELECT @CURRENT_STOCK = ISNULL(current_qty, 0)
        FROM depot_stock
        WHERE depot_id = @DEPOT_ID
          AND commodity_id = @COMMODITY_ID
          AND month = @MONTH
          AND year = @YEAR;

        IF EXISTS
        (
            SELECT 1
            FROM depot_requests
            WHERE depot_id = @DEPOT_ID
              AND commodity_id = @COMMODITY_ID
              AND status = 'pending'
        )
            THROW 60906, 'STOCK REQUEST ALREADY PENDING FOR THIS COMMODITY', 1;

        SET @REQUEST_NUMBER =
            'SREQ' + RIGHT(
                '000000' + CAST(NEXT VALUE FOR SEQ_DEPOT_STOCK_REQUEST AS VARCHAR(20)),
                6
            );

        INSERT INTO depot_requests
        (
            request_number,
            depot_id,
            commodity_id,
            requested_qty,
            approved_qty,
            current_stock,
            reason,
            status,
            admin_note,
            reviewed_by,
            allocation_id,
            requested_at,
            reviewed_at,
            created_at
        )
        VALUES
        (
            @REQUEST_NUMBER,
            @DEPOT_ID,
            @COMMODITY_ID,
            @REQUESTED_QTY,
            NULL,
            @CURRENT_STOCK,
            @REASON,
            'pending',
            NULL,
            NULL,
            NULL,
            SYSUTCDATETIME(),
            NULL,
            SYSUTCDATETIME()
        );

        COMMIT TRANSACTION;

        SELECT
            @REQUEST_NUMBER AS REQUEST_NUMBER,
            @CURRENT_STOCK AS CURRENT_STOCK,
            'STOCK REQUEST SUBMITTED SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ============================================================
   14. ADMIN STOCK REQUEST APPROVE
============================================================ */

CREATE OR ALTER PROCEDURE ADMIN_STOCK_REQUEST_APPROVE_PROC
(
    @REQUEST_NUMBER VARCHAR(30),
    @ADMIN_ID       INT,
    @APPROVED_QTY   DECIMAL(10,2),
    @WAREHOUSE_NAME VARCHAR(150) = 'Main Warehouse',
    @ADMIN_NOTE     VARCHAR(MAX) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @REQUEST_NUMBER IS NULL OR LEN(TRIM(@REQUEST_NUMBER)) = 0
        THROW 61001, 'INVALID REQUEST NUMBER', 1;

    IF @ADMIN_ID IS NULL
        THROW 61002, 'INVALID ADMIN ID', 1;

    IF @APPROVED_QTY IS NULL OR @APPROVED_QTY <= 0
        THROW 61003, 'INVALID APPROVED QTY', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @REQUEST_ID INT;
        DECLARE @DEPOT_ID INT;
        DECLARE @COMMODITY_ID SMALLINT;
        DECLARE @REQUESTED_QTY DECIMAL(10,2);
        DECLARE @ALLOCATION_ID INT;

        IF NOT EXISTS
        (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 61004, 'ADMIN NOT FOUND OR INACTIVE', 1;

        SELECT
            @REQUEST_ID = request_id,
            @DEPOT_ID = depot_id,
            @COMMODITY_ID = commodity_id,
            @REQUESTED_QTY = requested_qty
        FROM depot_requests
        WHERE request_number = @REQUEST_NUMBER
          AND status = 'pending';

        IF @REQUEST_ID IS NULL
            THROW 61005, 'STOCK REQUEST NOT FOUND OR ALREADY PROCESSED', 1;

        IF @APPROVED_QTY > @REQUESTED_QTY
            THROW 61006, 'APPROVED QTY CANNOT EXCEED REQUESTED QTY', 1;

        INSERT INTO depot_allocations
        (
            depot_id,
            commodity_id,
            warehouse_name,
            allocated_qty,
            dispatched_qty,
            received_qty,
            vehicle_number,
            bill_number,
            status,
            dispatched_at,
            received_at,
            approved_by,
            created_at
        )
        VALUES
        (
            @DEPOT_ID,
            @COMMODITY_ID,
            ISNULL(NULLIF(TRIM(@WAREHOUSE_NAME), ''), 'Main Warehouse'),
            @APPROVED_QTY,
            @APPROVED_QTY,
            NULL,
            NULL,
            NULL,
            'dispatched',
            SYSUTCDATETIME(),
            NULL,
            @ADMIN_ID,
            SYSUTCDATETIME()
        );

        SET @ALLOCATION_ID = SCOPE_IDENTITY();

        UPDATE depot_requests
        SET
            approved_qty = @APPROVED_QTY,
            status = 'approved',
            admin_note = @ADMIN_NOTE,
            reviewed_by = @ADMIN_ID,
            allocation_id = @ALLOCATION_ID,
            reviewed_at = SYSUTCDATETIME()
        WHERE request_id = @REQUEST_ID;

        COMMIT TRANSACTION;

        SELECT
            @REQUEST_NUMBER AS REQUEST_NUMBER,
            @ALLOCATION_ID AS ALLOCATION_ID,
            @APPROVED_QTY AS APPROVED_QTY,
            'STOCK REQUEST APPROVED AND ALLOCATION DISPATCHED' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ============================================================
   15. ADMIN STOCK REQUEST REJECT
============================================================ */

CREATE OR ALTER PROCEDURE ADMIN_STOCK_REQUEST_REJECT_PROC
(
    @REQUEST_NUMBER VARCHAR(30),
    @ADMIN_ID       INT,
    @ADMIN_NOTE     VARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @REQUEST_NUMBER IS NULL OR LEN(TRIM(@REQUEST_NUMBER)) = 0
        THROW 61101, 'INVALID REQUEST NUMBER', 1;

    IF @ADMIN_ID IS NULL
        THROW 61102, 'INVALID ADMIN ID', 1;

    IF @ADMIN_NOTE IS NULL OR LEN(TRIM(@ADMIN_NOTE)) < 3
        THROW 61103, 'REJECTION NOTE REQUIRED', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM admins
            WHERE admin_id = @ADMIN_ID
              AND is_active = 1
        )
            THROW 61104, 'ADMIN NOT FOUND OR INACTIVE', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM depot_requests
            WHERE request_number = @REQUEST_NUMBER
              AND status = 'pending'
        )
            THROW 61105, 'STOCK REQUEST NOT FOUND OR ALREADY PROCESSED', 1;

        UPDATE depot_requests
        SET
            status = 'rejected',
            admin_note = TRIM(@ADMIN_NOTE),
            reviewed_by = @ADMIN_ID,
            reviewed_at = SYSUTCDATETIME()
        WHERE request_number = @REQUEST_NUMBER
          AND status = 'pending';

        COMMIT TRANSACTION;

        SELECT
            @REQUEST_NUMBER AS REQUEST_NUMBER,
            'STOCK REQUEST REJECTED' AS MESSAGE;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ============================================================
   16. ADMIN STOCK REQUEST LIST
============================================================ */

CREATE OR ALTER PROCEDURE ADMIN_STOCK_REQUEST_LIST_PROC
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.request_id,
        r.request_number,
        r.depot_id,
        d.depot_code,
        d.depot_name,
        d.owner_name,
        r.commodity_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        r.requested_qty,
        r.approved_qty,
        r.current_stock,
        r.reason,
        r.status,
        r.admin_note,
        r.reviewed_by,
        r.allocation_id,
        r.requested_at,
        r.reviewed_at
    FROM depot_requests r
    INNER JOIN depots d
        ON r.depot_id = d.depot_id
    INNER JOIN commodity_catalog c
        ON r.commodity_id = c.commodity_id
    ORDER BY r.requested_at DESC;
END;
GO


/* ============================================================
   17. DEPOT STOCK REQUEST STATUS
============================================================ */

CREATE OR ALTER PROCEDURE DEPOT_STOCK_REQUEST_STATUS_PROC
(
    @DEPOT_CODE VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @DEPOT_CODE IS NULL OR LEN(TRIM(@DEPOT_CODE)) = 0
        THROW 61201, 'INVALID DEPOT CODE', 1;

    DECLARE @DEPOT_ID INT;

    SELECT @DEPOT_ID = depot_id
    FROM depots
    WHERE depot_code = @DEPOT_CODE;

    IF @DEPOT_ID IS NULL
        THROW 61202, 'DEPOT NOT FOUND', 1;

    SELECT
        r.request_id,
        r.request_number,
        r.commodity_id,
        c.commodity_name,
        c.commodity_name_hi,
        c.unit,
        r.requested_qty,
        r.approved_qty,
        r.current_stock,
        r.reason,
        r.status,
        r.admin_note,
        r.allocation_id,
        r.requested_at,
        r.reviewed_at
    FROM depot_requests r
    INNER JOIN commodity_catalog c
        ON r.commodity_id = c.commodity_id
    WHERE r.depot_id = @DEPOT_ID
    ORDER BY r.requested_at DESC;
END;
GO





CREATE OR ALTER PROCEDURE CONSUMER_RATION_OTP_SEND_PROC
(
    @RATION_CARD_NUMBER VARCHAR(30),
    @OTP_CODE CHAR(6),
    @IP_ADDRESS VARCHAR(45) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @RATION_CARD_NUMBER IS NULL OR LEN(TRIM(@RATION_CARD_NUMBER)) = 0
        THROW 100001, 'INVALID RATION CARD NUMBER', 1;

    IF @OTP_CODE IS NULL OR @OTP_CODE LIKE '%[^0-9]%' OR LEN(@OTP_CODE) <> 6
        THROW 100002, 'INVALID OTP CODE', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CARD_ID INT;
        DECLARE @DEPOT_ID INT;
        DECLARE @MOBILE VARCHAR(10);
        DECLARE @EXPIRES_AT DATETIME;

        SELECT
            @CARD_ID = rc.card_id,
            @DEPOT_ID = rc.depot_id,
            @MOBILE = rc.mobile
        FROM ration_cards rc
        INNER JOIN depots d
            ON rc.depot_id = d.depot_id
        WHERE rc.card_number = @RATION_CARD_NUMBER
          AND rc.status = 'active'
          AND d.status = 'active';

        IF @CARD_ID IS NULL
            THROW 100003, 'ACTIVE RATION CARD OR ACTIVE DEPOT NOT FOUND', 1;

        IF @DEPOT_ID IS NULL
            THROW 100004, 'DEPOT NOT ASSIGNED TO THIS CARD', 1;

        IF @MOBILE IS NULL
           OR @MOBILE LIKE '%[^0-9]%'
           OR LEN(@MOBILE) <> 10
            THROW 100005, 'VALID MOBILE NOT FOUND', 1;

        IF EXISTS
        (
            SELECT 1
            FROM distributions
            WHERE card_id = @CARD_ID
              AND MONTH(distributed_at) = MONTH(GETDATE())
              AND YEAR(distributed_at) = YEAR(GETDATE())
              AND status IN ('completed', 'partial')
        )
        BEGIN
            THROW 100006, 'RATION ALREADY DISTRIBUTED THIS MONTH', 1;
        END;

        UPDATE otp_sessions
        SET is_used = 1
        WHERE card_id = @CARD_ID
          AND purpose = 'DISTRIBUTION_AUTH'
          AND is_used = 0;

        SET @EXPIRES_AT = DATEADD(MINUTE, 10, GETDATE());

        INSERT INTO otp_sessions
        (
            card_id,
            depot_id,
            admin_id,
            mobile,
            otp_code,
            purpose,
            ip_address,
            attempt_count,
            is_used,
            expires_at,
            verified_at,
            created_at
        )
        VALUES
        (
            @CARD_ID,
            NULL,          -- IMPORTANT: chk_otp_single_entity ke liye NULL
            NULL,
            @MOBILE,
            @OTP_CODE,
            'DISTRIBUTION_AUTH',
            @IP_ADDRESS,
            0,
            0,
            @EXPIRES_AT,
            NULL,
            GETDATE()
        );

        COMMIT TRANSACTION;

        SELECT
            @RATION_CARD_NUMBER AS RATION_CARD_NUMBER,
            @MOBILE AS MOBILE,
            @OTP_CODE AS RATION_OTP,
            @EXPIRES_AT AS EXPIRES_AT,
            'RATION OTP SENT SUCCESSFULLY' AS MESSAGE;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO




