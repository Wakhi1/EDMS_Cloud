-- =====================================================================
-- MTN EDMS 1.4.0 — database update for an existing (1.3.x) deployment
-- Generated 2026-12-12 for https://mtn.edms.docsecuresd.com
-- ---------------------------------------------------------------------
-- Run ONCE on the live database BEFORE starting the 1.4.0 API. It only
-- adds: no table is dropped, no existing row is changed except
--   * Clients "configure" permission for System Administrator and
--     Records Manager (to manage checklist types, client types and
--     identifiers), and
--   * document_acl.principal_type also accepting department.
-- Safe to run more than once (MariaDB 10.3+). Takes seconds.
--
-- What it adds:
--   1. (1.3.2) Repository / workflow indexes — skipped if already there.
--   2. Client document checklists: checklist_types, checklist_type_items,
--      client_checklists, client_checklist_files.
--   3. Access, OCR, uploads: department grants; ocr_jobs (background OCR
--      with progress); upload_sessions (resumable chunked uploads);
--      settings ocr_on_upload, ocr_manual_enabled, upload_max_mb.
--   4. Client types & identifiers (fraud checks): client_types,
--      client_identifier_types, client_type_identifiers,
--      client_identifiers, crm_clients.client_type_id; setting
--      checklist_auto_rename (off).
--      Default types (Individual, Company, Church, Agent, ...) and
--      identifiers (National ID, Passport, Tax ID, ...) are created by
--      the API the first time Clients is opened.
--
-- cPanel → phpMyAdmin → select the EDMS database → SQL tab → paste this
-- file → Go.   Or:  mysql -u <user> -p <database> < 2026-12-12_release_1.4.0.sql
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. Repository / workflow indexes (from 1.3.2)
-- ---------------------------------------------------------------------

-- Latest top-level workflow run per record (MAX(id) WHERE document_id = ? AND parent_instance_id IS NULL)
ALTER TABLE `document_workflow_instances`
  ADD INDEX IF NOT EXISTS `ix_dwi_document_parent` (`document_id`, `parent_instance_id`, `id`),
  ADD INDEX IF NOT EXISTS `ix_dwi_document_status` (`document_id`, `status`);

-- "Waiting on": pending approvals of a run
ALTER TABLE `workflow_approvals`
  ADD INDEX IF NOT EXISTS `ix_appr_instance_decision` (`instance_id`, `decision`);

-- Repository filters: created-date range and classification within a company
ALTER TABLE `documents`
  ADD INDEX IF NOT EXISTS `ix_documents_company_created` (`company_id`, `created_at`),
  ADD INDEX IF NOT EXISTS `ix_documents_company_classification` (`company_id`, `classification`);

-- ---------------------------------------------------------------------
-- 2. Client document checklists
-- ---------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `checklist_types` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `name` varchar(150) NOT NULL,
  `description` varchar(500) DEFAULT NULL,
  -- Where uploads are filed: the repository document type (record index
  -- pool) and folder. An item may override the document type.
  `document_type_id` int(10) UNSIGNED DEFAULT NULL,
  `folder_id` int(10) UNSIGNED DEFAULT NULL,
  -- Standard file name for uploads. Tokens: {client_name} {client_code}
  -- {document_type} {checklist_type} {item_no} {date} {record_no}
  `naming_pattern` varchar(255) NOT NULL DEFAULT '{client_name}_{client_code}_{document_type}',
  -- Replace characters Windows/macOS refuse in file names (/ \ : * ? " < > |)
  `sanitize_names` tinyint(1) NOT NULL DEFAULT 1,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checklist_type_name` (`company_id`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `checklist_type_items` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `checklist_type_id` int(10) UNSIGNED NOT NULL,
  `label` varchar(190) NOT NULL,
  `description` varchar(500) DEFAULT NULL,
  `is_mandatory` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `document_type_id` int(10) UNSIGNED DEFAULT NULL,
  -- Set instead of deleting an item that already has uploads, so those
  -- clients keep their file; retired items no longer count.
  `retired_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_checklist_items_type` (`checklist_type_id`, `sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `client_checklists` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `client_id` int(10) UNSIGNED NOT NULL,
  `checklist_type_id` int(10) UNSIGNED NOT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_checklist` (`client_id`, `checklist_type_id`),
  KEY `ix_client_checklists_company` (`company_id`),
  KEY `ix_client_checklists_type` (`checklist_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `client_checklist_files` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `client_checklist_id` int(10) UNSIGNED NOT NULL,
  `item_id` int(10) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `original_filename` varchar(255) NOT NULL,
  `stored_filename` varchar(255) NOT NULL,
  `uploaded_by` int(10) UNSIGNED DEFAULT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checklist_file_item` (`client_checklist_id`, `item_id`),
  KEY `ix_checklist_files_document` (`document_id`),
  KEY `ix_checklist_files_item` (`item_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Managing checklist types is the Clients module's "configure" action;
-- System Administrators and Records Managers get it on existing installs.
UPDATE `role_module_permissions` p
  JOIN `roles` r ON r.id = p.role_id
   SET p.can_configure = 1
 WHERE p.module = 'clients' AND r.name IN ('System Administrator', 'Records Manager');

-- ---------------------------------------------------------------------
-- 3. Department grants, background OCR, resumable uploads
-- ---------------------------------------------------------------------

ALTER TABLE `document_acl`
  MODIFY `principal_type` enum('user','group','department') NOT NULL;

CREATE TABLE IF NOT EXISTS `ocr_jobs` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `version_id` int(10) UNSIGNED NOT NULL,
  `status` enum('queued','running','done','failed','cancelled') NOT NULL DEFAULT 'queued',
  `source` enum('upload','manual') NOT NULL DEFAULT 'manual',
  `force_ocr` tinyint(1) NOT NULL DEFAULT 0,
  `pages_total` int(10) UNSIGNED DEFAULT NULL,
  `pages_done` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `progress` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `chars_found` int(10) UNSIGNED DEFAULT NULL,
  `error` varchar(500) DEFAULT NULL,
  `requested_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `started_at` datetime DEFAULT NULL,
  `finished_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_ocr_jobs_status` (`status`, `id`),
  KEY `ix_ocr_jobs_document` (`document_id`, `id`),
  KEY `ix_ocr_jobs_company` (`company_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `upload_sessions` (
  `id` char(32) NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `file_name` varchar(255) NOT NULL,
  `mime_type` varchar(150) NOT NULL,
  `size_bytes` bigint(20) UNSIGNED NOT NULL,
  `chunk_size` int(10) UNSIGNED NOT NULL,
  `total_chunks` int(10) UNSIGNED NOT NULL,
  `sha256` char(64) DEFAULT NULL,
  `status` enum('open','complete','consumed') NOT NULL DEFAULT 'open',
  `document_id` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `expires_at` datetime NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_upload_sessions_user` (`user_id`, `status`),
  KEY `ix_upload_sessions_expires` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

INSERT IGNORE INTO `system_settings` (`setting_key`, `company_id`, `setting_value`, `description`) VALUES
  ('ocr_on_upload', 1, 'true', 'Run OCR automatically on uploaded scans and images (in the background, after the record is registered)'),
  ('ocr_manual_enabled', 1, 'true', 'Allow users to run OCR on records that are already in the repository (Repository → select → Run OCR)'),
  ('upload_max_mb', 1, '500', 'Largest file, in MB, that can be uploaded in the app (uploaded in resumable chunks)');

-- ---------------------------------------------------------------------
-- 4. Client types & identifiers, checklist auto-rename setting
-- ---------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `client_types` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `category` enum('individual','organisation') NOT NULL DEFAULT 'organisation',
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_types_name` (`company_id`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `client_identifier_types` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `applies_to` enum('individual','organisation','both') NOT NULL DEFAULT 'both',
  `kind` enum('text','phone','email') NOT NULL DEFAULT 'text',
  `uniqueness` enum('block','warn','none') NOT NULL DEFAULT 'warn',
  `pattern` varchar(255) DEFAULT NULL,
  `hint` varchar(190) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_identifier_types_name` (`company_id`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `client_type_identifiers` (
  `client_type_id` int(10) UNSIGNED NOT NULL,
  `identifier_type_id` int(10) UNSIGNED NOT NULL,
  `is_required` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`client_type_id`, `identifier_type_id`),
  KEY `ix_cti_identifier` (`identifier_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `client_identifiers` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `company_id` int(10) UNSIGNED NOT NULL,
  `client_id` int(10) UNSIGNED NOT NULL,
  `identifier_type_id` int(10) UNSIGNED NOT NULL,
  `value` varchar(190) NOT NULL,
  `normalized` varchar(190) NOT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_identifier` (`client_id`, `identifier_type_id`),
  KEY `ix_client_identifier_lookup` (`company_id`, `identifier_type_id`, `normalized`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

ALTER TABLE `crm_clients`
  ADD COLUMN IF NOT EXISTS `client_type_id` int(10) UNSIGNED DEFAULT NULL AFTER `client_type`,
  ADD KEY IF NOT EXISTS `ix_crm_client_type` (`client_type_id`);

INSERT IGNORE INTO `system_settings` (`setting_key`, `company_id`, `setting_value`, `description`) VALUES
  ('checklist_auto_rename', 1, 'false', 'Rename files filed under a client checklist item using the checklist type''s naming pattern (off: files keep their own name unless the user types one)');

-- Done. Next: deploy the 1.4.0 API and restart it.
