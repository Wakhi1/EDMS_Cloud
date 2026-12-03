-- PSPF EDMS — clean database for a new server (2026-09-24)
-- Configuration kept: roles & module permissions, departments, document types, folders (file plan),
--   workflows, retention classes, integrations (no secrets; set them in the server .env / Integrations),
--   system settings, watermark templates.
-- Emptied: documents & versions, audit log, notifications, sessions, OTPs, backups, capture batches,
--   record numbers, share links, access requests, API keys.
-- Users: admin@test.com (System Administrator) and the system intake account (SYSTEM_INTAKE_USER_ID=7).
-- Import into an EMPTY database (phpMyAdmin → Import, or: mysql -u USER -p DBNAME < pspf_edms_clean.sql).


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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_accreq_requester` (`requester_id`),
  KEY `fk_accreq_decider` (`decided_by`),
  KEY `ix_accreq_target` (`target_type`,`target_id`),
  KEY `ix_accreq_status` (`status`),
  KEY `ix_access_requests_company` (`company_id`),
  CONSTRAINT `fk_accreq_decider` FOREIGN KEY (`decided_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_accreq_requester` FOREIGN KEY (`requester_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `created_by` int(10) unsigned NOT NULL,
  `last_used_at` datetime DEFAULT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_api_key_hash` (`key_hash`),
  KEY `fk_apikey_creator` (`created_by`),
  KEY `ix_apikey_company` (`company_id`),
  CONSTRAINT `fk_apikey_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`)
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
  `company_id` int(10) unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_audit_user` (`user_id`),
  KEY `ix_audit_created` (`created_at`),
  KEY `ix_audit_record` (`record_type`,`record_id`),
  KEY `ix_audit_log_company` (`company_id`),
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `company_id` int(10) unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_backup_creator` (`created_by`),
  KEY `ix_backups_company` (`company_id`),
  CONSTRAINT `fk_backup_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `batch_id` int(10) unsigned NOT NULL,
  `source_file_name` varchar(255) NOT NULL,
  `status` enum('succeeded','failed','duplicate') NOT NULL,
  `document_id` int(10) unsigned DEFAULT NULL,
  `error_message` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_batch_item_document` (`document_id`),
  KEY `ix_batch_item_batch` (`batch_id`),
  KEY `ix_capture_batch_items_company` (`company_id`),
  CONSTRAINT `fk_batch_item_batch` FOREIGN KEY (`batch_id`) REFERENCES `capture_batches` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_batch_item_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_batch_company_no` (`company_id`,`batch_no`),
  KEY `fk_batch_creator` (`created_by`),
  CONSTRAINT `fk_batch_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `capture_batches` WRITE;
/*!40000 ALTER TABLE `capture_batches` DISABLE KEYS */;
/*!40000 ALTER TABLE `capture_batches` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `departments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `departments` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_department_company_name` (`company_id`,`name`)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `departments` WRITE;
/*!40000 ALTER TABLE `departments` DISABLE KEYS */;
INSERT INTO `departments` VALUES (1,'Benefits','Pension claims and benefit processing',1,'2026-08-15 22:00:27',1),(2,'Finance','Contributions, payouts and treasury',1,'2026-08-15 22:00:27',1),(3,'Records Management','Registry, retention and disposal',1,'2026-08-15 22:00:27',1),(4,'ICT','Systems and integrations',1,'2026-08-15 22:00:27',1),(5,'Human Resources','Staff administration',1,'2026-08-15 22:00:27',1);
/*!40000 ALTER TABLE `departments` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_acl`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_acl` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `target_type` enum('folder','document') NOT NULL,
  `target_id` int(10) unsigned NOT NULL,
  `principal_type` enum('user','group') NOT NULL,
  `principal_id` int(10) unsigned NOT NULL,
  `permission_level` enum('view','comment','edit','approve','full_control') NOT NULL,
  `granted_by` int(10) unsigned NOT NULL,
  `granted_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_acl_grantor` (`granted_by`),
  KEY `ix_acl_target` (`target_type`,`target_id`),
  KEY `ix_acl_principal` (`principal_type`,`principal_id`),
  KEY `ix_document_acl_company` (`company_id`),
  CONSTRAINT `fk_acl_grantor` FOREIGN KEY (`granted_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_acl` WRITE;
/*!40000 ALTER TABLE `document_acl` DISABLE KEYS */;
INSERT INTO `document_acl` VALUES (11,'folder',11,'group',1,'view',10,'2026-08-19 19:58:27',1);
/*!40000 ALTER TABLE `document_acl` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_custom_fields`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_custom_fields` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `document_id` int(10) unsigned NOT NULL,
  `field_label` varchar(100) NOT NULL,
  `field_value` varchar(500) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_custom_field_document` (`document_id`),
  KEY `ix_document_custom_fields_company` (`company_id`),
  FULLTEXT KEY `ftx_custom_field_value` (`field_value`),
  CONSTRAINT `fk_custom_field_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `document_version_id` int(10) unsigned NOT NULL,
  `key_encryption_key_id` int(10) unsigned NOT NULL,
  `algorithm` varchar(40) NOT NULL DEFAULT 'aes-256-gcm',
  `wrapped_dek` varbinary(512) NOT NULL,
  `dek_iv` varbinary(32) NOT NULL,
  `dek_auth_tag` varbinary(32) NOT NULL,
  `file_iv` varbinary(32) NOT NULL,
  `file_auth_tag` varbinary(32) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `document_version_id` (`document_version_id`),
  KEY `fk_dek_kek` (`key_encryption_key_id`),
  KEY `ix_document_encryption_keys_company` (`company_id`),
  CONSTRAINT `fk_dek_kek` FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys` (`id`),
  CONSTRAINT `fk_dek_version` FOREIGN KEY (`document_version_id`) REFERENCES `document_versions` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `provider` enum('aws_s3','azure_blob','gcp_storage','local') NOT NULL,
  `bucket_or_container` varchar(190) NOT NULL,
  `object_key` varchar(500) NOT NULL,
  `region` varchar(60) DEFAULT NULL,
  `content_type` varchar(120) NOT NULL DEFAULT 'application/octet-stream',
  `size_bytes` bigint(20) unsigned NOT NULL DEFAULT 0,
  `is_encrypted` tinyint(1) NOT NULL DEFAULT 1,
  `checksum_sha256` char(64) NOT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_storage_object` (`provider`,`bucket_or_container`,`object_key`(255)),
  KEY `ix_document_storage_objects_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `name` varchar(120) NOT NULL,
  `code` varchar(20) NOT NULL,
  `keywords` varchar(1000) DEFAULT NULL,
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doctype_company_name` (`company_id`,`name`),
  UNIQUE KEY `uq_doctype_company_code` (`company_id`,`code`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `document_types` WRITE;
/*!40000 ALTER TABLE `document_types` DISABLE KEYS */;
INSERT INTO `document_types` VALUES (1,'Claim — Retirement','PC',NULL,1),(2,'Claim — Ill Health','IH',NULL,1),(3,'Contribution Statement','CS',NULL,1),(4,'Payout Voucher','PV',NULL,1),(5,'Member Statement','MS',NULL,1),(7,'Imported / Unclassified','IMP',NULL,1),(8,'Smoke Test Type','SMK',NULL,1);
/*!40000 ALTER TABLE `document_types` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `document_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `document_versions` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doc_version` (`document_id`,`version_no`),
  KEY `fk_ver_storage` (`storage_object_id`),
  KEY `fk_ver_creator` (`created_by`),
  KEY `ix_document_versions_company` (`company_id`),
  FULLTEXT KEY `ftx_ocr_text` (`ocr_text`),
  CONSTRAINT `fk_ver_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_ver_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ver_storage` FOREIGN KEY (`storage_object_id`) REFERENCES `document_storage_objects` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `document_id` int(10) unsigned NOT NULL,
  `workflow_id` int(10) unsigned NOT NULL,
  `current_step_id` int(10) unsigned DEFAULT NULL,
  `parent_instance_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('in_progress','approved','rejected','cancelled') NOT NULL DEFAULT 'in_progress',
  `started_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_dwi_document` (`document_id`),
  KEY `fk_dwi_workflow` (`workflow_id`),
  KEY `fk_dwi_step` (`current_step_id`),
  KEY `fk_dwi_parent_instance` (`parent_instance_id`),
  KEY `ix_document_workflow_instances_company` (`company_id`),
  CONSTRAINT `fk_dwi_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dwi_parent_instance` FOREIGN KEY (`parent_instance_id`) REFERENCES `document_workflow_instances` (`id`),
  CONSTRAINT `fk_dwi_step` FOREIGN KEY (`current_step_id`) REFERENCES `workflow_steps` (`id`),
  CONSTRAINT `fk_dwi_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `record_no` varchar(40) NOT NULL,
  `title` varchar(255) NOT NULL,
  `document_type_id` int(10) unsigned NOT NULL,
  `folder_id` int(10) unsigned NOT NULL,
  `department_id` int(10) unsigned DEFAULT NULL,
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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doc_company_record_no` (`company_id`,`record_no`),
  KEY `fk_doc_type` (`document_type_id`),
  KEY `fk_doc_folder` (`folder_id`),
  KEY `fk_doc_dept` (`department_id`),
  KEY `fk_doc_retention` (`retention_class_id`),
  KEY `fk_doc_owner` (`owner_id`),
  KEY `fk_doc_creator` (`created_by`),
  KEY `ix_doc_member` (`member_number`),
  KEY `ix_doc_status` (`status`),
  KEY `fk_doc_current_version` (`current_version_id`),
  FULLTEXT KEY `ftx_doc_title` (`title`),
  CONSTRAINT `fk_doc_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_doc_current_version` FOREIGN KEY (`current_version_id`) REFERENCES `document_versions` (`id`),
  CONSTRAINT `fk_doc_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_doc_folder` FOREIGN KEY (`folder_id`) REFERENCES `folders` (`id`),
  CONSTRAINT `fk_doc_owner` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_doc_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  CONSTRAINT `fk_doc_type` FOREIGN KEY (`document_type_id`) REFERENCES `document_types` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `parent_id` int(10) unsigned DEFAULT NULL,
  `name` varchar(150) NOT NULL,
  `path` varchar(500) NOT NULL,
  `department_id` int(10) unsigned DEFAULT NULL,
  `retention_class_id` int(10) unsigned DEFAULT NULL,
  `created_by` int(10) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  `storage_provider_id` varchar(30) DEFAULT NULL,
  `storage_prefix` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_folder_path` (`company_id`,`path`),
  KEY `fk_folder_parent` (`parent_id`),
  KEY `fk_folder_dept` (`department_id`),
  KEY `fk_folder_retention` (`retention_class_id`),
  KEY `fk_folder_creator` (`created_by`),
  KEY `fk_folder_storage` (`storage_provider_id`),
  CONSTRAINT `fk_folder_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_folder_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_folder_parent` FOREIGN KEY (`parent_id`) REFERENCES `folders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_folder_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  CONSTRAINT `fk_folder_storage` FOREIGN KEY (`storage_provider_id`) REFERENCES `integrations` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `folders` WRITE;
/*!40000 ALTER TABLE `folders` DISABLE KEYS */;
INSERT INTO `folders` VALUES (1,NULL,'Pension Claims','Pension Claims',1,NULL,10,'2026-08-15 23:21:04',1,NULL,NULL),(6,NULL,'James','James',NULL,NULL,10,'2026-08-19 15:15:24',1,NULL,NULL),(11,NULL,'July-end-26','July-end-26',NULL,NULL,10,'2026-08-19 19:57:53',1,NULL,NULL),(12,NULL,'Smoke Test Folder','Smoke Test Folder',NULL,NULL,10,'2026-08-20 19:18:49',1,NULL,NULL);
/*!40000 ALTER TABLE `folders` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `group_members`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `group_members` (
  `group_id` int(10) unsigned NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`group_id`,`user_id`),
  KEY `fk_gm_user` (`user_id`),
  KEY `ix_group_members_company` (`company_id`),
  CONSTRAINT `fk_gm_group` FOREIGN KEY (`group_id`) REFERENCES `groups` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_gm_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_group_company_name` (`company_id`,`name`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `groups` WRITE;
/*!40000 ALTER TABLE `groups` DISABLE KEYS */;
INSERT INTO `groups` VALUES (1,'Finance Reviewers','Ad-hoc finance approval group','2026-08-16 04:09:55',1);
/*!40000 ALTER TABLE `groups` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `integrations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `integrations` (
  `id` varchar(30) NOT NULL,
  `name` varchar(150) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `endpoint` varchar(255) DEFAULT NULL,
  `status` enum('connected','disconnected','error') NOT NULL DEFAULT 'disconnected',
  `config_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`config_json`)),
  `last_sync_at` datetime DEFAULT NULL,
  `stats_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`stats_json`)),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_integrations_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `integrations` WRITE;
/*!40000 ALTER TABLE `integrations` DISABLE KEYS */;
INSERT INTO `integrations` VALUES ('ad','Active Directory','Single sign-on & group membership','ldaps://dc01.pspf.local:636','disconnected','{\"url\": \"ldaps://dc01.pspf.local:636\", \"bindDN\": \"\", \"searchBase\": \"dc=pspf,dc=local\", \"searchFilter\": \"(&(objectClass=user)(mail={{email}}))\", \"tlsRejectUnauthorized\": true, \"enabled\": false}',NULL,NULL,'2026-09-24 00:53:58',1),('aws_s3','AWS S3','Primary encrypted document store','s3.af-south-1.amazonaws.com/pspf-edms-dr','disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('azure_blob','Azure Blob Storage','Secondary / DR document store',NULL,'disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('email_intake','Email Intake','Polls a mailbox for new messages with attachments',NULL,'disconnected','{\"host\":\"\",\"port\":993,\"user\":\"\",\"mailbox\":\"INBOX\",\"pollIntervalMinutes\":10,\"enabled\":false}',NULL,NULL,'2026-09-24 00:52:56',1),('ftp','FTP Intake','Polls a remote FTP/SFTP directory for new documents',NULL,'disconnected','{\"host\": \"\", \"port\": 21, \"user\": \"\", \"path\": \"/\", \"pollIntervalMinutes\": 15, \"enabled\": false}',NULL,NULL,'2026-09-24 00:53:58',1),('gcp_storage','Google Cloud Storage','Alternate document store',NULL,'disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('hris','HRIS — Government Payroll','Member service records & exits','sftp://payroll.gov.sz/exports','disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('local','Local disk (dev)','Filesystem fallback for local/XAMPP development',NULL,'disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('sms','SMS Gateway (Vonage)','MFA one-time codes and alert delivery','rest.nexmo.com','disconnected','{\"provider\": \"vonage\", \"from\": \"PSPFEDMS\", \"enabled\": true}',NULL,NULL,'2026-09-24 00:53:58',1),('smtp','E-mail & notifications','Approval alerts, statement delivery','smtp.pspf.co.sz:587','disconnected',NULL,NULL,NULL,'2026-09-24 00:53:58',1),('watched_folder','Watched Folder','Auto-captures files dropped into a local intake directory',NULL,'disconnected','{\"path\": \"\", \"pollIntervalSeconds\": 20, \"enabled\": true}',NULL,NULL,'2026-09-24 00:53:58',1);
/*!40000 ALTER TABLE `integrations` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `key_encryption_keys`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `key_encryption_keys` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `kek_version` varchar(40) NOT NULL,
  `provider` enum('env','aws_kms','azure_key_vault','gcp_kms') NOT NULL DEFAULT 'env',
  `kms_key_reference` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `rotated_at` datetime DEFAULT NULL,
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `kek_version` (`kek_version`),
  KEY `ix_key_encryption_keys_company` (`company_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `key_encryption_keys` WRITE;
/*!40000 ALTER TABLE `key_encryption_keys` DISABLE KEYS */;
INSERT INTO `key_encryption_keys` VALUES (1,'kek-local-dev-1','env',NULL,1,'2026-08-15 22:00:27',NULL,1);
/*!40000 ALTER TABLE `key_encryption_keys` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `notifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `notifications` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` int(10) unsigned NOT NULL,
  `type` varchar(60) NOT NULL,
  `title` varchar(190) NOT NULL,
  `body` varchar(500) DEFAULT NULL,
  `related_record_type` varchar(60) DEFAULT NULL,
  `related_record_id` varchar(60) DEFAULT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_notif_user` (`user_id`),
  KEY `ix_notifications_company` (`company_id`),
  CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `otp_codes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_codes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` int(10) unsigned NOT NULL,
  `channel` enum('sms','email') NOT NULL,
  `purpose` enum('login_mfa','password_reset','email_verify') NOT NULL,
  `code_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `consumed_at` datetime DEFAULT NULL,
  `attempts` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_otp_user` (`user_id`),
  KEY `ix_otp_codes_company` (`company_id`),
  CONSTRAINT `fk_otp_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `code` varchar(20) NOT NULL,
  `name` varchar(150) NOT NULL,
  `retention_years` smallint(5) unsigned NOT NULL,
  `trigger_event` varchar(100) NOT NULL DEFAULT 'record declared final',
  `disposal_action` enum('destroy','archive','transfer_to_national_archives','review') NOT NULL DEFAULT 'review',
  `requires_records_manager_approval` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_retention_company_code` (`company_id`,`code`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `retention_classes` WRITE;
/*!40000 ALTER TABLE `retention_classes` DISABLE KEYS */;
INSERT INTO `retention_classes` VALUES (1,'RC-CLAIM-7','Pension claim records',1,'record declared final','transfer_to_national_archives',1,'2026-08-15 22:00:27',1),(2,'RC-CONTRIB-10','Contribution records',10,'record declared final','archive',1,'2026-08-15 22:00:27',1),(3,'RC-PAYOUT-7','Payout records',7,'record declared final','archive',1,'2026-08-15 22:00:27',1),(4,'RC-GOV-PERM','Governance / permanent records',99,'record declared final','review',1,'2026-08-15 22:00:27',1),(6,'SMK-1','Smoke Test Retention',5,'record declared final','review',1,'2026-08-20 19:19:51',1);
/*!40000 ALTER TABLE `retention_classes` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `role_module_permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `role_module_permissions` (
  `role_id` int(10) unsigned NOT NULL,
  `module` varchar(60) NOT NULL,
  `can_view` tinyint(1) NOT NULL DEFAULT 0,
  `can_edit` tinyint(1) NOT NULL DEFAULT 0,
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`role_id`,`module`),
  KEY `ix_role_module_permissions_company` (`company_id`),
  CONSTRAINT `fk_rmp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `role_module_permissions` WRITE;
/*!40000 ALTER TABLE `role_module_permissions` DISABLE KEYS */;
INSERT INTO `role_module_permissions` VALUES (1,'approvals',1,1,1),(1,'capture',1,1,1),(1,'repository',1,1,1),(1,'versions',1,1,1),(1,'viewer',1,1,1),(2,'approvals',1,1,1),(2,'reports',1,0,1),(2,'repository',1,0,1),(2,'viewer',1,0,1),(3,'approvals',1,1,1),(3,'reports',1,0,1),(3,'repository',1,0,1),(3,'viewer',1,0,1),(4,'audit',1,0,1),(4,'departments',1,0,1),(4,'permissions',1,1,1),(4,'reports',1,0,1),(4,'repository',1,1,1),(4,'retention',1,1,1),(4,'settings',1,0,1),(4,'users',1,0,1),(4,'versions',1,1,1),(4,'viewer',1,1,1),(4,'workflow',1,1,1),(5,'approvals',1,1,1),(5,'audit',1,1,1),(5,'backup',1,1,1),(5,'capture',1,1,1),(5,'departments',1,1,1),(5,'indexing',1,1,1),(5,'integrations',1,1,1),(5,'permissions',1,1,1),(5,'reports',1,1,1),(5,'repository',1,1,1),(5,'retention',1,1,1),(5,'settings',1,1,1),(5,'users',1,1,1),(5,'versions',1,1,1),(5,'viewer',1,1,1),(5,'workflow',1,1,1),(6,'audit',1,0,1),(6,'reports',1,0,1),(6,'repository',1,0,1),(6,'viewer',1,0,1);
/*!40000 ALTER TABLE `role_module_permissions` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `roles` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(80) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `mfa_required` tinyint(1) NOT NULL DEFAULT 0,
  `is_system_role` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_role_company_name` (`company_id`,`name`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,'Records Officer','Captures and indexes records',0,0,'2026-08-15 22:00:27',1),(2,'Approving Manager','Approves claims and workflow steps',0,0,'2026-08-15 22:00:27',1),(3,'Finance Officer','Handles payouts and contributions',1,0,'2026-08-15 22:00:27',1),(4,'Records Manager','Owns retention schedules and ACL exceptions',1,1,'2026-08-15 22:00:27',1),(5,'System Administrator','Full system configuration access',1,1,'2026-08-15 22:00:27',1),(6,'Internal Auditor','Read-only access to audit trail and reports',1,0,'2026-08-15 22:00:27',1);
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `system_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `system_settings` (
  `setting_key` varchar(80) NOT NULL,
  `setting_value` varchar(500) DEFAULT NULL,
  `description` varchar(255) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`setting_key`),
  KEY `ix_system_settings_company` (`company_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `system_settings` WRITE;
/*!40000 ALTER TABLE `system_settings` DISABLE KEYS */;
INSERT INTO `system_settings` VALUES ('active_storage_provider','aws_s3','Default cloud storage provider for new uploads','2026-08-20 16:52:10',1),('active_watermark_template_id','1',NULL,'2026-09-24 00:01:22',1),('audit_chain_anchor_hash',NULL,'Hash of the last audit entry removed by retention — where hash-chain verification starts. Managed automatically.','2026-09-24 00:24:38',1),('audit_retention_days','0','How many days audit entries are kept (0 = forever, otherwise at least 90). Older entries are deleted daily.','2026-09-24 00:48:04',1),('backup_schedule_enabled','false','Run an automatic nightly database backup','2026-08-20 16:52:10',1),('backup_schedule_hour','2','Hour of day (0-23, server local time) the automatic nightly backup runs','2026-08-20 16:52:10',1),('bulk_export_limit','500','Block bulk export above this many records without override','2026-08-20 16:52:10',1),('confidential_reason_required','true','Confidential records require a stated reason to open','2026-08-20 16:52:10',1),('license_key','7a8b892a-8813-4c91-966e-d6685b73d30b','The license key this deployment was activated with — verified live against DocSecure\'s licensing platform on every check','2026-09-23 23:15:07',1),('redact_bank_numbers','true','Mask bank account numbers for non-Finance roles','2026-08-20 16:52:10',1),('storage_capacity_bytes','107374182400','Total provisioned storage capacity in bytes, shown on the Dashboard (default 100 GB)','2026-08-20 16:52:10',1),('storage_capacity_bytes_aws_s3','0','Provisioned capacity in bytes of the AWS S3 storage location, shown on the Dashboard (0 = not set)','2026-09-23 21:10:11',1),('storage_capacity_bytes_azure_blob','0','Provisioned capacity in bytes of the Azure Blob storage location, shown on the Dashboard (0 = not set)','2026-09-23 21:10:11',1),('storage_capacity_bytes_gcp_storage','0','Provisioned capacity in bytes of the Google Cloud Storage location, shown on the Dashboard (0 = not set)','2026-09-23 21:10:11',1),('storage_capacity_bytes_local','0','Capacity in bytes of the Local disk storage location, shown on the Dashboard (0 = use the disk\'s own size)','2026-09-23 21:10:11',1),('watermark_downloads','false','Watermark every download with user and timestamp','2026-09-23 23:20:34',1);
/*!40000 ALTER TABLE `system_settings` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_mfa_methods`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_mfa_methods` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_method` (`user_id`,`method_type`),
  KEY `ix_user_mfa_methods_company` (`company_id`),
  CONSTRAINT `fk_mfa_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=27 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_mfa_methods` WRITE;
/*!40000 ALTER TABLE `user_mfa_methods` DISABLE KEYS */;
INSERT INTO `user_mfa_methods` VALUES (13,10,'totp','OJHDYODUMISSSUZIKJDUE5TCPVSSUZ2G',NULL,NULL,NULL,NULL,NULL,1,1,'2026-08-17 12:38:43',1),(14,10,'backup_codes',NULL,NULL,NULL,NULL,NULL,'[\"$2a$10$WplcT8v17Ka14V9fe0IQ7uhbU2vaBPgEpxWSmo0LmzUGi/Li6HFhC\",\"$2a$10$pddrneAPKUVtSoaCcLk/PONU3CW2bngXWwRvegZIojGVjgD7MIgi.\",\"$2a$10$9kf/y/Mz7tWaFtHYSJ9wiuQNlPTyYZY.B6RxEuk7nLer2V9cbTVUO\",\"$2a$10$nyp5pHkaOHmQ6.9SNIWpmO0csuQwixLEHxm6bc.0K1goPPifum/ay\",\"$2a$10$/B9IgQYbMxzfx32vca1vSuYuGNmIOJeTYz5yTYKWC6O.hT8GMNg96\",\"$2a$10$vPIiHTXIJYeUH62Z08VveuqI5fitX/7A9YPXyQ0k5pntNAK1./ZUe\",\"$2a$10$lChPIzcFWe3lfee30a0VG.ccINaIkhsNwFX.rez6iFEsmuHXhNaXK\",\"$2a$10$lmyN9bfrHuDYy4F2i1UllugXv/xZOyxpWjicT.RVClQg/F2D2pG7.\"]',0,1,'2026-08-17 12:38:51',1);
/*!40000 ALTER TABLE `user_mfa_methods` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_preferences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_preferences` (
  `user_id` int(10) unsigned NOT NULL,
  `theme_mode` enum('system','light','dark') NOT NULL DEFAULT 'system',
  `density` enum('comfortable','compact') NOT NULL DEFAULT 'comfortable',
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`user_id`),
  KEY `ix_user_preferences_company` (`company_id`),
  CONSTRAINT `fk_prefs_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `user_preferences` WRITE;
/*!40000 ALTER TABLE `user_preferences` DISABLE KEYS */;
INSERT INTO `user_preferences` VALUES (10,'light','comfortable','2026-08-20 16:52:11',1);
/*!40000 ALTER TABLE `user_preferences` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `user_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_sessions` (
  `id` char(36) NOT NULL,
  `user_id` int(10) unsigned NOT NULL,
  `refresh_token_hash` char(64) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `mfa_satisfied` tinyint(1) NOT NULL DEFAULT 0,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_session_user` (`user_id`),
  KEY `ix_user_sessions_company` (`company_id`),
  CONSTRAINT `fk_session_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `user_id` int(10) unsigned NOT NULL,
  `provider` enum('google','microsoft','active_directory') NOT NULL,
  `provider_user_id` varchar(190) NOT NULL,
  `provider_email` varchar(190) DEFAULT NULL,
  `raw_profile_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`raw_profile_json`)),
  `linked_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_provider_identity` (`company_id`,`provider`,`provider_user_id`),
  KEY `fk_social_user` (`user_id`),
  CONSTRAINT `fk_social_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_company_email` (`company_id`,`email`),
  UNIQUE KEY `uq_users_company_staff_number` (`company_id`,`staff_number`),
  KEY `fk_users_role` (`role_id`),
  KEY `fk_users_department` (`department_id`),
  CONSTRAINT `fk_users_department` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  CONSTRAINT `fk_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (7,NULL,'System Intake','system.intake@pspf.local',NULL,NULL,1,NULL,0,0,0,0,NULL,NULL,NULL,NULL,'2026-08-16 22:54:43','2026-08-20 16:52:03',1),(10,NULL,'Celimpihlo Dlamini','admin@test.com','+26876908653','$2a$12$aweH4PExdCNO.X2trkKHTO6m/oe35MYmK/KOQPn0rgXoTJrmymwFy',5,4,1,0,0,1,NULL,'2026-09-23 23:16:33','::ffff:127.0.0.1','2026-08-17 12:23:32','2026-08-17 12:23:32','2026-09-23 23:16:33',1);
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
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `watermark_templates` WRITE;
/*!40000 ALTER TABLE `watermark_templates` DISABLE KEYS */;
INSERT INTO `watermark_templates` VALUES (1,1,'Internal Document','Internal Only',10,'2026-09-24 00:01:20');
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
  `instance_id` bigint(20) unsigned NOT NULL,
  `step_id` int(10) unsigned NOT NULL,
  `approver_id` int(10) unsigned NOT NULL,
  `decision` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `comment` varchar(500) DEFAULT NULL,
  `decided_at` datetime DEFAULT NULL,
  `escalated_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_appr_instance` (`instance_id`),
  KEY `fk_appr_step` (`step_id`),
  KEY `fk_appr_user` (`approver_id`),
  KEY `ix_workflow_approvals_company` (`company_id`),
  CONSTRAINT `fk_appr_instance` FOREIGN KEY (`instance_id`) REFERENCES `document_workflow_instances` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_appr_step` FOREIGN KEY (`step_id`) REFERENCES `workflow_steps` (`id`),
  CONSTRAINT `fk_appr_user` FOREIGN KEY (`approver_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
  `workflow_id` int(10) unsigned NOT NULL,
  `step_order` smallint(5) unsigned NOT NULL,
  `step_name` varchar(150) NOT NULL,
  `role_id` int(10) unsigned NOT NULL,
  `assignee_user_id` int(10) unsigned DEFAULT NULL,
  `sla_days` smallint(5) unsigned NOT NULL DEFAULT 2,
  `escalation_role_id` int(10) unsigned DEFAULT NULL,
  `sub_workflow_id` int(10) unsigned DEFAULT NULL,
  `company_id` int(10) unsigned NOT NULL,
  `requires_signature` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_wf_step_order` (`workflow_id`,`step_order`),
  KEY `fk_wfs_role` (`role_id`),
  KEY `fk_wfs_esc_role` (`escalation_role_id`),
  KEY `fk_wfs_subwf` (`sub_workflow_id`),
  KEY `ix_workflow_steps_company` (`company_id`),
  KEY `fk_wfs_assignee` (`assignee_user_id`),
  CONSTRAINT `fk_wfs_assignee` FOREIGN KEY (`assignee_user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_wfs_esc_role` FOREIGN KEY (`escalation_role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_wfs_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_wfs_subwf` FOREIGN KEY (`sub_workflow_id`) REFERENCES `workflows` (`id`),
  CONSTRAINT `fk_wfs_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflow_steps` WRITE;
/*!40000 ALTER TABLE `workflow_steps` DISABLE KEYS */;
INSERT INTO `workflow_steps` VALUES (1,1,1,'Registry check',1,NULL,1,NULL,NULL,1,0),(2,1,2,'Manager authorisation',2,NULL,2,NULL,NULL,1,0),(4,3,1,'Finance sign-off',3,NULL,2,NULL,NULL,1,0),(5,4,1,'Manager review',2,NULL,2,NULL,NULL,1,0),(6,4,2,'Finance verification',1,NULL,2,NULL,3,1,0),(7,5,1,'Review',2,NULL,2,NULL,NULL,1,0);
/*!40000 ALTER TABLE `workflow_steps` ENABLE KEYS */;
UNLOCK TABLES;
DROP TABLE IF EXISTS `workflows`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workflows` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(150) NOT NULL,
  `trigger_doc_type_id` int(10) unsigned DEFAULT NULL,
  `trigger_folder_id` int(10) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) unsigned NOT NULL,
  `schedule_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `schedule_target_document_id` int(10) unsigned DEFAULT NULL,
  `schedule_start_at` datetime DEFAULT NULL,
  `schedule_recurrence` enum('once','daily','weekly','monthly','yearly') DEFAULT NULL,
  `schedule_end_at` datetime DEFAULT NULL,
  `schedule_next_run_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_wf_doctype` (`trigger_doc_type_id`),
  KEY `fk_wf_folder` (`trigger_folder_id`),
  KEY `fk_wf_creator` (`created_by`),
  KEY `ix_workflows_company` (`company_id`),
  KEY `fk_wf_schedule_doc` (`schedule_target_document_id`),
  KEY `ix_wf_schedule_due` (`schedule_enabled`,`schedule_next_run_at`),
  CONSTRAINT `fk_wf_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_wf_doctype` FOREIGN KEY (`trigger_doc_type_id`) REFERENCES `document_types` (`id`),
  CONSTRAINT `fk_wf_folder` FOREIGN KEY (`trigger_folder_id`) REFERENCES `folders` (`id`),
  CONSTRAINT `fk_wf_schedule_doc` FOREIGN KEY (`schedule_target_document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

LOCK TABLES `workflows` WRITE;
/*!40000 ALTER TABLE `workflows` DISABLE KEYS */;
INSERT INTO `workflows` VALUES (1,'Retirement claim assessment',NULL,NULL,1,10,'2026-08-16 01:53:18',1,0,NULL,NULL,NULL,NULL,NULL),(3,'Finance Sign-off',NULL,NULL,1,10,'2026-08-17 10:58:38',1,0,NULL,NULL,NULL,NULL,NULL),(4,'Claim Approval',4,NULL,1,10,'2026-08-17 11:01:34',1,0,NULL,NULL,NULL,NULL,NULL),(5,'Smoke Test Workflow',NULL,NULL,1,10,'2026-08-20 19:19:51',1,0,NULL,NULL,NULL,NULL,NULL);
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

