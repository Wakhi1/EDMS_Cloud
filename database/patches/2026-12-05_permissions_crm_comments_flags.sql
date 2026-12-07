-- =====================================================================
-- Patch 2026-12-05: granular access, role scopes, module actions,
-- per-company feature flags, CRM clients, document comments.
--
-- Idempotent (MariaDB 10.3+): every statement uses IF NOT EXISTS /
-- INSERT IGNORE / guarded UPDATEs, so it is safe to run more than once and
-- safe to run against a database that already has some of it. The same
-- block is appended to database/mtn_edms.sql, so importing that file gives
-- the complete schema in one go.
--
--   mysql -u <user> -p <database> < database/patches/2026-12-05_permissions_crm_comments_flags.sql
--   (or: node backend/scripts/migrate-permissions-crm-comments.js)
-- =====================================================================

-- ── Granular folder/document access ─────────────────────────────────
-- `capabilities` lists exactly what a grant allows (comma separated):
--   view, preview, download, print, comment, edit, upload_version, move,
--   delete, share, approve, manage_access
-- NULL keeps the old behaviour: the abilities implied by permission_level.
ALTER TABLE `document_acl`
  MODIFY `permission_level` enum('view','comment','edit','approve','full_control','custom') NOT NULL,
  ADD COLUMN IF NOT EXISTS `capabilities` varchar(255) DEFAULT NULL AFTER `permission_level`;

-- ── Role scopes ──────────────────────────────────────────────────────
-- data_scope: which records the role sees (own = owned/created by the
-- user, department = the user's department plus their own, company = all).
-- config_scope: how far the role may configure (none, own_department,
-- company). System Administrator is always company/company in code.
ALTER TABLE `roles`
  ADD COLUMN IF NOT EXISTS `data_scope` enum('own','department','company') NOT NULL DEFAULT 'company' AFTER `is_system_role`,
  ADD COLUMN IF NOT EXISTS `config_scope` enum('none','own_department','company') NOT NULL DEFAULT 'none' AFTER `data_scope`;

UPDATE `roles` SET `config_scope` = 'company' WHERE `name` = 'System Administrator';
UPDATE `roles` SET `config_scope` = 'own_department' WHERE `name` = 'Records Manager' AND `config_scope` = 'none';

-- ── Module actions per role ──────────────────────────────────────────
ALTER TABLE `role_module_permissions`
  ADD COLUMN IF NOT EXISTS `can_create` tinyint(1) NOT NULL DEFAULT 0 AFTER `can_edit`,
  ADD COLUMN IF NOT EXISTS `can_delete` tinyint(1) NOT NULL DEFAULT 0 AFTER `can_create`,
  ADD COLUMN IF NOT EXISTS `can_export` tinyint(1) NOT NULL DEFAULT 0 AFTER `can_delete`,
  ADD COLUMN IF NOT EXISTS `can_configure` tinyint(1) NOT NULL DEFAULT 0 AFTER `can_export`,
  ADD COLUMN IF NOT EXISTS `actions_migrated` tinyint(1) NOT NULL DEFAULT 0 AFTER `can_configure`;

-- Existing rows: edit used to mean "may change anything in the module",
-- view implied download/export. Done once per row (actions_migrated).
-- Deleting Capture & Scan entries is new and starts admin-only.
UPDATE `role_module_permissions`
   SET `can_create` = `can_edit`,
       `can_delete` = IF(`module` = 'capture', `can_edit` AND `role_id` IN (SELECT `id` FROM `roles` WHERE `name` = 'System Administrator'), `can_edit`),
       `can_export` = `can_view`,
       `can_configure` = `can_edit`, `actions_migrated` = 1
 WHERE `actions_migrated` = 0;

-- New modules for every company's built-in roles.
INSERT IGNORE INTO `role_module_permissions`
  (`company_id`, `role_id`, `module`, `can_view`, `can_edit`, `can_create`, `can_delete`, `can_export`, `can_configure`, `actions_migrated`)
SELECT r.company_id, r.id, m.module,
       1,
       r.name IN ('System Administrator', 'Records Manager', 'Records Officer'),
       r.name IN ('System Administrator', 'Records Manager', 'Records Officer'),
       r.name IN ('System Administrator', 'Records Manager'),
       1,
       r.name = 'System Administrator',
       1
  FROM `roles` r
  JOIN (SELECT 'clients' AS module UNION ALL SELECT 'comments') m
 WHERE r.name IN ('System Administrator', 'Records Manager', 'Records Officer', 'Approving Manager', 'Finance Officer', 'Internal Auditor');

-- Users and departments are one "People" module in the app; roles that
-- could open either keep exactly what they had.
INSERT IGNORE INTO `role_module_permissions`
  (`company_id`, `role_id`, `module`, `can_view`, `can_edit`, `can_create`, `can_delete`, `can_export`, `can_configure`, `actions_migrated`)
SELECT company_id, role_id, 'people', MAX(can_view), MAX(can_edit), MAX(can_create), MAX(can_delete), MAX(can_export), MAX(can_configure), 1
  FROM `role_module_permissions`
 WHERE `module` IN ('users', 'departments')
 GROUP BY company_id, role_id;

-- ── Feature flags (per company) ──────────────────────────────────────
-- A row with enabled = 0 turns a module off for that company only; no row
-- means on. Core modules (repository, viewer, settings, people) can't be
-- turned off (enforced in code).
CREATE TABLE IF NOT EXISTS `company_feature_flags` (
  `company_id` int(10) UNSIGNED NOT NULL,
  `module` varchar(60) NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 1,
  `updated_by` int(10) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`company_id`, `module`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- ── CRM clients ──────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `crm_clients` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `client_code` varchar(40) DEFAULT NULL,
  `name` varchar(190) NOT NULL,
  `client_type` enum('organisation','individual') NOT NULL DEFAULT 'organisation',
  `contact_person` varchar(150) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `phone` varchar(40) DEFAULT NULL,
  `address` varchar(255) DEFAULT NULL,
  `industry` varchar(120) DEFAULT NULL,
  `status` enum('active','prospect','inactive') NOT NULL DEFAULT 'active',
  `department_id` int(10) UNSIGNED DEFAULT NULL,
  `account_manager_id` int(10) UNSIGNED DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_crm_client_code` (`company_id`, `client_code`),
  KEY `ix_crm_client_company_name` (`company_id`, `name`),
  KEY `ix_crm_client_department` (`department_id`),
  KEY `ix_crm_client_manager` (`account_manager_id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

ALTER TABLE `documents`
  ADD COLUMN IF NOT EXISTS `client_id` int(10) UNSIGNED DEFAULT NULL AFTER `department_id`,
  ADD KEY IF NOT EXISTS `ix_documents_client` (`client_id`),
  ADD KEY IF NOT EXISTS `ix_documents_owner` (`owner_id`),
  ADD KEY IF NOT EXISTS `ix_documents_retention_class` (`company_id`, `retention_class_id`);

-- ── Document comments ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `document_comments` (
  `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `parent_id` bigint(20) UNSIGNED DEFAULT NULL,
  `body` text NOT NULL,
  `kind` enum('comment','approval','rejection') NOT NULL DEFAULT 'comment',
  `workflow_instance_id` bigint(20) UNSIGNED DEFAULT NULL,
  `workflow_step_id` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `edited_at` datetime DEFAULT NULL,
  `deleted_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_doc_comments_document` (`document_id`, `created_at`),
  KEY `ix_doc_comments_company` (`company_id`),
  KEY `ix_doc_comments_instance` (`workflow_instance_id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- ── UI preferences (already present in newer dumps) ──────────────────
ALTER TABLE `user_preferences`
  ADD COLUMN IF NOT EXISTS `ui_config` mediumtext DEFAULT NULL AFTER `density`;

-- ── Signed license files (offline verification, check-ins) ───────────
--
-- Table structure for table `license_state`
-- The installed signed license and its check-in / clock history,
-- encrypted with a key derived from MASTER_KEK_BASE64 (one row, id = 1).
--

CREATE TABLE IF NOT EXISTS `license_state` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `payload` mediumtext NOT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

