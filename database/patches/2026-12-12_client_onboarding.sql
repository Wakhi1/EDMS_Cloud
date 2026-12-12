-- =====================================================================
-- MTN EDMS 1.5.0 — client onboarding checklists per client type
-- ---------------------------------------------------------------------
-- Each client type can name the checklists a new client of that type
-- starts with (e.g. Company → "KYC — Company"). Creating a client opens
-- them automatically; changing a client's type adds the new type's.
-- Idempotent (MariaDB 10.3+).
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
