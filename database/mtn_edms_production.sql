-- =====================================================================
-- MTN EDMS 1.5.0 — production database (clean install)
-- Generated 2026-12-12 for https://mtn.edms.docsecuresd.com
-- ---------------------------------------------------------------------
-- Full current structure (58 tables, incl. license_state, CRM, client
-- checklists, client types & identifiers, client type → checklist
-- links, approval overrides, OCR jobs, upload sessions),
-- the roles/permissions/settings the system needs, one generic
-- document type and ONE user: admin@test.com (System
-- Administrator). No records, folders, departments or demo data.
--
-- For a NEW, EMPTY database only. To upgrade MTN's existing database,
-- run patches/2026-12-12_release_1.4.0.sql (if still on 1.3.x) and
-- then patches/2026-12-12_release_1.5.0.sql instead.
--
-- cPanel: MySQL Databases → create the database + user; phpMyAdmin →
-- select the database → Import this file.
--
-- First start: the web app opens on "Activate this deployment".
-- Choose INSTALL LICENSE FILE and pick the .lic/.json/.txt from
-- Docsecure (works offline — Docsecure's public key is built into the
-- API), or enter the license key. Then sign in as admin@test.com
-- (password in mtn_edms_production.ADMIN-PASSWORD.txt), set up MFA and
-- change the password.
-- =====================================================================


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `access_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `access_requests` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `target_type` enum('folder','document') NOT NULL,
  `target_id` int(10) unsigned NOT NULL,
  `requested_level` enum('view','comment','edit','approve','full_control') NOT NULL DEFAULT 'view',
  `reason` varchar(500) DEFAULT NULL,
  `requester_id` int(10) unsigned NOT NULL,
  `status` enum('pending','approved','denied') NOT NULL DEFAULT 'pending',
  `decided_by` int(10) unsigned DEFAULT NULL,
  `decided_at` datetime DEFAULT NULL,
  `decision_note` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_accreq_requester` (`requester_id`),
  KEY `fk_accreq_decider` (`decided_by`),
  KEY `ix_accreq_target` (`target_type`,`target_id`),
  KEY `ix_accreq_status` (`status`),
  KEY `ix_access_requests_company` (`company_id`),
  CONSTRAINT `fk_accreq_decider` FOREIGN KEY (`decided_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_accreq_requester` FOREIGN KEY (`requester_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `access_requests` WRITE;
/*!40000 ALTER TABLE `access_requests` DISABLE KEYS */;
/*!40000 ALTER TABLE `access_requests` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `api_keys`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `api_keys` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(150) NOT NULL,
  `key_prefix` varchar(12) NOT NULL,
  `key_hash` char(64) NOT NULL,
  `scope` varchar(50) NOT NULL DEFAULT 'capture_upload',
  `default_folder_id` int(10) unsigned DEFAULT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `last_used_at` datetime DEFAULT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_api_key_hash` (`key_hash`),
  KEY `fk_apikey_creator` (`created_by`),
  KEY `fk_apikey_folder` (`default_folder_id`),
  KEY `ix_apikey_company` (`company_id`),
  CONSTRAINT `fk_apikey_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_apikey_folder` FOREIGN KEY (`default_folder_id`) REFERENCES `folders` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `api_keys` WRITE;
/*!40000 ALTER TABLE `api_keys` DISABLE KEYS */;
/*!40000 ALTER TABLE `api_keys` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `audit_log` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned DEFAULT NULL,
  `user_id` int(10) unsigned DEFAULT NULL,
  `action` enum('View','Edit','Approve','Capture','Download','Permission','Login','Login failed','Integration','Declare record','Disposal','Create','Delete','MFA','Logout','Backup','Restore') NOT NULL,
  `record_type` varchar(60) DEFAULT NULL,
  `record_id` varchar(60) DEFAULT NULL,
  `detail` varchar(500) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `prev_hash` char(64) DEFAULT NULL,
  `entry_hash` char(64) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_audit_user` (`user_id`),
  KEY `ix_audit_company` (`company_id`),
  KEY `ix_audit_created` (`created_at`),
  KEY `ix_audit_record` (`record_type`,`record_id`),
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `audit_log` WRITE;
/*!40000 ALTER TABLE `audit_log` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_log` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `backups`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `backups` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned DEFAULT NULL,
  `file_key` varchar(255) NOT NULL,
  `size_bytes` bigint(20) unsigned DEFAULT NULL,
  `storage_provider` varchar(30) NOT NULL,
  `status` enum('running','completed','failed') NOT NULL DEFAULT 'running',
  `error_message` varchar(500) DEFAULT NULL,
  `wrapped_dek` varbinary(255) DEFAULT NULL,
  `dek_iv` varbinary(32) DEFAULT NULL,
  `dek_auth_tag` varbinary(32) DEFAULT NULL,
  `file_iv` varbinary(32) DEFAULT NULL,
  `file_auth_tag` varbinary(32) DEFAULT NULL,
  `checksum_sha256` char(64) DEFAULT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_backup_creator` (`created_by`),
  KEY `ix_backups_company` (`company_id`),
  CONSTRAINT `fk_backup_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `backups` WRITE;
/*!40000 ALTER TABLE `backups` DISABLE KEYS */;
/*!40000 ALTER TABLE `backups` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `capture_batch_items`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `capture_batch_items` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `batch_id` int(10) unsigned NOT NULL,
  `source_file_name` varchar(255) NOT NULL,
  `status` enum('succeeded','failed','duplicate') NOT NULL,
  `document_id` int(10) unsigned DEFAULT NULL,
  `error_message` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_batch_item_document` (`document_id`),
  KEY `ix_batch_item_batch` (`batch_id`),
  KEY `ix_capture_batch_items_company` (`company_id`),
  CONSTRAINT `fk_batch_item_batch` FOREIGN KEY (`batch_id`) REFERENCES `capture_batches` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_batch_item_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `capture_batch_items` WRITE;
/*!40000 ALTER TABLE `capture_batch_items` DISABLE KEYS */;
/*!40000 ALTER TABLE `capture_batch_items` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `capture_batches`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `capture_batches` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `batch_no` varchar(40) NOT NULL,
  `source` enum('network_scanner','watched_folder','email_intake','device_upload','manual_upload','ftp') NOT NULL,
  `status` enum('running','completed','completed_with_errors','failed') NOT NULL DEFAULT 'completed',
  `pages` int(10) unsigned NOT NULL DEFAULT 0,
  `documents` int(10) unsigned NOT NULL DEFAULT 0,
  `success_rate` decimal(5,2) NOT NULL DEFAULT 0.00,
  `started_at` datetime DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_batch_company_no` (`company_id`,`batch_no`),
  KEY `fk_batch_creator` (`created_by`),
  CONSTRAINT `fk_batch_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `capture_batches` WRITE;
/*!40000 ALTER TABLE `capture_batches` DISABLE KEYS */;
/*!40000 ALTER TABLE `capture_batches` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `checklist_type_items`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `checklist_type_items` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `checklist_type_id` int(10) unsigned NOT NULL,
  `label` varchar(190) NOT NULL,
  `description` varchar(500) DEFAULT NULL,
  `is_mandatory` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `document_type_id` int(10) unsigned DEFAULT NULL,
  `retired_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_checklist_items_type` (`checklist_type_id`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `checklist_type_items` WRITE;
/*!40000 ALTER TABLE `checklist_type_items` DISABLE KEYS */;
/*!40000 ALTER TABLE `checklist_type_items` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `checklist_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `checklist_types` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(150) NOT NULL,
  `description` varchar(500) DEFAULT NULL,
  `document_type_id` int(10) unsigned DEFAULT NULL,
  `folder_id` int(10) unsigned DEFAULT NULL,
  `naming_pattern` varchar(255) NOT NULL DEFAULT '{client_name}_{client_code}_{document_type}',
  `sanitize_names` tinyint(1) NOT NULL DEFAULT 1,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checklist_type_name` (`company_id`,`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `checklist_types` WRITE;
/*!40000 ALTER TABLE `checklist_types` DISABLE KEYS */;
/*!40000 ALTER TABLE `checklist_types` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_checklist_files`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_checklist_files` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `client_checklist_id` int(10) unsigned NOT NULL,
  `item_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `original_filename` varchar(255) NOT NULL,
  `stored_filename` varchar(255) NOT NULL,
  `uploaded_by` int(10) unsigned DEFAULT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checklist_file_item` (`client_checklist_id`,`item_id`),
  KEY `ix_checklist_files_document` (`document_id`),
  KEY `ix_checklist_files_item` (`item_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_checklist_files` WRITE;
/*!40000 ALTER TABLE `client_checklist_files` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_checklist_files` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_checklists`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_checklists` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `client_id` int(10) unsigned NOT NULL,
  `checklist_type_id` int(10) unsigned NOT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_checklist` (`client_id`,`checklist_type_id`),
  KEY `ix_client_checklists_company` (`company_id`),
  KEY `ix_client_checklists_type` (`checklist_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_checklists` WRITE;
/*!40000 ALTER TABLE `client_checklists` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_checklists` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_identifier_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_identifier_types` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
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
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_identifier_types` WRITE;
/*!40000 ALTER TABLE `client_identifier_types` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_identifier_types` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_identifiers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_identifiers` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `client_id` int(10) unsigned NOT NULL,
  `identifier_type_id` int(10) unsigned NOT NULL,
  `value` varchar(190) NOT NULL,
  `normalized` varchar(190) NOT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_identifier` (`client_id`, `identifier_type_id`),
  KEY `ix_client_identifier_lookup` (`company_id`, `identifier_type_id`, `normalized`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_identifiers` WRITE;
/*!40000 ALTER TABLE `client_identifiers` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_identifiers` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_type_identifiers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_type_identifiers` (
  `client_type_id` int(10) unsigned NOT NULL,
  `identifier_type_id` int(10) unsigned NOT NULL,
  `is_required` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`client_type_id`, `identifier_type_id`),
  KEY `ix_cti_identifier` (`identifier_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_type_identifiers` WRITE;
/*!40000 ALTER TABLE `client_type_identifiers` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_type_identifiers` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `client_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `client_types` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `category` enum('individual','organisation') NOT NULL DEFAULT 'organisation',
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_client_types_name` (`company_id`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `client_type_checklists` (
  `client_type_id` int(10) unsigned NOT NULL,
  `checklist_type_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`client_type_id`,`checklist_type_id`),
  KEY `ix_ctc_checklist` (`checklist_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `client_types` WRITE;
/*!40000 ALTER TABLE `client_types` DISABLE KEYS */;
/*!40000 ALTER TABLE `client_types` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `company_feature_flags`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_feature_flags` (
  `company_id` int(10) unsigned NOT NULL,
  `module` varchar(60) NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 1,
  `updated_by` int(10) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`company_id`,`module`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `company_feature_flags` WRITE;
/*!40000 ALTER TABLE `company_feature_flags` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_feature_flags` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `crm_clients`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `crm_clients` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `client_code` varchar(40) DEFAULT NULL,
  `name` varchar(190) NOT NULL,
  `client_type` enum('organisation','individual') NOT NULL DEFAULT 'organisation',
  `client_type_id` int(10) unsigned DEFAULT NULL,
  `contact_person` varchar(150) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `phone` varchar(40) DEFAULT NULL,
  `address` varchar(255) DEFAULT NULL,
  `industry` varchar(120) DEFAULT NULL,
  `status` enum('active','prospect','inactive') NOT NULL DEFAULT 'active',
  `department_id` int(10) unsigned DEFAULT NULL,
  `account_manager_id` int(10) unsigned DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_crm_client_code` (`company_id`,`client_code`),
  KEY `ix_crm_client_company_name` (`company_id`,`name`),
  KEY `ix_crm_client_department` (`department_id`),
  KEY `ix_crm_client_manager` (`account_manager_id`),
  KEY `ix_crm_client_type` (`client_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `crm_clients` WRITE;
/*!40000 ALTER TABLE `crm_clients` DISABLE KEYS */;
/*!40000 ALTER TABLE `crm_clients` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `departments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `departments` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_department_company_name` (`company_id`,`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `departments` WRITE;
/*!40000 ALTER TABLE `departments` DISABLE KEYS */;
/*!40000 ALTER TABLE `departments` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_acl`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_acl` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `target_type` enum('folder','document') NOT NULL,
  `target_id` int(10) unsigned NOT NULL,
  `principal_type` enum('user','group','department') NOT NULL,
  `principal_id` int(10) unsigned NOT NULL,
  `permission_level` enum('view','comment','edit','approve','full_control','custom') NOT NULL,
  `capabilities` varchar(255) DEFAULT NULL,
  `granted_by` int(10) unsigned NOT NULL,
  `granted_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_acl_grantor` (`granted_by`),
  KEY `ix_acl_target` (`target_type`,`target_id`),
  KEY `ix_acl_principal` (`principal_type`,`principal_id`),
  KEY `ix_document_acl_company` (`company_id`),
  CONSTRAINT `fk_acl_grantor` FOREIGN KEY (`granted_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_acl` WRITE;
/*!40000 ALTER TABLE `document_acl` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_acl` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_comments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_comments` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `parent_id` bigint(20) unsigned DEFAULT NULL,
  `body` text NOT NULL,
  `kind` enum('comment','approval','rejection') NOT NULL DEFAULT 'comment',
  `workflow_instance_id` bigint(20) unsigned DEFAULT NULL,
  `workflow_step_id` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `edited_at` datetime DEFAULT NULL,
  `deleted_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_doc_comments_document` (`document_id`,`created_at`),
  KEY `ix_doc_comments_company` (`company_id`),
  KEY `ix_doc_comments_instance` (`workflow_instance_id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_comments` WRITE;
/*!40000 ALTER TABLE `document_comments` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_comments` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_custom_fields`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_custom_fields` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `field_label` varchar(100) NOT NULL,
  `field_value` varchar(500) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_custom_field_document` (`document_id`),
  KEY `ix_document_custom_fields_company` (`company_id`),
  FULLTEXT KEY `ftx_custom_field_value` (`field_value`),
  CONSTRAINT `fk_custom_field_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_custom_fields` WRITE;
/*!40000 ALTER TABLE `document_custom_fields` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_custom_fields` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_encryption_keys`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_encryption_keys` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_version_id` int(10) unsigned NOT NULL,
  `key_encryption_key_id` int(10) unsigned NOT NULL,
  `algorithm` varchar(40) NOT NULL DEFAULT 'aes-256-gcm',
  `wrapped_dek` varbinary(512) NOT NULL,
  `dek_iv` varbinary(32) NOT NULL,
  `dek_auth_tag` varbinary(32) NOT NULL,
  `file_iv` varbinary(32) NOT NULL,
  `file_auth_tag` varbinary(32) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `document_version_id` (`document_version_id`),
  KEY `fk_dek_kek` (`key_encryption_key_id`),
  KEY `ix_document_encryption_keys_company` (`company_id`),
  CONSTRAINT `fk_dek_kek` FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys` (`id`),
  CONSTRAINT `fk_dek_version` FOREIGN KEY (`document_version_id`) REFERENCES `document_versions` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_encryption_keys` WRITE;
/*!40000 ALTER TABLE `document_encryption_keys` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_encryption_keys` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_share_links`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_share_links` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `token` char(43) NOT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `access_count` int(10) unsigned NOT NULL DEFAULT 0,
  `last_accessed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `token` (`token`),
  KEY `fk_share_creator` (`created_by`),
  KEY `ix_share_document` (`document_id`),
  CONSTRAINT `fk_share_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_share_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_share_links` WRITE;
/*!40000 ALTER TABLE `document_share_links` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_share_links` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_storage_objects`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_storage_objects` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `provider` enum('aws_s3','azure_blob','gcp_storage','local') NOT NULL,
  `bucket_or_container` varchar(190) NOT NULL,
  `object_key` varchar(500) NOT NULL,
  `region` varchar(60) DEFAULT NULL,
  `content_type` varchar(120) NOT NULL DEFAULT 'application/octet-stream',
  `size_bytes` bigint(20) unsigned NOT NULL DEFAULT 0,
  `is_encrypted` tinyint(1) NOT NULL DEFAULT 1,
  `checksum_sha256` char(64) NOT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_storage_object` (`provider`,`bucket_or_container`,`object_key`(255)),
  KEY `ix_document_storage_objects_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_storage_objects` WRITE;
/*!40000 ALTER TABLE `document_storage_objects` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_storage_objects` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_types` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `code` varchar(20) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doctype_company_name` (`company_id`,`name`),
  UNIQUE KEY `uq_doctype_company_code` (`company_id`,`code`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_types` WRITE;
/*!40000 ALTER TABLE `document_types` DISABLE KEYS */;
INSERT INTO `document_types` VALUES (1,1,'General / Unclassified','IMP');
/*!40000 ALTER TABLE `document_types` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_versions` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `version_no` int(10) unsigned NOT NULL,
  `file_name` varchar(255) NOT NULL,
  `mime_type` varchar(120) NOT NULL,
  `size_bytes` bigint(20) unsigned NOT NULL,
  `page_count` int(10) unsigned DEFAULT NULL,
  `page_count_estimated` tinyint(1) NOT NULL DEFAULT 0,
  `storage_object_id` bigint(20) unsigned NOT NULL,
  `ocr_text` mediumtext DEFAULT NULL,
  `is_current` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doc_version` (`document_id`,`version_no`),
  KEY `fk_ver_storage` (`storage_object_id`),
  KEY `fk_ver_creator` (`created_by`),
  KEY `ix_document_versions_company` (`company_id`),
  FULLTEXT KEY `ftx_ocr_text` (`ocr_text`),
  CONSTRAINT `fk_ver_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_ver_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ver_storage` FOREIGN KEY (`storage_object_id`) REFERENCES `document_storage_objects` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_versions` WRITE;
/*!40000 ALTER TABLE `document_versions` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_versions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_workflow_instances`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_workflow_instances` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `workflow_id` int(10) unsigned NOT NULL,
  `current_step_id` int(10) unsigned DEFAULT NULL,
  `status` enum('in_progress','approved','rejected','cancelled') NOT NULL DEFAULT 'in_progress',
  `parent_instance_id` bigint(20) unsigned DEFAULT NULL,
  `started_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_dwi_document_parent` (`document_id`,`parent_instance_id`,`id`),
  KEY `ix_dwi_document_status` (`document_id`,`status`),
  KEY `fk_dwi_document` (`document_id`),
  KEY `fk_dwi_workflow` (`workflow_id`),
  KEY `fk_dwi_step` (`current_step_id`),
  KEY `fk_dwi_parent_instance` (`parent_instance_id`),
  KEY `ix_document_workflow_instances_company` (`company_id`),
  CONSTRAINT `fk_dwi_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dwi_parent_instance` FOREIGN KEY (`parent_instance_id`) REFERENCES `document_workflow_instances` (`id`),
  CONSTRAINT `fk_dwi_step` FOREIGN KEY (`current_step_id`) REFERENCES `workflow_steps` (`id`),
  CONSTRAINT `fk_dwi_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_workflow_instances` WRITE;
/*!40000 ALTER TABLE `document_workflow_instances` DISABLE KEYS */;
/*!40000 ALTER TABLE `document_workflow_instances` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `documents`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `documents` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `record_no` varchar(40) NOT NULL,
  `title` varchar(255) NOT NULL,
  `document_type_id` int(10) unsigned NOT NULL,
  `folder_id` int(10) unsigned NOT NULL,
  `department_id` int(10) unsigned DEFAULT NULL,
  `client_id` int(10) unsigned DEFAULT NULL,
  `member_number` varchar(40) DEFAULT NULL,
  `member_name` varchar(150) DEFAULT NULL,
  `classification` enum('public','internal','restricted','confidential') NOT NULL DEFAULT 'internal',
  `watermark_mode` enum('inherit','on','off') NOT NULL DEFAULT 'inherit',
  `status` enum('draft','pending_approval','approved','rejected','declared_final','archived','disposed') NOT NULL DEFAULT 'draft',
  `retention_class_id` int(10) unsigned DEFAULT NULL,
  `retention_start_at` datetime DEFAULT NULL,
  `retention_due_at` datetime DEFAULT NULL,
  `current_version_id` int(10) unsigned DEFAULT NULL,
  `owner_id` int(10) unsigned NOT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_documents_company_created` (`company_id`,`created_at`),
  KEY `ix_documents_company_classification` (`company_id`,`classification`),
  UNIQUE KEY `uq_doc_company_record_no` (`company_id`,`record_no`),
  KEY `fk_doc_type` (`document_type_id`),
  KEY `fk_doc_folder` (`folder_id`),
  KEY `fk_doc_dept` (`department_id`),
  KEY `fk_doc_retention` (`retention_class_id`),
  KEY `fk_doc_creator` (`created_by`),
  KEY `ix_doc_member` (`member_number`),
  KEY `ix_doc_status` (`status`),
  KEY `fk_doc_current_version` (`current_version_id`),
  KEY `ix_documents_client` (`client_id`),
  KEY `ix_documents_owner` (`owner_id`),
  KEY `ix_documents_retention_class` (`company_id`,`retention_class_id`),
  FULLTEXT KEY `ftx_doc_title` (`title`),
  CONSTRAINT `fk_doc_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_doc_current_version` FOREIGN KEY (`current_version_id`) REFERENCES `document_versions` (`id`),
  CONSTRAINT `fk_doc_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_doc_folder` FOREIGN KEY (`folder_id`) REFERENCES `folders` (`id`),
  CONSTRAINT `fk_doc_owner` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_doc_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  CONSTRAINT `fk_doc_type` FOREIGN KEY (`document_type_id`) REFERENCES `document_types` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `documents` WRITE;
/*!40000 ALTER TABLE `documents` DISABLE KEYS */;
/*!40000 ALTER TABLE `documents` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `folders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `folders` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `parent_id` int(10) unsigned DEFAULT NULL,
  `name` varchar(150) NOT NULL,
  `path` varchar(500) NOT NULL,
  `department_id` int(10) unsigned DEFAULT NULL,
  `retention_class_id` int(10) unsigned DEFAULT NULL,
  `storage_provider_id` varchar(30) DEFAULT NULL,
  `storage_prefix` varchar(255) DEFAULT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_folder_path` (`company_id`,`path`),
  KEY `fk_folder_parent` (`parent_id`),
  KEY `fk_folder_dept` (`department_id`),
  KEY `fk_folder_retention` (`retention_class_id`),
  KEY `fk_folder_storage` (`storage_provider_id`),
  KEY `fk_folder_creator` (`created_by`),
  CONSTRAINT `fk_folder_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_folder_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_folder_parent` FOREIGN KEY (`parent_id`) REFERENCES `folders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_folder_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  CONSTRAINT `fk_folder_storage` FOREIGN KEY (`storage_provider_id`) REFERENCES `integrations` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `folders` WRITE;
/*!40000 ALTER TABLE `folders` DISABLE KEYS */;
/*!40000 ALTER TABLE `folders` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `group_members`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `group_members` (
  `company_id` int(10) unsigned NOT NULL,
  `group_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`group_id`,`user_id`),
  KEY `fk_gm_user` (`user_id`),
  KEY `ix_group_members_company` (`company_id`),
  CONSTRAINT `fk_gm_group` FOREIGN KEY (`group_id`) REFERENCES `groups` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_gm_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `group_members` WRITE;
/*!40000 ALTER TABLE `group_members` DISABLE KEYS */;
/*!40000 ALTER TABLE `group_members` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `groups`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `groups` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_group_company_name` (`company_id`,`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `groups` WRITE;
/*!40000 ALTER TABLE `groups` DISABLE KEYS */;
/*!40000 ALTER TABLE `groups` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `integrations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `integrations` (
  `id` varchar(30) NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(150) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `endpoint` varchar(255) DEFAULT NULL,
  `status` enum('connected','disconnected','error') NOT NULL DEFAULT 'disconnected',
  `config_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`config_json`)),
  `last_sync_at` datetime DEFAULT NULL,
  `stats_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`stats_json`)),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_integration_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `integrations` WRITE;
/*!40000 ALTER TABLE `integrations` DISABLE KEYS */;
INSERT INTO `integrations` VALUES ('ad',1,'Active Directory','Single sign-on & group membership',NULL,'disconnected','{\"url\": \"\", \"bindDN\": \"\", \"searchBase\": \"\", \"searchFilter\": \"(&(objectClass=user)(mail={{email}}))\", \"tlsRejectUnauthorized\": true, \"enabled\": false}',NULL,NULL,'2026-12-05 22:50:42'),('aws_s3',1,'AWS S3','Encrypted document store',NULL,'disconnected',NULL,NULL,NULL,'2026-12-05 22:50:42'),('azure_blob',1,'Azure Blob Storage','Encrypted document store',NULL,'disconnected',NULL,NULL,NULL,'2026-12-05 22:50:42'),('email_intake',1,'Email Intake','Polls a mailbox for new messages with attachments - also the landing point for a network scanner\'s \"scan to email\" feature',NULL,'disconnected','{\"host\": \"\", \"port\": 993, \"user\": \"\", \"mailbox\": \"INBOX\", \"pollIntervalMinutes\": 10, \"enabled\": false}',NULL,NULL,'2026-12-05 22:50:42'),('ftp',1,'FTP Intake','Polls a remote FTP/SFTP directory for new documents',NULL,'disconnected','{\"host\": \"\", \"port\": 21, \"user\": \"\", \"path\": \"/\", \"pollIntervalMinutes\": 15, \"enabled\": false}',NULL,NULL,'2026-12-05 22:50:42'),('gcp_storage',1,'Google Cloud Storage','Encrypted document store',NULL,'disconnected',NULL,NULL,NULL,'2026-12-05 22:50:42'),('local',1,'Local disk','Documents stored on this server\'s disk',NULL,'connected',NULL,NULL,NULL,'2026-12-05 22:50:42'),('sms',1,'SMS Gateway','MFA one-time codes and alert delivery',NULL,'disconnected','{\"provider\": \"vonage\", \"from\": \"MTNEDMS\", \"enabled\": false}',NULL,NULL,'2026-12-05 22:50:42'),('smtp',1,'E-mail & notifications','Approval alerts and notifications',NULL,'disconnected',NULL,NULL,NULL,'2026-12-05 22:50:42'),('watched_folder',1,'Watched Folder','Auto-captures files dropped into a local intake directory - also the landing point for a network scanner\'s \"scan to folder\" feature',NULL,'disconnected','{\"path\": \"\", \"pollIntervalSeconds\": 20, \"enabled\": true}',NULL,NULL,'2026-12-05 22:50:42'),('webhook',1,'Outbound Webhook','Pushes document counts and recent activity to an external system',NULL,'disconnected','{\"url\": \"\", \"pollIntervalMinutes\": 15, \"enabled\": false}',NULL,NULL,'2026-12-05 22:50:42');
/*!40000 ALTER TABLE `integrations` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `key_encryption_keys`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `key_encryption_keys` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `kek_version` varchar(40) NOT NULL,
  `provider` enum('env','aws_kms','azure_key_vault','gcp_kms') NOT NULL DEFAULT 'env',
  `kms_key_reference` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `rotated_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `kek_version` (`kek_version`),
  KEY `ix_key_encryption_keys_company` (`company_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `key_encryption_keys` WRITE;
/*!40000 ALTER TABLE `key_encryption_keys` DISABLE KEYS */;
INSERT INTO `key_encryption_keys` VALUES (1,1,'kek-local-dev-1','env',NULL,1,'2026-12-05 22:50:42',NULL);
/*!40000 ALTER TABLE `key_encryption_keys` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `license_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `license_state` (
  `id` tinyint(3) unsigned NOT NULL,
  `payload` mediumtext NOT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `license_state` WRITE;
/*!40000 ALTER TABLE `license_state` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_state` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `notifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `notifications` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `type` varchar(60) NOT NULL,
  `title` varchar(190) NOT NULL,
  `body` varchar(500) DEFAULT NULL,
  `related_record_type` varchar(60) DEFAULT NULL,
  `related_record_id` varchar(60) DEFAULT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_notif_user` (`user_id`),
  KEY `ix_notifications_company` (`company_id`),
  CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `ocr_jobs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `ocr_jobs` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_id` int(10) unsigned NOT NULL,
  `version_id` int(10) unsigned NOT NULL,
  `status` enum('queued','running','done','failed','cancelled') NOT NULL DEFAULT 'queued',
  `source` enum('upload','manual') NOT NULL DEFAULT 'manual',
  `force_ocr` tinyint(1) NOT NULL DEFAULT 0,
  `pages_total` int(10) unsigned DEFAULT NULL,
  `pages_done` int(10) unsigned NOT NULL DEFAULT 0,
  `progress` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `chars_found` int(10) unsigned DEFAULT NULL,
  `error` varchar(500) DEFAULT NULL,
  `requested_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `started_at` datetime DEFAULT NULL,
  `finished_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_ocr_jobs_status` (`status`,`id`),
  KEY `ix_ocr_jobs_document` (`document_id`,`id`),
  KEY `ix_ocr_jobs_company` (`company_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `ocr_jobs` WRITE;
/*!40000 ALTER TABLE `ocr_jobs` DISABLE KEYS */;
/*!40000 ALTER TABLE `ocr_jobs` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `otp_codes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_codes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `channel` enum('sms','email') NOT NULL,
  `purpose` enum('login_mfa','password_reset','email_verify') NOT NULL,
  `code_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `consumed_at` datetime DEFAULT NULL,
  `attempts` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_otp_user` (`user_id`),
  KEY `ix_otp_codes_company` (`company_id`),
  CONSTRAINT `fk_otp_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `otp_codes` WRITE;
/*!40000 ALTER TABLE `otp_codes` DISABLE KEYS */;
/*!40000 ALTER TABLE `otp_codes` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `platform_admin_audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `platform_admin_audit_log` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `platform_admin_id` int(10) unsigned DEFAULT NULL,
  `action` varchar(60) NOT NULL,
  `company_id` int(10) unsigned DEFAULT NULL,
  `detail` varchar(500) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_paal_admin` (`platform_admin_id`),
  KEY `ix_paal_company` (`company_id`),
  KEY `ix_paal_created` (`created_at`),
  CONSTRAINT `fk_paal_admin` FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `platform_admin_audit_log` WRITE;
/*!40000 ALTER TABLE `platform_admin_audit_log` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_admin_audit_log` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `platform_admin_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `platform_admin_sessions` (
  `id` char(36) NOT NULL,
  `platform_admin_id` int(10) unsigned NOT NULL,
  `refresh_token_hash` char(64) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_pasession_admin` (`platform_admin_id`),
  CONSTRAINT `fk_pasession_admin` FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `platform_admin_sessions` WRITE;
/*!40000 ALTER TABLE `platform_admin_sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_admin_sessions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `platform_admins`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `platform_admins` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(190) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `is_owner` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_locked` tinyint(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` smallint(5) unsigned NOT NULL DEFAULT 0,
  `last_login_at` datetime DEFAULT NULL,
  `last_login_ip` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `platform_admins` WRITE;
/*!40000 ALTER TABLE `platform_admins` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_admins` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `record_indexes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `record_indexes` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `document_type_id` int(10) unsigned NOT NULL,
  `index_value` varchar(40) NOT NULL,
  `status` enum('available','used') NOT NULL DEFAULT 'available',
  `used_by_document_id` int(10) unsigned DEFAULT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `used_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_recidx_company_value` (`company_id`,`index_value`),
  KEY `idx_recidx_lookup` (`company_id`,`document_type_id`,`status`),
  KEY `fk_recidx_type` (`document_type_id`),
  KEY `fk_recidx_doc` (`used_by_document_id`),
  CONSTRAINT `fk_recidx_doc` FOREIGN KEY (`used_by_document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_recidx_type` FOREIGN KEY (`document_type_id`) REFERENCES `document_types` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `record_indexes` WRITE;
/*!40000 ALTER TABLE `record_indexes` DISABLE KEYS */;
/*!40000 ALTER TABLE `record_indexes` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `report_templates`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `report_templates` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `name` varchar(100) NOT NULL,
  `sections` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`sections`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_report_template` (`user_id`,`name`),
  CONSTRAINT `fk_report_template_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `report_templates` WRITE;
/*!40000 ALTER TABLE `report_templates` DISABLE KEYS */;
/*!40000 ALTER TABLE `report_templates` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `retention_classes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `retention_classes` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `code` varchar(20) NOT NULL,
  `name` varchar(150) NOT NULL,
  `retention_years` smallint(5) unsigned NOT NULL,
  `trigger_event` varchar(100) NOT NULL DEFAULT 'record declared final',
  `disposal_action` enum('destroy','archive','transfer_to_national_archives','review') NOT NULL DEFAULT 'review',
  `requires_records_manager_approval` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_retention_company_code` (`company_id`,`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `retention_classes` WRITE;
/*!40000 ALTER TABLE `retention_classes` DISABLE KEYS */;
/*!40000 ALTER TABLE `retention_classes` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `role_module_permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `role_module_permissions` (
  `company_id` int(10) unsigned NOT NULL,
  `role_id` int(10) unsigned NOT NULL,
  `module` varchar(60) NOT NULL,
  `can_view` tinyint(1) NOT NULL DEFAULT 0,
  `can_edit` tinyint(1) NOT NULL DEFAULT 0,
  `can_create` tinyint(1) NOT NULL DEFAULT 0,
  `can_delete` tinyint(1) NOT NULL DEFAULT 0,
  `can_export` tinyint(1) NOT NULL DEFAULT 0,
  `can_configure` tinyint(1) NOT NULL DEFAULT 0,
  `actions_migrated` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`role_id`,`module`),
  KEY `ix_role_module_permissions_company` (`company_id`),
  CONSTRAINT `fk_rmp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `role_module_permissions` WRITE;
/*!40000 ALTER TABLE `role_module_permissions` DISABLE KEYS */;
INSERT INTO `role_module_permissions` VALUES (1,1,'approvals',1,1,1,1,1,1,1),(1,1,'capture',1,1,1,0,1,1,1),(1,1,'clients',1,1,1,0,1,0,1),(1,1,'comments',1,1,1,0,1,0,1),(1,1,'repository',1,1,1,1,1,1,1),(1,1,'versions',1,1,1,1,1,1,1),(1,1,'viewer',1,1,1,1,1,1,1),(1,2,'approvals',1,1,1,1,1,1,1),(1,2,'clients',1,0,0,0,1,0,1),(1,2,'comments',1,0,0,0,1,0,1),(1,2,'reports',1,0,0,0,1,0,1),(1,2,'repository',1,0,0,0,1,0,1),(1,2,'viewer',1,0,0,0,1,0,1),(1,3,'approvals',1,1,1,1,1,1,1),(1,3,'clients',1,0,0,0,1,0,1),(1,3,'comments',1,0,0,0,1,0,1),(1,3,'reports',1,0,0,0,1,0,1),(1,3,'repository',1,0,0,0,1,0,1),(1,3,'viewer',1,0,0,0,1,0,1),(1,4,'audit',1,0,0,0,1,0,1),(1,4,'clients',1,1,1,1,1,1,1),(1,4,'comments',1,1,1,1,1,0,1),(1,4,'departments',1,0,0,0,1,0,1),(1,4,'indexing',1,1,1,1,1,1,1),(1,4,'people',1,0,0,0,1,0,1),(1,4,'permissions',1,1,1,1,1,1,1),(1,4,'reports',1,0,0,0,1,0,1),(1,4,'repository',1,1,1,1,1,1,1),(1,4,'retention',1,1,1,1,1,1,1),(1,4,'settings',1,0,0,0,1,0,1),(1,4,'users',1,0,0,0,1,0,1),(1,4,'versions',1,1,1,1,1,1,1),(1,4,'viewer',1,1,1,1,1,1,1),(1,4,'workflow',1,1,1,1,1,1,1),(1,5,'approvals',1,1,1,1,1,1,1),(1,5,'audit',1,1,1,1,1,1,1),(1,5,'backup',1,1,1,1,1,1,1),(1,5,'capture',1,1,1,1,1,1,1),(1,5,'clients',1,1,1,1,1,1,1),(1,5,'comments',1,1,1,1,1,1,1),(1,5,'departments',1,1,1,1,1,1,1),(1,5,'indexing',1,1,1,1,1,1,1),(1,5,'integrations',1,1,1,1,1,1,1),(1,5,'people',1,1,1,1,1,1,1),(1,5,'permissions',1,1,1,1,1,1,1),(1,5,'reports',1,1,1,1,1,1,1),(1,5,'repository',1,1,1,1,1,1,1),(1,5,'retention',1,1,1,1,1,1,1),(1,5,'settings',1,1,1,1,1,1,1),(1,5,'users',1,1,1,1,1,1,1),(1,5,'versions',1,1,1,1,1,1,1),(1,5,'viewer',1,1,1,1,1,1,1),(1,5,'workflow',1,1,1,1,1,1,1),(1,6,'audit',1,0,0,0,1,0,1),(1,6,'clients',1,0,0,0,1,0,1),(1,6,'comments',1,0,0,0,1,0,1),(1,6,'reports',1,0,0,0,1,0,1),(1,6,'repository',1,0,0,0,1,0,1),(1,6,'viewer',1,0,0,0,1,0,1);
/*!40000 ALTER TABLE `role_module_permissions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `roles` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(80) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `mfa_required` tinyint(1) NOT NULL DEFAULT 0,
  `is_system_role` tinyint(1) NOT NULL DEFAULT 0,
  `data_scope` enum('own','department','company') NOT NULL DEFAULT 'company',
  `config_scope` enum('none','own_department','company') NOT NULL DEFAULT 'none',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_role_company_name` (`company_id`,`name`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,1,'Records Officer','Captures and indexes records',0,0,'company','none','2026-12-05 22:50:42'),(2,1,'Approving Manager','Approves records and workflow steps',1,0,'company','none','2026-12-05 22:50:42'),(3,1,'Finance Officer','Finance records and approvals',1,0,'company','none','2026-12-05 22:50:42'),(4,1,'Records Manager','Owns retention schedules and ACL exceptions',1,1,'company','own_department','2026-12-05 22:50:42'),(5,1,'System Administrator','Full system configuration access',1,1,'company','company','2026-12-05 22:50:42'),(6,1,'Internal Auditor','Read-only access to audit trail and reports',1,0,'company','none','2026-12-05 22:50:42');
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `system_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `system_settings` (
  `setting_key` varchar(80) NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `setting_value` varchar(500) DEFAULT NULL,
  `description` varchar(255) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`setting_key`),
  KEY `ix_setting_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `system_settings` WRITE;
/*!40000 ALTER TABLE `system_settings` DISABLE KEYS */;
INSERT INTO `system_settings` VALUES ('checklist_auto_rename',1,'false','Rename files filed under a client checklist item using the checklist type''s naming pattern (off: files keep their own name unless the user types one)','2026-12-12 00:00:00'),('active_storage_provider',1,'local','Default cloud storage provider for new uploads','2026-12-05 22:50:42'),('audit_chain_anchor_hash',1,NULL,'Hash of the last audit entry removed by retention — where hash-chain verification starts. Managed automatically.','2026-12-05 22:50:42'),('audit_retention_days',1,'0','How many days audit entries are kept (0 = forever, otherwise at least 90). Older entries are deleted daily.','2026-12-05 22:50:42'),('backup_schedule_enabled',1,'false','Run an automatic nightly database backup','2026-12-05 22:50:42'),('backup_schedule_hour',1,'2','Hour of day (0-23, server local time) the automatic nightly backup runs','2026-12-05 22:50:42'),('bulk_export_limit',1,'500','Block bulk export above this many records without override','2026-12-05 22:50:42'),('confidential_reason_required',1,'true','Confidential records require a stated reason to open','2026-12-05 22:50:42'),('embed_approval_signatures',1,'false','When a signature-required approval step is approved, stamp the signature directly onto the document (as a new version), not just the approval record','2026-12-05 22:50:42'),('license_key',1,NULL,'The license key this deployment was activated with — verified live against Docsecure\'s licensing platform on every check','2026-12-05 22:50:42'),('ocr_engine',1,'builtin','Default OCR engine: builtin (Tesseract on the server) or naps2 (NAPS2 OCR at scan time, and on the server when NAPS2 is installed there)','2026-12-05 22:50:42'),('ocr_language',1,'eng','OCR language code(s), e.g. eng or eng+por','2026-12-05 22:50:42'),('redact_bank_numbers',1,'true','Mask bank account numbers for non-Finance roles','2026-12-05 22:50:42'),('scan_bridge_url',1,'http://127.0.0.1:7820','Address of the NAPS2 scan bridge on each scanning PC (see /local-agent)','2026-12-05 22:50:42'),('storage_capacity_bytes',1,'107374182400','Total provisioned storage capacity in bytes, shown on the Dashboard (default 100 GB)','2026-12-05 22:50:42'),('storage_capacity_bytes_aws_s3',1,'0','Provisioned capacity in bytes of the AWS S3 storage location, shown on the Dashboard (0 = not set)','2026-12-05 22:50:42'),('storage_capacity_bytes_azure_blob',1,'0','Provisioned capacity in bytes of the Azure Blob storage location, shown on the Dashboard (0 = not set)','2026-12-05 22:50:42'),('storage_capacity_bytes_gcp_storage',1,'0','Provisioned capacity in bytes of the Google Cloud Storage location, shown on the Dashboard (0 = not set)','2026-12-05 22:50:42'),('storage_capacity_bytes_local',1,'0','Capacity in bytes of the Local disk storage location, shown on the Dashboard (0 = use the disk\'s own size)','2026-12-05 22:50:42'),('ocr_manual_enabled',1,'true','Allow users to run OCR on records that are already in the repository (Repository → select → Run OCR)','2026-12-12 00:00:00'),('ocr_on_upload',1,'true','Run OCR automatically on uploaded scans and images (in the background, after the record is registered)','2026-12-12 00:00:00'),('upload_max_mb',1,'500','Largest file, in MB, that can be uploaded in the app (uploaded in resumable chunks)','2026-12-12 00:00:00'),('watermark_downloads',1,'true','Watermark every download with user and timestamp','2026-12-05 22:50:42');
/*!40000 ALTER TABLE `system_settings` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `upload_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `upload_sessions` (
  `id` char(32) NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `file_name` varchar(255) NOT NULL,
  `mime_type` varchar(150) NOT NULL,
  `size_bytes` bigint(20) unsigned NOT NULL,
  `chunk_size` int(10) unsigned NOT NULL,
  `total_chunks` int(10) unsigned NOT NULL,
  `sha256` char(64) DEFAULT NULL,
  `status` enum('open','complete','consumed') NOT NULL DEFAULT 'open',
  `document_id` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `expires_at` datetime NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_upload_sessions_user` (`user_id`,`status`),
  KEY `ix_upload_sessions_expires` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `upload_sessions` WRITE;
/*!40000 ALTER TABLE `upload_sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `upload_sessions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_mfa_methods`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_mfa_methods` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `method_type` enum('totp','sms','webauthn','backup_codes') NOT NULL,
  `secret_encrypted` varbinary(512) DEFAULT NULL,
  `secret_iv` varbinary(32) DEFAULT NULL,
  `secret_auth_tag` varbinary(32) DEFAULT NULL,
  `webauthn_credential_id` varchar(255) DEFAULT NULL,
  `webauthn_public_key` text DEFAULT NULL,
  `backup_codes_hash_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`backup_codes_hash_json`)),
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `is_verified` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_method` (`user_id`,`method_type`),
  KEY `ix_user_mfa_methods_company` (`company_id`),
  CONSTRAINT `fk_mfa_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_mfa_methods` WRITE;
/*!40000 ALTER TABLE `user_mfa_methods` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_mfa_methods` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_preferences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_preferences` (
  `user_id` int(10) unsigned NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `theme_mode` enum('system','light','dark') NOT NULL DEFAULT 'system',
  `density` enum('comfortable','compact') NOT NULL DEFAULT 'comfortable',
  `ui_config` mediumtext DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`user_id`),
  KEY `ix_user_preferences_company` (`company_id`),
  CONSTRAINT `fk_prefs_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_preferences` WRITE;
/*!40000 ALTER TABLE `user_preferences` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_preferences` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_sessions` (
  `id` char(36) NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `refresh_token_hash` char(64) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `mfa_satisfied` tinyint(1) NOT NULL DEFAULT 0,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_session_user` (`user_id`),
  KEY `ix_session_company` (`company_id`),
  CONSTRAINT `fk_session_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_sessions` WRITE;
/*!40000 ALTER TABLE `user_sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_sessions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_signatures`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_signatures` (
  `user_id` int(10) unsigned NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `encrypted_image` mediumblob NOT NULL,
  `key_encryption_key_id` int(10) unsigned NOT NULL,
  `wrapped_dek` varbinary(512) NOT NULL,
  `dek_iv` varbinary(32) NOT NULL,
  `dek_auth_tag` varbinary(32) NOT NULL,
  `file_iv` varbinary(32) NOT NULL,
  `file_auth_tag` varbinary(32) NOT NULL,
  `checksum_sha256` char(64) NOT NULL,
  `content_type` varchar(50) NOT NULL DEFAULT 'image/png',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`user_id`),
  KEY `fk_sig_kek` (`key_encryption_key_id`),
  CONSTRAINT `fk_sig_kek` FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys` (`id`),
  CONSTRAINT `fk_sig_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_signatures` WRITE;
/*!40000 ALTER TABLE `user_signatures` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_signatures` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_social_identities`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_social_identities` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `provider` enum('google','microsoft','active_directory') NOT NULL,
  `provider_user_id` varchar(190) NOT NULL,
  `provider_email` varchar(190) DEFAULT NULL,
  `raw_profile_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`raw_profile_json`)),
  `linked_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_provider_identity` (`company_id`,`provider`,`provider_user_id`),
  KEY `fk_social_user` (`user_id`),
  CONSTRAINT `fk_social_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_social_identities` WRITE;
/*!40000 ALTER TABLE `user_social_identities` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_social_identities` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `users` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `staff_number` varchar(40) DEFAULT NULL,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(190) NOT NULL,
  `phone_number` varchar(30) DEFAULT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `role_id` int(10) unsigned NOT NULL,
  `department_id` int(10) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_locked` tinyint(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` smallint(5) unsigned NOT NULL DEFAULT 0,
  `mfa_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `email_verified_at` datetime DEFAULT NULL,
  `last_login_at` datetime DEFAULT NULL,
  `last_login_ip` varchar(45) DEFAULT NULL,
  `password_changed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_company_email` (`company_id`,`email`),
  UNIQUE KEY `uq_users_company_staff_number` (`company_id`,`staff_number`),
  KEY `fk_users_role` (`role_id`),
  KEY `fk_users_department` (`department_id`),
  CONSTRAINT `fk_users_department` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,1,NULL,'System Administrator','admin@test.com',NULL,'$2a$12$2rG/XKRhMvuSqUYUv0chgOaX4SsYlg2eRWSGWhXC1PiPjSw4CueCW',5,NULL,1,0,0,0,NULL,NULL,NULL,'2026-12-05 22:50:42','2026-12-05 22:50:42','2026-12-05 22:50:42');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `watermark_templates`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `watermark_templates` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `label` varchar(100) NOT NULL,
  `text` varchar(200) NOT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_watermark_company_label` (`company_id`,`label`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `watermark_templates` WRITE;
/*!40000 ALTER TABLE `watermark_templates` DISABLE KEYS */;
/*!40000 ALTER TABLE `watermark_templates` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `workflow_approval_signatures`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workflow_approval_signatures` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `approval_id` bigint(20) unsigned NOT NULL,
  `encrypted_image` mediumblob NOT NULL,
  `key_encryption_key_id` int(10) unsigned NOT NULL,
  `wrapped_dek` varbinary(512) NOT NULL,
  `dek_iv` varbinary(32) NOT NULL,
  `dek_auth_tag` varbinary(32) NOT NULL,
  `file_iv` varbinary(32) NOT NULL,
  `file_auth_tag` varbinary(32) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `approval_id` (`approval_id`),
  KEY `fk_wfas_kek` (`key_encryption_key_id`),
  CONSTRAINT `fk_wfas_approval` FOREIGN KEY (`approval_id`) REFERENCES `workflow_approvals` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_wfas_kek` FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflow_approval_signatures` WRITE;
/*!40000 ALTER TABLE `workflow_approval_signatures` DISABLE KEYS */;
/*!40000 ALTER TABLE `workflow_approval_signatures` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `workflow_approvals`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workflow_approvals` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `instance_id` bigint(20) unsigned NOT NULL,
  `step_id` int(10) unsigned NOT NULL,
  `approver_id` int(10) unsigned NOT NULL,
  `decision` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `comment` varchar(500) DEFAULT NULL,
  `decided_at` datetime DEFAULT NULL,
  `decided_by` int(10) unsigned DEFAULT NULL,
  `is_override` tinyint(1) NOT NULL DEFAULT 0,
  `escalated_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `ix_appr_instance_decision` (`instance_id`,`decision`),
  KEY `fk_appr_instance` (`instance_id`),
  KEY `fk_appr_step` (`step_id`),
  KEY `fk_appr_user` (`approver_id`),
  KEY `ix_workflow_approvals_company` (`company_id`),
  CONSTRAINT `fk_appr_instance` FOREIGN KEY (`instance_id`) REFERENCES `document_workflow_instances` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_appr_step` FOREIGN KEY (`step_id`) REFERENCES `workflow_steps` (`id`),
  CONSTRAINT `fk_appr_user` FOREIGN KEY (`approver_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflow_approvals` WRITE;
/*!40000 ALTER TABLE `workflow_approvals` DISABLE KEYS */;
/*!40000 ALTER TABLE `workflow_approvals` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `workflow_steps`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workflow_steps` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `workflow_id` int(10) unsigned NOT NULL,
  `step_order` smallint(5) unsigned NOT NULL,
  `step_name` varchar(150) NOT NULL,
  `role_id` int(10) unsigned NOT NULL,
  `assignee_user_id` int(10) unsigned DEFAULT NULL,
  `sla_days` smallint(5) unsigned NOT NULL DEFAULT 2,
  `escalation_role_id` int(10) unsigned DEFAULT NULL,
  `sub_workflow_id` int(10) unsigned DEFAULT NULL,
  `requires_signature` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_wf_step_order` (`workflow_id`,`step_order`),
  KEY `fk_wfs_role` (`role_id`),
  KEY `fk_wfs_assignee` (`assignee_user_id`),
  KEY `fk_wfs_esc_role` (`escalation_role_id`),
  KEY `fk_wfs_subwf` (`sub_workflow_id`),
  KEY `ix_workflow_steps_company` (`company_id`),
  CONSTRAINT `fk_wfs_assignee` FOREIGN KEY (`assignee_user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_wfs_esc_role` FOREIGN KEY (`escalation_role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_wfs_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_wfs_subwf` FOREIGN KEY (`sub_workflow_id`) REFERENCES `workflows` (`id`),
  CONSTRAINT `fk_wfs_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflow_steps` WRITE;
/*!40000 ALTER TABLE `workflow_steps` DISABLE KEYS */;
/*!40000 ALTER TABLE `workflow_steps` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `workflows`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workflows` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` int(10) unsigned NOT NULL,
  `name` varchar(150) NOT NULL,
  `trigger_doc_type_id` int(10) unsigned DEFAULT NULL,
  `trigger_folder_id` int(10) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `schedule_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `schedule_target_document_id` int(10) unsigned DEFAULT NULL,
  `schedule_start_at` datetime DEFAULT NULL,
  `schedule_recurrence` enum('once','daily','weekly','monthly','yearly') DEFAULT NULL,
  `schedule_end_at` datetime DEFAULT NULL,
  `schedule_next_run_at` datetime DEFAULT NULL,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_wf_doctype` (`trigger_doc_type_id`),
  KEY `fk_wf_folder` (`trigger_folder_id`),
  KEY `fk_wf_schedule_doc` (`schedule_target_document_id`),
  KEY `fk_wf_creator` (`created_by`),
  KEY `ix_wf_schedule_due` (`schedule_enabled`,`schedule_next_run_at`),
  KEY `ix_workflows_company` (`company_id`),
  CONSTRAINT `fk_wf_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_wf_doctype` FOREIGN KEY (`trigger_doc_type_id`) REFERENCES `document_types` (`id`),
  CONSTRAINT `fk_wf_folder` FOREIGN KEY (`trigger_folder_id`) REFERENCES `folders` (`id`),
  CONSTRAINT `fk_wf_schedule_doc` FOREIGN KEY (`schedule_target_document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflows` WRITE;
/*!40000 ALTER TABLE `workflows` DISABLE KEYS */;
/*!40000 ALTER TABLE `workflows` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

