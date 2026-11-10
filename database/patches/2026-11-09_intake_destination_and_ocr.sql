-- Patch: a destination Repository folder per local-agent API key, and the
-- OCR / NAPS2 scanning settings (Settings -> OCR & scanning).
--
-- Source of truth is database/pspf_edms_schema.sql (already updated) and
-- backend/scripts/migrate-intake-destination-and-ocr.js (the idempotent Node
-- version of this same patch). The INSERTs are safe to run more than once
-- (INSERT IGNORE); if the ALTER errors with "Duplicate column name", it has
-- already been applied — skip it.

ALTER TABLE `api_keys`
  ADD COLUMN `default_folder_id` INT UNSIGNED NULL AFTER `scope`,
  ADD CONSTRAINT `fk_apikey_folder` FOREIGN KEY (`default_folder_id`) REFERENCES `folders`(`id`) ON DELETE SET NULL;

-- Audit entries written without a company (logAudit now derives it from the
-- acting user): the Audit Trail is filtered by company, so backfill them.
-- company_id is not part of the hash chain, so verification is unaffected.
UPDATE `audit_log` a JOIN `users` u ON u.id = a.user_id SET a.company_id = u.company_id WHERE a.company_id IS NULL;

INSERT IGNORE INTO `system_settings` (`setting_key`, `company_id`, `setting_value`, `description`) VALUES
('ocr_engine', 1, 'builtin', 'Default OCR engine: builtin (Tesseract on the server) or naps2 (NAPS2 OCR at scan time, and on the server when NAPS2 is installed there)'),
('ocr_language', 1, 'eng', 'OCR language code(s), e.g. eng or eng+por'),
('scan_bridge_url', 1, 'http://127.0.0.1:7820', 'Address of the NAPS2 scan bridge on each scanning PC (see /local-agent)');
