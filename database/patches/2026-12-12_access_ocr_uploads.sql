-- =====================================================================
-- Patch 2026-12-12 (b): explicit access, background OCR, resumable uploads.
--
--   * document_acl grants can name a department (everyone in it), besides
--     a user or a group.
--   * ocr_jobs: OCR runs in the background, one job per record version,
--     with page progress — for uploads and for "Run OCR" on existing
--     records.
--   * upload_sessions: big files are uploaded in chunks that can be resumed
--     after a dropped connection, then registered by their upload id.
--   * Settings: OCR at upload on/off, manual "Run OCR" on/off, the largest
--     upload allowed.
--
-- Idempotent (MariaDB 10.3+), safe to run more than once. The same block
-- is appended to database/mtn_edms.sql.
--
--   mysql -u <user> -p <database> < database/patches/2026-12-12_access_ocr_uploads.sql
--   (or: node backend/scripts/migrate-access-ocr-uploads.js)
-- =====================================================================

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
