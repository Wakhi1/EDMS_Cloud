-- =====================================================================
-- PSPF EDMS — clean production database
-- ---------------------------------------------------------------------
-- Structure plus the reference data the system needs to run (roles and
-- their module permissions, document types, retention classes,
-- departments, integration entries, system settings). No users, no
-- records, no demo data.
--
-- How to use (cPanel):
--   1. MySQL Databases: create the database and a user, and add the user
--      to the database with ALL PRIVILEGES.
--   2. phpMyAdmin: select that database, Import this file.
--   3. Create the first administrator on the server:
--        node scripts/create-admin.js --email you@example.org --name "Your Name"
--      (prints a one-time password; MFA is set up at first sign-in).
--   4. Sign in, then: Settings → Record numbers (generate record numbers
--      for each document type — uploads need them), Repository (create the
--      folder plan), Integrations (storage, email, intake connectors).
--
-- Does NOT create the database itself (cPanel names databases with your
-- account prefix), so it can be imported into any empty database.
-- Generated from database/pspf_edms_schema.sql.
-- =====================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 0. PLATFORM / LICENSING (Docsecure staff only — structurally separate
--    identity space from every tenant-owned table below. A tenant user's
--    session can never authenticate here: platform-admin tokens are
--    signed with their own secret pair, see backend/.env.example.)
-- ---------------------------------------------------------------------

CREATE TABLE `platform_admins` (
  `id`                    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `full_name`             VARCHAR(150) NOT NULL,
  `email`                 VARCHAR(190) NOT NULL UNIQUE,
  `password_hash`         VARCHAR(255) NOT NULL,
  `is_owner`               TINYINT(1) NOT NULL DEFAULT 0,  -- only owner-level accounts can create/deactivate other platform_admins
  `is_active`              TINYINT(1) NOT NULL DEFAULT 1,
  `is_locked`              TINYINT(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  `last_login_at`          DATETIME NULL,
  `last_login_ip`          VARCHAR(45) NULL,
  `created_at`             DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`             DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE `platform_admin_sessions` (
  `id`                 CHAR(36) PRIMARY KEY,     -- UUID, same convention as user_sessions.id
  `platform_admin_id`  INT UNSIGNED NOT NULL,
  `refresh_token_hash` CHAR(64) NOT NULL,
  `user_agent`         VARCHAR(255) NULL,
  `ip_address`         VARCHAR(45) NULL,
  `expires_at`         DATETIME NOT NULL,
  `revoked_at`         DATETIME NULL,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_pasession_admin` FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE `platform_admin_audit_log` (
  `id`                 BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `platform_admin_id`  INT UNSIGNED NULL,
  `action`             VARCHAR(60) NOT NULL,   -- 'company.create','company.status','license.issue','license.revoke','branding.update','admin_user.create', ...
  `company_id`         INT UNSIGNED NULL,
  `detail`             VARCHAR(500) NULL,
  `ip_address`         VARCHAR(45) NULL,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_paal_admin`   FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins`(`id`) ON DELETE SET NULL,
  INDEX `ix_paal_company` (`company_id`),
  INDEX `ix_paal_created` (`created_at`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 1. ORGANISATION / IDENTITY (tenant-owned — every row belongs to
--    exactly one company)
-- ---------------------------------------------------------------------

CREATE TABLE `departments` (
  `id`          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`  INT UNSIGNED NOT NULL,
  `name`        VARCHAR(120) NOT NULL,
  `description` VARCHAR(255) NULL,
  `is_active`   TINYINT(1) NOT NULL DEFAULT 1,
  `created_at`  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_department_company_name` (`company_id`, `name`)
) ENGINE=InnoDB;

CREATE TABLE `roles` (
  `id`               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`       INT UNSIGNED NOT NULL,
  `name`             VARCHAR(80) NOT NULL,   -- e.g. Records Officer, Approving Manager, Finance Officer, Records Manager, System Administrator, Internal Auditor
  `description`      VARCHAR(255) NULL,
  `mfa_required`     TINYINT(1) NOT NULL DEFAULT 0,  -- roles touching member money / PII must use 2FA
  `is_system_role`   TINYINT(1) NOT NULL DEFAULT 0,
  `created_at`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_role_company_name` (`company_id`, `name`)
) ENGINE=InnoDB;

CREATE TABLE `users` (
  `id`                    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`            INT UNSIGNED NOT NULL,
  `staff_number`          VARCHAR(40) NULL,
  `full_name`             VARCHAR(150) NOT NULL,
  `email`                 VARCHAR(190) NOT NULL,
  `phone_number`          VARCHAR(30) NULL,          -- E.164, used for SMS MFA
  `password_hash`         VARCHAR(255) NULL,         -- NULL when account is social-login only
  `role_id`               INT UNSIGNED NOT NULL,
  `department_id`         INT UNSIGNED NULL,
  `is_active`              TINYINT(1) NOT NULL DEFAULT 1,
  `is_locked`              TINYINT(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  `mfa_enabled`            TINYINT(1) NOT NULL DEFAULT 0,
  `email_verified_at`      DATETIME NULL,
  `last_login_at`          DATETIME NULL,
  `last_login_ip`          VARCHAR(45) NULL,
  `password_changed_at`    DATETIME NULL,
  `created_at`             DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`             DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`),
  CONSTRAINT `fk_users_department` FOREIGN KEY (`department_id`) REFERENCES `departments`(`id`),
  UNIQUE KEY `uq_users_company_staff_number` (`company_id`, `staff_number`),
  UNIQUE KEY `uq_users_company_email` (`company_id`, `email`)
) ENGINE=InnoDB;

-- Social / federated identities: Google, Microsoft (Azure AD), Active Directory (Kerberos/LDAP)
-- NOTE: federated login (auth.routes.js /google /microsoft /ad) is still
-- functionally single-tenant this pass — it needs per-company IdP config,
-- which lives in `integrations` (out of scope this pass, see that table's
-- comment below). The JIT-linking-by-email fallback stays scoped to "the
-- one company this deployment currently serves" until integrations is
-- migrated too.
CREATE TABLE `user_social_identities` (
  `id`                INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`        INT UNSIGNED NOT NULL,
  `user_id`           INT UNSIGNED NOT NULL,
  `provider`          ENUM('google','microsoft','active_directory') NOT NULL,
  `provider_user_id`  VARCHAR(190) NOT NULL,   -- sub / oid / sAMAccountName
  `provider_email`    VARCHAR(190) NULL,
  `raw_profile_json`  JSON NULL,
  `linked_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_provider_identity` (`company_id`, `provider`, `provider_user_id`),
  CONSTRAINT `fk_social_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- MFA enrolments: TOTP authenticator app, SMS, FIDO2/WebAuthn security key, backup codes
CREATE TABLE `user_mfa_methods` (
  `id`                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`         INT UNSIGNED NOT NULL,
  `user_id`            INT UNSIGNED NOT NULL,
  `method_type`        ENUM('totp','sms','webauthn','backup_codes') NOT NULL,
  `secret_encrypted`   VARBINARY(512) NULL,   -- TOTP secret, encrypted at rest (AES-256-GCM via crypto.service)
  `secret_iv`          VARBINARY(32) NULL,
  `secret_auth_tag`    VARBINARY(32) NULL,
  `webauthn_credential_id` VARCHAR(255) NULL,
  `webauthn_public_key`    TEXT NULL,
  `backup_codes_hash_json` JSON NULL,         -- array of hashed one-time backup codes
  `is_primary`         TINYINT(1) NOT NULL DEFAULT 0,
  `is_verified`        TINYINT(1) NOT NULL DEFAULT 0,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  -- One row per (user, method): required for mfa.routes.js's `ON DUPLICATE
  -- KEY UPDATE` on enrol/re-enrol and backup-code regeneration to actually
  -- replace the existing row instead of silently inserting a duplicate.
  UNIQUE KEY `uq_user_method` (`user_id`, `method_type`),
  CONSTRAINT `fk_mfa_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Short-lived SMS / email OTP codes (login MFA challenge, not enrolment)
CREATE TABLE `otp_codes` (
  `id`          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`  INT UNSIGNED NOT NULL,
  `user_id`     INT UNSIGNED NOT NULL,
  `channel`     ENUM('sms','email') NOT NULL,
  `purpose`     ENUM('login_mfa','password_reset','email_verify') NOT NULL,
  `code_hash`   CHAR(64) NOT NULL,         -- sha256 of the code, never store plaintext
  `expires_at`  DATETIME NOT NULL,
  `consumed_at` DATETIME NULL,
  `attempts`    TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `created_at`  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_otp_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE `user_sessions` (
  `id`                CHAR(36) PRIMARY KEY,     -- UUID (refresh token id / jti)
  `company_id`        INT UNSIGNED NOT NULL,
  `user_id`           INT UNSIGNED NOT NULL,
  `refresh_token_hash` CHAR(64) NOT NULL,
  `user_agent`        VARCHAR(255) NULL,
  `ip_address`        VARCHAR(45) NULL,
  `mfa_satisfied`     TINYINT(1) NOT NULL DEFAULT 0,
  `expires_at`        DATETIME NOT NULL,
  `revoked_at`        DATETIME NULL,
  `created_at`        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_session_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  INDEX `ix_session_company` (`company_id`)
) ENGINE=InnoDB;

CREATE TABLE `groups` (
  `id`          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`  INT UNSIGNED NOT NULL,
  `name`        VARCHAR(120) NOT NULL,
  `description` VARCHAR(255) NULL,
  `created_at`  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_group_company_name` (`company_id`, `name`)
) ENGINE=InnoDB;

CREATE TABLE `group_members` (
  `company_id` INT UNSIGNED NOT NULL,
  `group_id` INT UNSIGNED NOT NULL,
  `user_id`  INT UNSIGNED NOT NULL,
  PRIMARY KEY (`group_id`, `user_id`),
  CONSTRAINT `fk_gm_group` FOREIGN KEY (`group_id`) REFERENCES `groups`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_gm_user`  FOREIGN KEY (`user_id`)  REFERENCES `users`(`id`)  ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. RETENTION & RECORD TYPES
-- ---------------------------------------------------------------------

CREATE TABLE `document_types` (
  `id`         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id` INT UNSIGNED NOT NULL,
  `name`       VARCHAR(120) NOT NULL,   -- e.g. Claim — Retirement, Contribution Statement, Payout Voucher
  `code`       VARCHAR(20) NOT NULL,    -- e.g. PC (Pension Claim)
  UNIQUE KEY `uq_doctype_company_name` (`company_id`, `name`),
  UNIQUE KEY `uq_doctype_company_code` (`company_id`, `code`)
) ENGINE=InnoDB;

CREATE TABLE `retention_classes` (
  `id`               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`       INT UNSIGNED NOT NULL,
  `code`             VARCHAR(20) NOT NULL,
  `name`             VARCHAR(150) NOT NULL,
  `retention_years`  SMALLINT UNSIGNED NOT NULL,
  `trigger_event`    VARCHAR(100) NOT NULL DEFAULT 'record declared final', -- clock start
  `disposal_action`  ENUM('destroy','archive','transfer_to_national_archives','review') NOT NULL DEFAULT 'review',
  `requires_records_manager_approval` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_retention_company_code` (`company_id`, `code`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. FOLDERS & DOCUMENTS
-- ---------------------------------------------------------------------

CREATE TABLE `folders` (
  `id`                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`         INT UNSIGNED NOT NULL,
  `parent_id`          INT UNSIGNED NULL,     -- self reference => hierarchy e.g. Pension Claims / 2026 / Retirement
  `name`               VARCHAR(150) NOT NULL,
  `path`               VARCHAR(500) NOT NULL, -- materialised path for fast lookups
  `department_id`      INT UNSIGNED NULL,
  `retention_class_id` INT UNSIGNED NULL,
  -- Default storage location for documents filed into this folder — used
  -- by document.service.js's registerDocument as the fallback whenever a
  -- caller doesn't explicitly override storageProviderId/storagePrefix
  -- (falling further back to the globally active provider if this is also
  -- unset). NULL storage_provider_id means "no folder-level default".
  `storage_provider_id` VARCHAR(30) NULL,
  `storage_prefix`      VARCHAR(255) NULL,
  `created_by`         INT UNSIGNED NULL,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_folder_parent` FOREIGN KEY (`parent_id`) REFERENCES `folders`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_folder_dept`   FOREIGN KEY (`department_id`) REFERENCES `departments`(`id`),
  CONSTRAINT `fk_folder_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes`(`id`),
  CONSTRAINT `fk_folder_storage` FOREIGN KEY (`storage_provider_id`) REFERENCES `integrations`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_folder_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  UNIQUE KEY `uq_folder_path` (`company_id`, `path`)
) ENGINE=InnoDB;

CREATE TABLE `documents` (
  `id`                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`         INT UNSIGNED NOT NULL,
  `record_no`          VARCHAR(40) NOT NULL,  -- e.g. PC-2026-0433
  `title`              VARCHAR(255) NOT NULL,
  `document_type_id`   INT UNSIGNED NOT NULL,
  `folder_id`          INT UNSIGNED NOT NULL,
  `department_id`      INT UNSIGNED NULL,
  `member_number`      VARCHAR(40) NULL,             -- pension scheme member reference
  `member_name`        VARCHAR(150) NULL,
  `classification`     ENUM('public','internal','restricted','confidential') NOT NULL DEFAULT 'internal',
  -- Per-document override of the global `watermark_downloads` system
  -- setting: 'inherit' defers to it, 'on'/'off' force the behaviour for
  -- this document regardless of the global switch.
  `watermark_mode`     ENUM('inherit','on','off') NOT NULL DEFAULT 'inherit',
  `status`             ENUM('draft','pending_approval','approved','rejected','declared_final','archived','disposed') NOT NULL DEFAULT 'draft',
  `retention_class_id` INT UNSIGNED NULL,
  `retention_start_at` DATETIME NULL,                -- set when declared final
  `retention_due_at`   DATETIME NULL,
  `current_version_id` INT UNSIGNED NULL,             -- FK added after document_versions exists
  `owner_id`           INT UNSIGNED NOT NULL,         -- custodian
  `created_by`          INT UNSIGNED NOT NULL,
  `created_at`          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_doc_type`   FOREIGN KEY (`document_type_id`) REFERENCES `document_types`(`id`),
  CONSTRAINT `fk_doc_folder` FOREIGN KEY (`folder_id`) REFERENCES `folders`(`id`),
  CONSTRAINT `fk_doc_dept`   FOREIGN KEY (`department_id`) REFERENCES `departments`(`id`),
  CONSTRAINT `fk_doc_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes`(`id`),
  CONSTRAINT `fk_doc_owner`  FOREIGN KEY (`owner_id`) REFERENCES `users`(`id`),
  CONSTRAINT `fk_doc_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  UNIQUE KEY `uq_doc_company_record_no` (`company_id`, `record_no`),
  INDEX `ix_doc_member` (`member_number`),
  INDEX `ix_doc_status` (`status`),
  FULLTEXT KEY `ftx_doc_title` (`title`)
) ENGINE=InnoDB;

-- Admin-issued index values ("indexing structures"), one per document type,
-- claimed by exactly one document each. Uploads select from the `available`
-- pool instead of the system inventing/free-typing a record_no — see
-- services/recordIndex.service.js.
CREATE TABLE `record_indexes` (
  `id`                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`          INT UNSIGNED NOT NULL,
  `document_type_id`    INT UNSIGNED NOT NULL,
  `index_value`         VARCHAR(40) NOT NULL,
  `status`              ENUM('available','used') NOT NULL DEFAULT 'available',
  `used_by_document_id` INT UNSIGNED NULL,
  `created_by`          INT UNSIGNED NOT NULL,
  `created_at`          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `used_at`             DATETIME NULL,
  UNIQUE KEY `uq_recidx_company_value` (`company_id`, `index_value`),
  KEY `idx_recidx_lookup` (`company_id`, `document_type_id`, `status`),
  CONSTRAINT `fk_recidx_type` FOREIGN KEY (`document_type_id`) REFERENCES `document_types`(`id`),
  CONSTRAINT `fk_recidx_doc`  FOREIGN KEY (`used_by_document_id`) REFERENCES `documents`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Optional user-defined label:value tags on a document (Smart Upload's
-- "custom indexing"), searchable alongside title/OCR text.
CREATE TABLE `document_custom_fields` (
  `id`          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`  INT UNSIGNED NOT NULL,
  `document_id` INT UNSIGNED NOT NULL,
  `field_label` VARCHAR(100) NOT NULL,
  `field_value` VARCHAR(500) NOT NULL,
  `created_at`  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_custom_field_document` FOREIGN KEY (`document_id`) REFERENCES `documents`(`id`) ON DELETE CASCADE,
  INDEX `ix_custom_field_document` (`document_id`),
  FULLTEXT KEY `ftx_custom_field_value` (`field_value`)
) ENGINE=InnoDB;

-- Where the encrypted binary lives in the chosen cloud provider
CREATE TABLE `document_storage_objects` (
  `id`               BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`       INT UNSIGNED NOT NULL,
  `provider`         ENUM('aws_s3','azure_blob','gcp_storage','local') NOT NULL,
  `bucket_or_container` VARCHAR(190) NOT NULL,
  `object_key`       VARCHAR(500) NOT NULL,          -- e.g. documents/2026/PC-2026-0433/v1/<uuid>.enc
  `region`           VARCHAR(60) NULL,
  `content_type`     VARCHAR(120) NOT NULL DEFAULT 'application/octet-stream',
  `size_bytes`       BIGINT UNSIGNED NOT NULL DEFAULT 0,
  `is_encrypted`     TINYINT(1) NOT NULL DEFAULT 1,   -- encrypted at rest (envelope encryption before upload)
  `checksum_sha256`  CHAR(64) NOT NULL,               -- of the *plaintext* file, for integrity verification after decrypt
  `uploaded_at`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_storage_object` (`provider`, `bucket_or_container`, `object_key`(255))
) ENGINE=InnoDB;

-- Master key metadata (rotation tracking). The actual KEK material lives in
-- env / a secrets manager / cloud KMS — never in this table. company_id
-- lets each tenant eventually rotate its own KEK independently, so a key
-- compromise for one company doesn't expose another's data.
CREATE TABLE `key_encryption_keys` (
  `id`              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`      INT UNSIGNED NOT NULL,
  `kek_version`     VARCHAR(40) NOT NULL UNIQUE,     -- e.g. kek-2026-08
  `provider`        ENUM('env','aws_kms','azure_key_vault','gcp_kms') NOT NULL DEFAULT 'env',
  `kms_key_reference` VARCHAR(255) NULL,             -- ARN / Key Vault URI / KMS resource name
  `is_active`       TINYINT(1) NOT NULL DEFAULT 1,
  `created_at`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `rotated_at`      DATETIME NULL
) ENGINE=InnoDB;

CREATE TABLE `document_versions` (
  `id`                INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`        INT UNSIGNED NOT NULL,
  `document_id`       INT UNSIGNED NOT NULL,
  `version_no`        INT UNSIGNED NOT NULL,        -- 1, 2, 3 ...
  `file_name`         VARCHAR(255) NOT NULL,
  `mime_type`         VARCHAR(120) NOT NULL,
  `size_bytes`        BIGINT UNSIGNED NOT NULL,
  `page_count`        INT UNSIGNED NULL,             -- NULL = couldn't be determined for this file type (services/pageCount.service.js)
  `page_count_estimated` TINYINT(1) NOT NULL DEFAULT 0, -- 1 = computed from text length (plain text, metadata-less .docx), not read from the file
  `storage_object_id` BIGINT UNSIGNED NOT NULL,
  `ocr_text`          MEDIUMTEXT NULL,               -- extracted searchable text (from OCR pipeline)
  `is_current`        TINYINT(1) NOT NULL DEFAULT 1,
  `created_by`        INT UNSIGNED NOT NULL,
  `created_at`        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_ver_document` FOREIGN KEY (`document_id`) REFERENCES `documents`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ver_storage`  FOREIGN KEY (`storage_object_id`) REFERENCES `document_storage_objects`(`id`),
  CONSTRAINT `fk_ver_creator`  FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  UNIQUE KEY `uq_doc_version` (`document_id`, `version_no`),
  FULLTEXT KEY `ftx_ocr_text` (`ocr_text`)
) ENGINE=InnoDB;

ALTER TABLE `documents`
  ADD CONSTRAINT `fk_doc_current_version`
  FOREIGN KEY (`current_version_id`) REFERENCES `document_versions`(`id`);

-- The per-document-version data encryption key (DEK), itself wrapped
-- ("envelope encrypted") by the active KEK. The app reads this row,
-- unwraps the DEK using the KEK, then decrypts the object fetched from
-- cloud storage into a readable format for the viewer.
CREATE TABLE `document_encryption_keys` (
  `id`                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`          INT UNSIGNED NOT NULL,
  `document_version_id` INT UNSIGNED NOT NULL UNIQUE,
  `key_encryption_key_id` INT UNSIGNED NOT NULL,
  `algorithm`           VARCHAR(40) NOT NULL DEFAULT 'aes-256-gcm',
  `wrapped_dek`         VARBINARY(512) NOT NULL,   -- DEK encrypted with the KEK
  `dek_iv`              VARBINARY(32) NOT NULL,    -- IV used to wrap the DEK
  `dek_auth_tag`        VARBINARY(32) NOT NULL,
  `file_iv`             VARBINARY(32) NOT NULL,    -- IV used to encrypt the file itself with the DEK
  `file_auth_tag`       VARBINARY(32) NOT NULL,
  `created_at`          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_dek_version` FOREIGN KEY (`document_version_id`) REFERENCES `document_versions`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dek_kek`     FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys`(`id`)
) ENGINE=InnoDB;

-- Expiring, revocable public links for the Sharing & Links screen
-- (routes/sharing.routes.js) — a recipient with the link and no EDMS
-- account of their own can view/download the current version until
-- expires_at or revoked_at, whichever comes first.
CREATE TABLE `document_share_links` (
  `id`               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`       INT UNSIGNED NOT NULL,
  `document_id`      INT UNSIGNED NOT NULL,
  `token`            CHAR(43) NOT NULL UNIQUE,   -- URL-safe base64, 32 random bytes
  `created_by`       INT UNSIGNED NOT NULL,
  `expires_at`       DATETIME NOT NULL,
  `revoked_at`       DATETIME NULL,
  `access_count`     INT UNSIGNED NOT NULL DEFAULT 0,
  `last_accessed_at` DATETIME NULL,
  `created_at`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_share_document` FOREIGN KEY (`document_id`) REFERENCES `documents`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_share_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  INDEX `ix_share_document` (`document_id`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. ACCESS CONTROL (folder & document level, inheritable)
-- ---------------------------------------------------------------------

-- target_type/target_id is polymorphic (no FK possible), so company_id
-- can't be inherited via JOIN — it's set explicitly by application code
-- from the acting user's own company at creation time (always known,
-- never nullable, unlike audit_log below).
CREATE TABLE `document_acl` (
  `id`              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`      INT UNSIGNED NOT NULL,
  `target_type`     ENUM('folder','document') NOT NULL,
  `target_id`       INT UNSIGNED NOT NULL,          -- folders.id or documents.id
  `principal_type`  ENUM('user','group') NOT NULL,
  `principal_id`    INT UNSIGNED NOT NULL,          -- users.id or groups.id
  `permission_level` ENUM('view','comment','edit','approve','full_control') NOT NULL,
  `granted_by`      INT UNSIGNED NOT NULL,
  `granted_at`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_acl_grantor` FOREIGN KEY (`granted_by`) REFERENCES `users`(`id`),
  INDEX `ix_acl_target` (`target_type`, `target_id`),
  INDEX `ix_acl_principal` (`principal_type`, `principal_id`)
) ENGINE=InnoDB;

-- A user without access to a folder/document asks for it here instead of
-- needing someone to notice and grant it unprompted; whoever can already
-- grant/revoke document_acl on the target (requireModuleAccess('permissions',
-- true) — see permissions.routes.js) can also approve/deny the request.
-- Approval creates the matching document_acl row; nothing here replaces it.
CREATE TABLE `access_requests` (
  `id`              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`      INT UNSIGNED NOT NULL,
  `target_type`     ENUM('folder','document') NOT NULL,
  `target_id`       INT UNSIGNED NOT NULL,
  `requested_level` ENUM('view','comment','edit','approve','full_control') NOT NULL DEFAULT 'view',
  `reason`          VARCHAR(500) NULL,
  `requester_id`    INT UNSIGNED NOT NULL,
  `status`          ENUM('pending','approved','denied') NOT NULL DEFAULT 'pending',
  `decided_by`      INT UNSIGNED NULL,
  `decided_at`      DATETIME NULL,
  `decision_note`   VARCHAR(500) NULL,
  `created_at`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_accreq_requester` FOREIGN KEY (`requester_id`) REFERENCES `users`(`id`),
  CONSTRAINT `fk_accreq_decider` FOREIGN KEY (`decided_by`) REFERENCES `users`(`id`),
  INDEX `ix_accreq_target` (`target_type`, `target_id`),
  INDEX `ix_accreq_status` (`status`)
) ENGINE=InnoDB;

-- role x module permission matrix (e.g. can Finance Officer open "Governance/Audit"?)
-- company_id is redundant with role_id's own scope (every role belongs to
-- one company) but kept explicit anyway, matching every other table here,
-- so the eventual query migration can filter this table the same
-- mechanical way as everything else.
CREATE TABLE `role_module_permissions` (
  `company_id` INT UNSIGNED NOT NULL,
  `role_id`   INT UNSIGNED NOT NULL,
  `module`    VARCHAR(60) NOT NULL,   -- dashboard, repository, capture, search, versions, viewer, permissions, security, users, departments, settings, backup, workflow, integrations, reports, audit, retention, approvals, indexing
  `can_view`  TINYINT(1) NOT NULL DEFAULT 0,
  `can_edit`  TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`role_id`, `module`),
  CONSTRAINT `fk_rmp_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. WORKFLOW / APPROVALS
-- ---------------------------------------------------------------------

CREATE TABLE `workflows` (
  `id`                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`         INT UNSIGNED NOT NULL,
  `name`               VARCHAR(150) NOT NULL,
  `trigger_doc_type_id` INT UNSIGNED NULL,
  `trigger_folder_id`  INT UNSIGNED NULL,
  `is_active`          TINYINT(1) NOT NULL DEFAULT 1,
  -- Third trigger mechanism alongside trigger_doc_type_id/trigger_folder_id
  -- above: fires on a schedule instead of a document-creation event. There
  -- is no document-templating concept anywhere in this app, so a scheduled
  -- fire re-routes ONE admin-chosen existing document through the workflow
  -- again each time (services/workflow/schedule_scheduler.js) rather than
  -- generating a new one.
  `schedule_enabled`   TINYINT(1) NOT NULL DEFAULT 0,
  `schedule_target_document_id` INT UNSIGNED NULL,
  `schedule_start_at`  DATETIME NULL,
  `schedule_recurrence` ENUM('once','daily','weekly','monthly','yearly') NULL,
  -- NULL = repeats forever (until disabled by hand). Set = the loop stops
  -- once the next computed occurrence would fall after this.
  `schedule_end_at`    DATETIME NULL,
  -- The scheduler's poll cursor: next time this workflow should fire.
  -- Recomputed from schedule_recurrence after every fire; NULL/disabled
  -- once schedule_recurrence = 'once' has fired or schedule_end_at passes.
  `schedule_next_run_at` DATETIME NULL,
  `created_by`         INT UNSIGNED NOT NULL,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_wf_doctype` FOREIGN KEY (`trigger_doc_type_id`) REFERENCES `document_types`(`id`),
  CONSTRAINT `fk_wf_folder`  FOREIGN KEY (`trigger_folder_id`) REFERENCES `folders`(`id`),
  CONSTRAINT `fk_wf_schedule_doc` FOREIGN KEY (`schedule_target_document_id`) REFERENCES `documents`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_wf_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  INDEX `ix_wf_schedule_due` (`schedule_enabled`, `schedule_next_run_at`)
) ENGINE=InnoDB;

CREATE TABLE `workflow_steps` (
  `id`          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`  INT UNSIGNED NOT NULL,
  `workflow_id` INT UNSIGNED NOT NULL,
  `step_order`  SMALLINT UNSIGNED NOT NULL,
  `step_name`   VARCHAR(150) NOT NULL,
  `role_id`     INT UNSIGNED NOT NULL,
  -- When set, this step is assigned directly to this person instead of
  -- "whoever holds role_id" — granular per-user routing rather than only
  -- unit/department (role) level. role_id is still required (it still
  -- governs the SLA-escalation pool's meaning) but is skipped for
  -- resolving the initial approver when assignee_user_id is present.
  `assignee_user_id` INT UNSIGNED NULL,
  `sla_days`    SMALLINT UNSIGNED NOT NULL DEFAULT 2,
  -- NULL = escalate to Records Manager (the default governance role) once
  -- this step's approval has been pending longer than sla_days.
  `escalation_role_id` INT UNSIGNED NULL,
  -- When set, reaching this step starts an instance of the referenced
  -- workflow against the same document instead of assigning `role_id` a
  -- human approval directly; this step's own advancement waits for that
  -- child instance to reach a terminal state. `role_id` is still required
  -- by the column above but is ignored for a step configured this way.
  `sub_workflow_id`    INT UNSIGNED NULL,
  -- When set, approving this step requires the approver to have a saved
  -- user_signatures row — its ciphertext is snapshotted into
  -- workflow_approval_signatures at the moment of approval.
  `requires_signature` TINYINT(1) NOT NULL DEFAULT 0,
  CONSTRAINT `fk_wfs_workflow`   FOREIGN KEY (`workflow_id`) REFERENCES `workflows`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_wfs_role`       FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`),
  CONSTRAINT `fk_wfs_assignee`   FOREIGN KEY (`assignee_user_id`) REFERENCES `users`(`id`),
  CONSTRAINT `fk_wfs_esc_role`   FOREIGN KEY (`escalation_role_id`) REFERENCES `roles`(`id`),
  CONSTRAINT `fk_wfs_subwf`      FOREIGN KEY (`sub_workflow_id`) REFERENCES `workflows`(`id`),
  UNIQUE KEY `uq_wf_step_order` (`workflow_id`, `step_order`)
) ENGINE=InnoDB;

CREATE TABLE `document_workflow_instances` (
  `id`             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`     INT UNSIGNED NOT NULL,
  `document_id`    INT UNSIGNED NOT NULL,
  `workflow_id`    INT UNSIGNED NOT NULL,
  `current_step_id` INT UNSIGNED NULL,
  `status`         ENUM('in_progress','approved','rejected','cancelled') NOT NULL DEFAULT 'in_progress',
  -- Self-reference: set when this instance exists only to satisfy a
  -- sub_workflow_id step of another (parent) instance — see
  -- workflow_steps.sub_workflow_id. A sub-workflow step has no human
  -- approver, so this links to the parent INSTANCE (which is "sitting" at
  -- that step via its own current_step_id) rather than a workflow_approvals
  -- row, which always requires a non-null approver_id.
  `parent_instance_id` BIGINT UNSIGNED NULL,
  `started_at`     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `completed_at`   DATETIME NULL,
  CONSTRAINT `fk_dwi_document` FOREIGN KEY (`document_id`) REFERENCES `documents`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dwi_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows`(`id`),
  CONSTRAINT `fk_dwi_step`     FOREIGN KEY (`current_step_id`) REFERENCES `workflow_steps`(`id`),
  CONSTRAINT `fk_dwi_parent_instance` FOREIGN KEY (`parent_instance_id`) REFERENCES `document_workflow_instances`(`id`)
) ENGINE=InnoDB;

CREATE TABLE `workflow_approvals` (
  `id`             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`     INT UNSIGNED NOT NULL,
  `instance_id`    BIGINT UNSIGNED NOT NULL,
  `step_id`        INT UNSIGNED NOT NULL,
  `approver_id`    INT UNSIGNED NOT NULL,
  `decision`       ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `comment`        VARCHAR(500) NULL,
  `decided_at`     DATETIME NULL,
  -- Set by the escalation scheduler (services/workflow/scheduler.js) the
  -- first time this pending approval is found overdue against its step's
  -- sla_days, so it's only ever escalated once.
  `escalated_at`   DATETIME NULL,
  `created_at`     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_appr_instance` FOREIGN KEY (`instance_id`) REFERENCES `document_workflow_instances`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_appr_step`     FOREIGN KEY (`step_id`) REFERENCES `workflow_steps`(`id`),
  CONSTRAINT `fk_appr_user`     FOREIGN KEY (`approver_id`) REFERENCES `users`(`id`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. AUDIT TRAIL (append-only, hash-chained for tamper evidence)
-- ---------------------------------------------------------------------

-- company_id is nullable here (unlike every other tenant table): a failed
-- login attempt against an unrecognised email/companyCode combination has
-- no resolvable company, and this row must still be written for the
-- security trail. services/audit.service.js#logAudit exposes companyId as
-- an optional param (default null) — non-breaking for its ~40 existing
-- call sites that don't pass it yet.
CREATE TABLE `audit_log` (
  `id`            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`    INT UNSIGNED NULL,
  `user_id`       INT UNSIGNED NULL,
  `action`        ENUM('View','Edit','Approve','Capture','Download','Permission','Login','Login failed',
                        'Integration','Declare record','Disposal','Create','Delete','MFA','Logout',
                        'Backup','Restore') NOT NULL,
  `record_type`   VARCHAR(60) NULL,     -- document, folder, user, workflow, integration ...
  `record_id`     VARCHAR(60) NULL,
  `detail`        VARCHAR(500) NULL,
  `ip_address`    VARCHAR(45) NULL,
  `user_agent`    VARCHAR(255) NULL,
  `prev_hash`     CHAR(64) NULL,
  `entry_hash`    CHAR(64) NOT NULL,    -- sha256(prev_hash + canonical(this row)) — verifies chain integrity
  `created_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  INDEX `ix_audit_company` (`company_id`),
  INDEX `ix_audit_created` (`created_at`),
  INDEX `ix_audit_record` (`record_type`, `record_id`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. NOTIFICATIONS
-- ---------------------------------------------------------------------

CREATE TABLE `notifications` (
  `id`             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`     INT UNSIGNED NOT NULL,
  `user_id`        INT UNSIGNED NOT NULL,
  `type`           VARCHAR(60) NOT NULL,   -- approval_pending, workflow_sla_breach, document_shared ...
  `title`          VARCHAR(190) NOT NULL,
  `body`           VARCHAR(500) NULL,
  `related_record_type` VARCHAR(60) NULL,
  `related_record_id`   VARCHAR(60) NULL,
  `is_read`        TINYINT(1) NOT NULL DEFAULT 0,
  `created_at`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. INTEGRATIONS & CAPTURE
-- ---------------------------------------------------------------------

-- NOTE: integrations.routes.js / ad.service.js stay unmigrated this pass
-- (out of scope — see plan). `id` deliberately keeps its existing bare
-- business-key PRIMARY KEY (not redesigned to a composite) so those
-- routes' existing `WHERE id = ?` queries keep working unmodified; with
-- only one company today, that's equivalent to (company_id, id) in
-- practice. A second company wanting its own AD/SMTP/S3 config needs this
-- table's PK properly redesigned + its routes migrated as a follow-up.
CREATE TABLE `integrations` (
  `id`            VARCHAR(30) PRIMARY KEY,     -- 'ad', 'hris', 'smtp', 'aws_s3', 'azure_blob', 'gcp_storage', 'sms'
  `company_id`    INT UNSIGNED NOT NULL,
  `name`          VARCHAR(150) NOT NULL,
  `description`   VARCHAR(255) NULL,
  `endpoint`      VARCHAR(255) NULL,
  `status`        ENUM('connected','disconnected','error') NOT NULL DEFAULT 'disconnected',
  `config_json`   JSON NULL,                   -- non-secret config only; secrets stay in env/.env
  `last_sync_at`  DATETIME NULL,
  `stats_json`    JSON NULL,
  `updated_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX `ix_integration_company` (`company_id`)
) ENGINE=InnoDB;

-- Long-lived bearer credentials for headless callers (today: the local
-- watched-folder agent's POST /api/agent/upload) that can't hold a normal
-- 15-minute JWT session. Only the salted hash is stored — the raw key is
-- shown once, at creation time, same principle as a password. Each key
-- acts as the `created_by` user for audit/ownership purposes.
CREATE TABLE `api_keys` (
  `id`            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`    INT UNSIGNED NOT NULL,
  `name`          VARCHAR(150) NOT NULL,
  `key_prefix`    VARCHAR(12) NOT NULL,   -- shown alongside `name` so an admin can tell keys apart without the raw value
  `key_hash`      CHAR(64) NOT NULL,      -- sha256(raw key), hex
  `scope`         VARCHAR(50) NOT NULL DEFAULT 'capture_upload',
  `default_folder_id` INT UNSIGNED NULL,  -- Repository folder this agent's uploads are filed into (NULL = the Watched Folder connector's destination)
  `created_by`    INT UNSIGNED NOT NULL,
  `last_used_at`  DATETIME NULL,
  `revoked_at`    DATETIME NULL,
  `created_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_api_key_hash` (`key_hash`),
  CONSTRAINT `fk_apikey_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  CONSTRAINT `fk_apikey_folder` FOREIGN KEY (`default_folder_id`) REFERENCES `folders`(`id`) ON DELETE SET NULL,
  INDEX `ix_apikey_company` (`company_id`)
) ENGINE=InnoDB;

CREATE TABLE `capture_batches` (
  `id`             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`     INT UNSIGNED NOT NULL,
  `batch_no`       VARCHAR(40) NOT NULL,
  `source`         ENUM('network_scanner','watched_folder','email_intake','device_upload','manual_upload','ftp') NOT NULL,
  `status`         ENUM('running','completed','completed_with_errors','failed') NOT NULL DEFAULT 'completed',
  `pages`          INT UNSIGNED NOT NULL DEFAULT 0,
  `documents`      INT UNSIGNED NOT NULL DEFAULT 0,
  `success_rate`   DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  `started_at`     DATETIME NULL,
  `completed_at`   DATETIME NULL,
  `created_by`     INT UNSIGNED NULL,
  `created_at`     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_batch_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`),
  UNIQUE KEY `uq_batch_company_no` (`company_id`, `batch_no`)
) ENGINE=InnoDB;

-- Per-file outcome within a batch — links a batch to the real documents it
-- produced (or records why a file failed), without needing a column on
-- `documents` itself.
CREATE TABLE `capture_batch_items` (
  `id`                BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`        INT UNSIGNED NOT NULL,
  `batch_id`          INT UNSIGNED NOT NULL,
  `source_file_name`  VARCHAR(255) NOT NULL,
  `status`            ENUM('succeeded','failed','duplicate') NOT NULL,
  `document_id`       INT UNSIGNED NULL,
  `error_message`     VARCHAR(500) NULL,
  `created_at`        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_batch_item_batch` FOREIGN KEY (`batch_id`) REFERENCES `capture_batches`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_batch_item_document` FOREIGN KEY (`document_id`) REFERENCES `documents`(`id`) ON DELETE SET NULL,
  INDEX `ix_batch_item_batch` (`batch_id`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 9. SYSTEM SETTINGS
-- ---------------------------------------------------------------------

-- NOTE: settings.routes.js stays unmigrated this pass, same reasoning and
-- same "PK left alone" treatment as `integrations` above.
CREATE TABLE `system_settings` (
  `setting_key`   VARCHAR(80) PRIMARY KEY,
  `company_id`    INT UNSIGNED NOT NULL,
  `setting_value` VARCHAR(500) NULL,
  `description`   VARCHAR(255) NULL,
  `updated_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX `ix_setting_company` (`company_id`)
) ENGINE=InnoDB;

-- Admin-managed watermark text options — which one is currently "active"
-- (stamped on every downloaded PDF) lives in system_settings as
-- 'active_watermark_template_id', same lazily-created-on-first-use pattern
-- as 'active_storage_provider'. See services/watermark.service.js.
CREATE TABLE `watermark_templates` (
  `id`         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id` INT UNSIGNED NOT NULL,
  `label`      VARCHAR(100) NOT NULL,
  `text`       VARCHAR(200) NOT NULL,
  `created_by` INT UNSIGNED NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_watermark_company_label` (`company_id`, `label`)
) ENGINE=InnoDB;

-- Per-user appearance/UX preferences — deliberately separate from
-- system_settings (which is global), so theme etc. is per-person.
CREATE TABLE `user_preferences` (
  `user_id`      INT UNSIGNED PRIMARY KEY,
  `company_id`   INT UNSIGNED NOT NULL,
  `theme_mode`   ENUM('system','light','dark') NOT NULL DEFAULT 'system',
  `density`      ENUM('comfortable','compact') NOT NULL DEFAULT 'comfortable',
  `updated_at`   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_prefs_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- One saved signature per user (drawn or an uploaded transparent PNG),
-- used to auto-stamp approvals on workflow_steps.requires_signature
-- steps. Same envelope-encryption shape as document_encryption_keys
-- (services/crypto.service.js's envelopeEncryptFile/envelopeDecryptFile),
-- except the ciphertext itself is stored directly here (encrypted_image)
-- rather than uploaded to cloud storage — deliberate, since this is a
-- small (<1MB) image, not a full document.
CREATE TABLE `user_signatures` (
  `user_id`               INT UNSIGNED PRIMARY KEY,
  `company_id`            INT UNSIGNED NOT NULL,
  `encrypted_image`       MEDIUMBLOB NOT NULL,
  `key_encryption_key_id` INT UNSIGNED NOT NULL,
  `wrapped_dek`           VARBINARY(512) NOT NULL,
  `dek_iv`                VARBINARY(32) NOT NULL,
  `dek_auth_tag`          VARBINARY(32) NOT NULL,
  `file_iv`               VARBINARY(32) NOT NULL,
  `file_auth_tag`         VARBINARY(32) NOT NULL,
  `checksum_sha256`       CHAR(64) NOT NULL,
  `content_type`          VARCHAR(50) NOT NULL DEFAULT 'image/png',
  `created_at`            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_sig_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_sig_kek`  FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys`(`id`)
) ENGINE=InnoDB;

-- Immutable snapshot of the signature actually used to approve one
-- workflow_approvals row — deliberately NOT a live reference to
-- user_signatures: a user replacing their saved signature later must
-- never retroactively change what a past, already-decided approval
-- appears to have been signed with (same "what happened at time T stays
-- verifiable as it was at time T" principle as the audit hash-chain).
-- Insert-only; one row per signed approval.
CREATE TABLE `workflow_approval_signatures` (
  `id`                    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`            INT UNSIGNED NOT NULL,
  `approval_id`           BIGINT UNSIGNED NOT NULL UNIQUE,
  `encrypted_image`       MEDIUMBLOB NOT NULL,
  `key_encryption_key_id` INT UNSIGNED NOT NULL,
  `wrapped_dek`           VARBINARY(512) NOT NULL,
  `dek_iv`                VARBINARY(32) NOT NULL,
  `dek_auth_tag`          VARBINARY(32) NOT NULL,
  `file_iv`               VARBINARY(32) NOT NULL,
  `file_auth_tag`         VARBINARY(32) NOT NULL,
  `created_at`            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_wfas_approval` FOREIGN KEY (`approval_id`) REFERENCES `workflow_approvals`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_wfas_kek`      FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys`(`id`)
) ENGINE=InnoDB;

-- A personal saved "which KPI/graph sections to show" view for the Reports
-- screen — per-user, not an org-wide admin list like watermark_templates or
-- record_indexes, since this is "how I like my own report to look."
-- `sections` is a JSON array of section keys (see
-- backend/services/reports.service.js's REPORT_SECTIONS), used to filter
-- both the on-screen card grid and GET /api/reports/export identically.
CREATE TABLE `report_templates` (
  `id`         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id` INT UNSIGNED NOT NULL,
  `user_id`    INT UNSIGNED NOT NULL,
  `name`       VARCHAR(100) NOT NULL,
  `sections`   JSON NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_report_template_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  UNIQUE KEY `uq_report_template` (`user_id`, `name`)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 10. BACKUP & DISASTER RECOVERY
-- ---------------------------------------------------------------------

-- company_id is nullable: a backup dumps the WHOLE database (every
-- company's data in one archive, see services/backup.service.js), and the
-- automatic nightly scheduler that triggers most of them has no
-- authenticated-user/company context at all — unlike every other table
-- here, this one is a genuinely cross-tenant, platform-level operation.
CREATE TABLE `backups` (
  `id`               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `company_id`       INT UNSIGNED NULL,
  `file_key`         VARCHAR(255) NOT NULL,      -- storage key/path of the encrypted archive
  `size_bytes`       BIGINT UNSIGNED NULL,
  `storage_provider` VARCHAR(30) NOT NULL,
  `status`           ENUM('running','completed','failed') NOT NULL DEFAULT 'running',
  `error_message`    VARCHAR(500) NULL,
  -- Envelope-encryption key material (same AES-256-GCM scheme as document_encryption_keys),
  -- stored here directly since a backup archive isn't a document_version.
  `wrapped_dek`      VARBINARY(255) NULL,
  `dek_iv`           VARBINARY(32) NULL,
  `dek_auth_tag`     VARBINARY(32) NULL,
  `file_iv`          VARBINARY(32) NULL,
  `file_auth_tag`    VARBINARY(32) NULL,
  `checksum_sha256`  CHAR(64) NULL,
  `created_by`       INT UNSIGNED NULL,
  `created_at`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `completed_at`     DATETIME NULL,
  CONSTRAINT `fk_backup_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`)
) ENGINE=InnoDB;

-- =====================================================================
-- SEED DATA
-- =====================================================================

INSERT INTO `departments` (`company_id`, `name`, `description`) VALUES
(1, 'Benefits', 'Pension claims and benefit processing'),
(1, 'Finance', 'Contributions, payouts and treasury'),
(1, 'Records Management', 'Registry, retention and disposal'),
(1, 'ICT', 'Systems and integrations'),
(1, 'Human Resources', 'Staff administration');

INSERT INTO `roles` (`company_id`, `name`, `description`, `mfa_required`, `is_system_role`) VALUES
(1, 'Records Officer', 'Captures and indexes records', 0, 0),
(1, 'Approving Manager', 'Approves claims and workflow steps', 1, 0),
(1, 'Finance Officer', 'Handles payouts and contributions', 1, 0),
(1, 'Records Manager', 'Owns retention schedules and ACL exceptions', 1, 1),
(1, 'System Administrator', 'Full system configuration access', 1, 1),
(1, 'Internal Auditor', 'Read-only access to audit trail and reports', 1, 0);

INSERT INTO `document_types` (`company_id`, `name`, `code`) VALUES
(1, 'Claim — Retirement', 'PC'),
(1, 'Claim — Ill Health', 'IH'),
(1, 'Contribution Statement', 'CS'),
(1, 'Payout Voucher', 'PV'),
(1, 'Member Statement', 'MS'),
(1, 'Imported / Unclassified', 'IMP');

INSERT INTO `retention_classes` (`company_id`, `code`, `name`, `retention_years`, `trigger_event`, `disposal_action`) VALUES
(1, 'RC-CLAIM-7', 'Pension claim records', 7, 'record declared final', 'transfer_to_national_archives'),
(1, 'RC-CONTRIB-10', 'Contribution records', 10, 'record declared final', 'archive'),
(1, 'RC-PAYOUT-7', 'Payout records', 7, 'record declared final', 'archive'),
(1, 'RC-GOV-PERM', 'Governance / permanent records', 99, 'record declared final', 'review');

INSERT INTO `integrations` (`id`, `company_id`, `name`, `description`, `endpoint`, `status`) VALUES
('hris', 1, 'HRIS — Government Payroll', 'Member service records & exits', 'sftp://payroll.gov.sz/exports', 'connected'),
('smtp', 1, 'E-mail & notifications', 'Approval alerts, statement delivery', 'smtp.pspf.co.sz:587', 'connected'),
('aws_s3', 1, 'AWS S3', 'Primary encrypted document store', NULL, 'disconnected'),
('azure_blob', 1, 'Azure Blob Storage', 'Secondary / DR document store', NULL, 'disconnected'),
('gcp_storage', 1, 'Google Cloud Storage', 'Alternate document store', NULL, 'disconnected'),
('local', 1, 'Local disk (dev)', 'Filesystem fallback for local/XAMPP development', NULL, 'connected');

-- Active Directory: config_json holds real (non-secret) LDAP connection
-- settings read by services/ad.service.js; the service-account bind
-- password lives in .env as AD_BIND_PASSWORD, never in this table (same
-- convention as FTP_INTAKE_PASSWORD/IMAP_INTAKE_PASSWORD below).
INSERT INTO `integrations` (`id`, `company_id`, `name`, `description`, `endpoint`, `status`, `config_json`) VALUES
('ad', 1, 'Active Directory', 'Single sign-on & group membership', 'ldaps://dc01.pspf.local:636', 'disconnected',
 '{"url": "ldaps://dc01.pspf.local:636", "bindDN": "", "searchBase": "dc=pspf,dc=local", "searchFilter": "(&(objectClass=user)(mail={{email}}))", "tlsRejectUnauthorized": true, "enabled": false}');

-- SMS: config_json.provider picks the gateway — 'vonage' or 'httpsms'
-- (services/sms.service.js). For Vonage only the non-secret sender id is
-- stored here; its key/secret live in .env as VONAGE_API_KEY/VONAGE_API_SECRET.
-- For httpSMS, httpsmsApiKey (admin-editable, like the SMTP password) and
-- httpsmsFrom (the sending phone's number) are stored here, with
-- HTTPSMS_API_KEY/HTTPSMS_FROM in .env as fallbacks.
INSERT INTO `integrations` (`id`, `company_id`, `name`, `description`, `endpoint`, `status`, `config_json`) VALUES
('sms', 1, 'SMS Gateway', 'MFA one-time codes and alert delivery', 'rest.nexmo.com', 'disconnected',
 '{"provider": "vonage", "from": "PSPFEDMS", "enabled": true}');

-- Automated Capture & Scan intake connectors. `config_json` holds
-- non-secret settings (poll target/interval/enabled); real credentials
-- (FTP/IMAP passwords) live in .env as FTP_INTAKE_PASSWORD /
-- IMAP_INTAKE_PASSWORD, never in this table. ids match capture_batches.source.
INSERT INTO `integrations` (`id`, `company_id`, `name`, `description`, `endpoint`, `status`, `config_json`) VALUES
('watched_folder', 1, 'Watched Folder', 'Auto-captures files dropped into a local intake directory - also the landing point for a network scanner''s "scan to folder" feature', NULL, 'disconnected', '{"path": "", "pollIntervalSeconds": 20, "enabled": true}'),
('ftp', 1, 'FTP Intake', 'Polls a remote FTP/SFTP directory for new documents', NULL, 'disconnected', '{"host": "", "port": 21, "user": "", "path": "/", "pollIntervalMinutes": 15, "enabled": false}'),
('email_intake', 1, 'Email Intake', 'Polls a mailbox for new messages with attachments - also the landing point for a network scanner''s "scan to email" feature', NULL, 'disconnected', '{"host": "", "port": 993, "user": "", "mailbox": "INBOX", "pollIntervalMinutes": 10, "enabled": false}');

-- Outbound webhook: the one push-direction integration in this app (every
-- other row above pulls data in or stores it). config_json holds the
-- non-secret poll interval/enabled flag; authToken (if set) lives in
-- config_json too since it's this connector's only secret and the target
-- is admin-chosen, not a shared external vendor credential.
INSERT INTO `integrations` (`id`, `company_id`, `name`, `description`, `endpoint`, `status`, `config_json`) VALUES
('webhook', 1, 'Outbound Webhook', 'Pushes document counts and recent activity to an external system', NULL, 'disconnected', '{"url": "", "pollIntervalMinutes": 15, "enabled": false}');

INSERT INTO `key_encryption_keys` (`company_id`, `kek_version`, `provider`, `is_active`) VALUES
(1, 'kek-local-dev-1', 'env', 1);

INSERT INTO `system_settings` (`setting_key`, `company_id`, `setting_value`, `description`) VALUES
('watermark_downloads', 1, 'true', 'Watermark every download with user and timestamp'),
('redact_bank_numbers', 1, 'true', 'Mask bank account numbers for non-Finance roles'),
('bulk_export_limit', 1, '500', 'Block bulk export above this many records without override'),
('confidential_reason_required', 1, 'true', 'Confidential records require a stated reason to open'),
('active_storage_provider', 1, 'local', 'Default cloud storage provider for new uploads'),
('backup_schedule_enabled', 1, 'false', 'Run an automatic nightly database backup'),
('backup_schedule_hour', 1, '2', 'Hour of day (0-23, server local time) the automatic nightly backup runs'),
('storage_capacity_bytes', 1, '107374182400', 'Total provisioned storage capacity in bytes, shown on the Dashboard (default 100 GB)'),
('audit_retention_days', 1, '0', 'How many days audit entries are kept (0 = forever, otherwise at least 90). Older entries are deleted daily.'),
('audit_chain_anchor_hash', 1, NULL, 'Hash of the last audit entry removed by retention — where hash-chain verification starts. Managed automatically.'),
('storage_capacity_bytes_local', 1, '0', 'Capacity in bytes of the Local disk storage location, shown on the Dashboard (0 = use the disk''s own size)'),
('storage_capacity_bytes_aws_s3', 1, '0', 'Provisioned capacity in bytes of the AWS S3 storage location, shown on the Dashboard (0 = not set)'),
('storage_capacity_bytes_azure_blob', 1, '0', 'Provisioned capacity in bytes of the Azure Blob storage location, shown on the Dashboard (0 = not set)'),
('storage_capacity_bytes_gcp_storage', 1, '0', 'Provisioned capacity in bytes of the Google Cloud Storage location, shown on the Dashboard (0 = not set)'),
('license_key', 1, NULL, 'The license key this deployment was activated with — verified live against Docsecure''s licensing platform on every check'),
('embed_approval_signatures', 1, 'false', 'When a signature-required approval step is approved, stamp the signature directly onto the document (as a new version), not just the approval record'),
('ocr_engine', 1, 'builtin', 'Default OCR engine: builtin (Tesseract on the server) or naps2 (NAPS2 OCR at scan time, and on the server when NAPS2 is installed there)'),
('ocr_language', 1, 'eng', 'OCR language code(s), e.g. eng or eng+por'),
('scan_bridge_url', 1, 'http://127.0.0.1:7820', 'Address of the NAPS2 scan bridge on each scanning PC (see /local-agent)');

-- Role x module permission matrix. `module` = dashboard, repository, capture,
-- search, versions, viewer, permissions, security, users, departments,
-- settings, backup, workflow, integrations, reports, audit, retention, approvals.
-- `backup` is listed here for visibility in the Permissions Matrix UI only —
-- the backup/restore routes themselves stay hard-gated to System
-- Administrator regardless of this table, given the blast radius.
INSERT INTO `role_module_permissions` (`company_id`, `role_id`, `module`, `can_view`, `can_edit`) VALUES
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Officer'), 'approvals', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Officer'), 'capture', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Officer'), 'repository', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Officer'), 'versions', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Officer'), 'viewer', 1, 1),

(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Approving Manager'), 'approvals', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Approving Manager'), 'reports', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Approving Manager'), 'repository', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Approving Manager'), 'viewer', 1, 0),

(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Finance Officer'), 'approvals', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Finance Officer'), 'reports', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Finance Officer'), 'repository', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Finance Officer'), 'viewer', 1, 0),

(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'audit', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'permissions', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'reports', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'repository', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'retention', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'versions', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'viewer', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'workflow', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'users', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'departments', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'settings', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Records Manager'), 'indexing', 1, 1),

(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Internal Auditor'), 'audit', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Internal Auditor'), 'reports', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Internal Auditor'), 'repository', 1, 0),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'Internal Auditor'), 'viewer', 1, 0),

(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'approvals', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'audit', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'capture', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'integrations', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'permissions', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'reports', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'repository', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'retention', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'versions', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'viewer', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'workflow', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'users', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'departments', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'settings', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'backup', 1, 1),
(1, (SELECT id FROM roles WHERE company_id = 1 AND name = 'System Administrator'), 'indexing', 1, 1);


-- Company indexes (every query is scoped by company).
ALTER TABLE `access_requests` ADD INDEX `ix_access_requests_company` (`company_id`);
ALTER TABLE `backups` ADD INDEX `ix_backups_company` (`company_id`);
ALTER TABLE `capture_batch_items` ADD INDEX `ix_capture_batch_items_company` (`company_id`);
ALTER TABLE `document_acl` ADD INDEX `ix_document_acl_company` (`company_id`);
ALTER TABLE `document_custom_fields` ADD INDEX `ix_document_custom_fields_company` (`company_id`);
ALTER TABLE `document_encryption_keys` ADD INDEX `ix_document_encryption_keys_company` (`company_id`);
ALTER TABLE `document_storage_objects` ADD INDEX `ix_document_storage_objects_company` (`company_id`);
ALTER TABLE `document_versions` ADD INDEX `ix_document_versions_company` (`company_id`);
ALTER TABLE `document_workflow_instances` ADD INDEX `ix_document_workflow_instances_company` (`company_id`);
ALTER TABLE `group_members` ADD INDEX `ix_group_members_company` (`company_id`);
ALTER TABLE `key_encryption_keys` ADD INDEX `ix_key_encryption_keys_company` (`company_id`);
ALTER TABLE `notifications` ADD INDEX `ix_notifications_company` (`company_id`);
ALTER TABLE `otp_codes` ADD INDEX `ix_otp_codes_company` (`company_id`);
ALTER TABLE `role_module_permissions` ADD INDEX `ix_role_module_permissions_company` (`company_id`);
ALTER TABLE `user_mfa_methods` ADD INDEX `ix_user_mfa_methods_company` (`company_id`);
ALTER TABLE `user_preferences` ADD INDEX `ix_user_preferences_company` (`company_id`);
ALTER TABLE `workflow_approvals` ADD INDEX `ix_workflow_approvals_company` (`company_id`);
ALTER TABLE `workflow_steps` ADD INDEX `ix_workflow_steps_company` (`company_id`);
ALTER TABLE `workflows` ADD INDEX `ix_workflows_company` (`company_id`);

SET FOREIGN_KEY_CHECKS = 1;
