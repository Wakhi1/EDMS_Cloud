-- =====================================================================
-- MTN EDMS 1.5.0 — database update from 1.4.0
-- ---------------------------------------------------------------------
-- Run on a database already updated to 1.4.0
-- (patches/2026-12-12_release_1.4.0.sql). Only adds a table and two
-- columns; safe to run more than once (MariaDB 10.3+). Take a backup first.
--
-- Optional, after this: data/kyc_business_accounts.sql loads the KYC
-- checklists from "KYC FOR BUSINESS ACCOUNTS" (data, editable later in
-- Settings → Clients).
-- =====================================================================


CREATE TABLE IF NOT EXISTS `client_type_checklists` (
  `client_type_id` int(10) UNSIGNED NOT NULL,
  `checklist_type_id` int(10) UNSIGNED NOT NULL,
  PRIMARY KEY (`client_type_id`, `checklist_type_id`),
  KEY `ix_ctc_checklist` (`checklist_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- ---------------------------------------------------------------------
-- Workflow: administrators may decide a step on the approver's behalf.
-- decided_by is who actually decided; is_override marks those decisions.
-- ---------------------------------------------------------------------
ALTER TABLE `workflow_approvals`
  ADD COLUMN IF NOT EXISTS `decided_by` int(10) UNSIGNED DEFAULT NULL AFTER `decided_at`,
  ADD COLUMN IF NOT EXISTS `is_override` tinyint(1) NOT NULL DEFAULT 0 AFTER `decided_by`;
