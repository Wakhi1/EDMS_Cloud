-- =====================================================================
-- Patch 2026-12-12 (c): client types and identifiers (fraud tracking).
--
--   * client_types: what kind of client (Individual, Company, Church,
--     Agent, ...) — admin-defined per company, each either an individual
--     or an organisation. crm_clients.client_type_id points at one;
--     crm_clients.client_type keeps the individual/organisation category.
--   * client_identifier_types: the identifiers captured for clients
--     (National ID, Passport, Tax ID, Registration no., Phone, ...), each
--     with what happens when another client already has the same value:
--     block (refuse — e.g. a National ID), warn (save, flag) or none.
--   * client_type_identifiers: which identifiers each client type asks
--     for, and which are required.
--   * client_identifiers: the values, stored with a normalised copy
--     (upper case, no spaces/punctuation) so "12-345 678" and "12345678"
--     are recognised as the same.
--   * Setting checklist_auto_rename (off): checklist files keep their own
--     name unless this is turned on.
--
-- Defaults (types and identifiers) are created for each company the first
-- time Clients is opened. Idempotent (MariaDB 10.3+). The same block is
-- appended to database/mtn_edms.sql.
--
--   node backend/scripts/migrate-client-types.js
-- =====================================================================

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
