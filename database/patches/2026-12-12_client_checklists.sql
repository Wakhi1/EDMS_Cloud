-- =====================================================================
-- Patch 2026-12-12: Dynamic document checklists for clients.
--
--   checklist_types         a business / checklist type an admin defines
--                           (Company, Sole Trader, Stokvel, Trust, ...)
--   checklist_type_items    the documents that type asks for, in order,
--                           each Mandatory or Optional
--   client_checklists       one checklist of a type opened for a client
--   client_checklist_files  the record uploaded against one item of one
--                           client checklist (the file itself is a normal
--                           repository record in `documents`)
--
-- An item is "Available" when it has a file row whose record is still live
-- (not archived / disposed). That is worked out when read, so archiving a
-- record from the Repository also turns its checklist item back to Missing.
--
-- Idempotent (MariaDB 10.3+): CREATE TABLE IF NOT EXISTS / INSERT IGNORE,
-- safe to run more than once. The same block is appended to
-- database/mtn_edms.sql.
--
--   mysql -u <user> -p <database> < database/patches/2026-12-12_client_checklists.sql
--   (or: node backend/scripts/migrate-client-checklists.js)
-- =====================================================================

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
