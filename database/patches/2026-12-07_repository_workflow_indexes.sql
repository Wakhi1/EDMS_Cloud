-- =====================================================================
-- Patch 2026-12-07 (EDMS 1.3.2): indexes for the Repository's workflow
-- stage column and the new repository filters.
--
-- Indexes only: no tables, columns or data change, and nothing is removed.
-- 1.3.2 runs without this patch, but on a busy database the Repository
-- list (which now looks up each record's latest workflow run and who it
-- is waiting on) is much faster with it.
--
-- Idempotent (MariaDB 10.3+): ADD INDEX IF NOT EXISTS, so it is safe to
-- run more than once. Run it on the live database in phpMyAdmin
-- (select the database -> SQL tab -> paste -> Go), or:
--
--   mysql -u <user> -p <database> < 2026-12-07_repository_workflow_indexes.sql
-- =====================================================================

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
