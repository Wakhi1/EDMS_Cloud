-- =====================================================================
-- KYC checklists for business accounts / wallets (MTN)
-- ---------------------------------------------------------------------
-- Source: "KYC FOR BUSINESS ACCOUNTS.docx". This is DATA, not code: run it
-- once to load the checklists, then change them any time in
-- Settings → Clients → Checklist types / Client types.
--
-- What it does (company @company_id, default 1):
--   * the client types the document names are added where missing
--     (types that already exist keep their settings);
--   * one checklist type per section of the document, with its items
--     (Mandatory unless the document says "where applicable" / "other");
--   * each client type is linked to its checklist, so a new client of
--     that type starts with it.
--
-- Safe to run more than once: nothing is duplicated, and items already
-- present (same label) are left as they are.
--
-- AFTER RUNNING: in Settings → Clients → Checklist types, set each
-- checklist's repository document type and folder (where the uploads are
-- filed). Uploads are refused until that is set.
--
-- Run AFTER patches/2026-12-12_client_onboarding.sql, and after Clients
-- has been opened once (that creates the starter client types).
-- =====================================================================

SET NAMES utf8mb4;
SET NAMES utf8mb4;
SET @company_id := 1;

-- ── Client types the document uses (existing ones are left as they are)
INSERT IGNORE INTO client_types (company_id, name, category, description, sort_order) VALUES
  (@company_id, 'Stokvel', 'organisation', 'Savings club / stokvel', 20),
  (@company_id, 'Cooperative / Association', 'organisation', 'Cooperatives and associations', 21),
  (@company_id, 'School', 'organisation', 'Pre-schools, primary and secondary schools', 22),
  (@company_id, 'Sports team', 'organisation', 'Clubs and teams affiliated to a recognised body', 23),
  (@company_id, 'Company', 'organisation', 'Registered companies', 10),
  (@company_id, 'Agent', 'individual', 'Agents', 11),
  (@company_id, 'Sole proprietor', 'individual', 'Sole traders', 12),
  (@company_id, 'Partnership', 'organisation', 'Partnerships', 13),
  (@company_id, 'Trust', 'organisation', 'Trusts', 14),
  (@company_id, 'Church', 'organisation', 'Churches', 15),
  (@company_id, 'NGO / Non-profit', 'organisation', 'Non-profit organisations', 16);

-- The new types ask for the same contact identifiers as other organisations.
INSERT IGNORE INTO client_type_identifiers (client_type_id, identifier_type_id, is_required)
SELECT ct.id, it.id, 0
  FROM client_types ct
  JOIN client_identifier_types it ON it.company_id = ct.company_id AND it.name IN ('Registration no.', 'Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.')
 WHERE ct.company_id = @company_id AND ct.name IN ('Stokvel', 'Cooperative / Association', 'School', 'Sports team');

-- ── Checklist types ─────────────────────────────────────────────────
INSERT IGNORE INTO checklist_types (company_id, name, description, naming_pattern, sanitize_names) VALUES
  (@company_id, 'KYC — Company', 'KYC for business accounts / wallets: companies', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Sole trader / Agent', 'KYC for business accounts / wallets: sole traders and agents', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Stokvel', 'KYC for business accounts / wallets: stokvels', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Cooperative / Association', 'KYC for business accounts / wallets: cooperatives and associations', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — School', 'KYC for business accounts / wallets: schools', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Partnership', 'KYC for business accounts / wallets: partnerships', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Trust wallet', 'KYC for business accounts / wallets: trusts', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Church', 'KYC for business accounts / wallets: churches', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — NGO / Non-profit', 'KYC for business accounts / wallets: non-profit organisations', '{client_name}_{client_code}_{document_type}', 1),
  (@company_id, 'KYC — Sports team', 'KYC for business accounts / wallets: sports teams', '{client_name}_{client_code}_{document_type}', 1);

-- ── Items ───────────────────────────────────────────────────────────
-- (checklist, order, label, description, mandatory)
DROP TEMPORARY TABLE IF EXISTS tmp_kyc_items;
CREATE TEMPORARY TABLE tmp_kyc_items (
  checklist varchar(150) NOT NULL,
  sort_order int NOT NULL,
  label varchar(190) NOT NULL,
  description varchar(500) DEFAULT NULL,
  is_mandatory tinyint(1) NOT NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

SET @por := 'Electricity bill, water bill, lease agreement, SPTC telephone bill or letter from Umphakatsi';

INSERT INTO tmp_kyc_items VALUES
  ('KYC — Company', 1, 'Memorandum and Articles of Association', NULL, 1),
  ('KYC — Company', 2, 'Resolution to open account', NULL, 1),
  ('KYC — Company', 3, 'Certificate of Incorporation', NULL, 1),
  ('KYC — Company', 4, 'TIN number / Tax Clearance Certificate', NULL, 1),
  ('KYC — Company', 5, 'Trading Licence', NULL, 1),
  ('KYC — Company', 6, 'Form J', NULL, 1),
  ('KYC — Company', 7, 'Form C', NULL, 1),
  ('KYC — Company', 8, 'Lease agreement for company premises or proof of physical address', 'Lease agreement where applicable, otherwise proof of the entity''s physical address', 0),
  ('KYC — Company', 9, 'Proof of residence for directors (over 25% shareholding)', @por, 1),
  ('KYC — Company', 10, 'National identity documents of all directors', NULL, 1),

  ('KYC — Sole trader / Agent', 1, 'Trading Licence', NULL, 1),
  ('KYC — Sole trader / Agent', 2, 'Proof of physical address of the business', 'Permit from town council or letter from Umphakatsi', 1),
  ('KYC — Sole trader / Agent', 3, 'Proof of physical address of the sole trader / agent', 'Electricity bill, water bill, lease agreement or SPTC telephone bill', 1),
  ('KYC — Sole trader / Agent', 4, 'National identity document', NULL, 1),

  ('KYC — Stokvel', 1, 'Constitution', NULL, 1),
  ('KYC — Stokvel', 2, 'Minutes / resolution to open account', 'Minutes of the meeting where the decision to open an account was taken', 1),
  ('KYC — Stokvel', 3, 'KYC for signatories (minimum 3)', 'ID document and proof of physical address for each signatory: electricity bill, water bill or letter from Umphakatsi', 1),
  ('KYC — Stokvel', 4, 'Source of funds', 'Contributions from members', 1),

  ('KYC — Cooperative / Association', 1, 'Constitution / By-laws', NULL, 1),
  ('KYC — Cooperative / Association', 2, 'Commissioner of Co-operatives certificate', NULL, 1),
  ('KYC — Cooperative / Association', 3, 'Proof of registration with FSRA', NULL, 1),
  ('KYC — Cooperative / Association', 4, 'Minutes / resolution to open account', NULL, 1),
  ('KYC — Cooperative / Association', 5, 'Proof of address of the co-operative', NULL, 1),
  ('KYC — Cooperative / Association', 6, 'Proof of physical address of signatories', @por, 1),
  ('KYC — Cooperative / Association', 7, 'National identity documents of signatories', NULL, 1),

  ('KYC — School', 1, 'Letter from the Regional Education Office (REO)', 'For pre-schools and primary schools', 1),
  ('KYC — School', 2, 'School committee constitution', NULL, 1),
  ('KYC — School', 3, 'Minutes / resolution to open account', NULL, 1),
  ('KYC — School', 4, 'Proof of physical address of the school', 'Water bill, electricity bill or letter from Umphakatsi', 1),
  ('KYC — School', 5, 'National identity documents of signatories', NULL, 1),
  ('KYC — School', 6, 'Proof of residence of signatories', @por, 1),

  ('KYC — Partnership', 1, 'Constitution or Deed of Partnership', NULL, 1),
  ('KYC — Partnership', 2, 'Partnership resolution for account opening', NULL, 1),
  ('KYC — Partnership', 3, 'Proof of physical address of the entity', NULL, 1),
  ('KYC — Partnership', 4, 'Proof of residence of signatories / partners', @por, 1),
  ('KYC — Partnership', 5, 'National identity documents of signatories / partners', NULL, 1),

  ('KYC — Trust wallet', 1, 'Deed of Trust (full document)', NULL, 1),
  ('KYC — Trust wallet', 2, 'Minutes', NULL, 1),
  ('KYC — Trust wallet', 3, 'Resolution to open account (authorised signatories)', NULL, 1),
  ('KYC — Trust wallet', 4, 'KYC for all authorised signatories', 'ID documents and proof of physical address: water bill, electricity bill or letter from Umphakatsi', 1),

  ('KYC — Church', 1, 'Church constitution', NULL, 1),
  ('KYC — Church', 2, 'Resolution to open Mobile Money account', NULL, 1),
  ('KYC — Church', 3, 'Proof of physical address of the church', 'Letter from city council or Umphakatsi (depending on location), water bill, electricity bill or SPTC telephone bill', 1),
  ('KYC — Church', 4, 'Proof of residence of signatories', @por, 1),
  ('KYC — Church', 5, 'National identity documents of signatories', NULL, 1),

  ('KYC — NGO / Non-profit', 1, 'Constitution', NULL, 1),
  ('KYC — NGO / Non-profit', 2, 'Minutes / resolution to open account', NULL, 1),
  ('KYC — NGO / Non-profit', 3, 'Proof of physical address of the NGO', NULL, 1),
  ('KYC — NGO / Non-profit', 4, 'Proof of residence of signatories', @por, 1),
  ('KYC — NGO / Non-profit', 5, 'National identity documents of signatories', NULL, 1),
  ('KYC — NGO / Non-profit', 6, 'Other applicable documents', NULL, 0),

  ('KYC — Sports team', 1, 'Constitution', NULL, 1),
  ('KYC — Sports team', 2, 'Affiliation letter from a recognised body', 'e.g. Football Association', 1),
  ('KYC — Sports team', 3, 'Minutes / resolution to open account', NULL, 1),
  ('KYC — Sports team', 4, 'Proof of residence of signatories', @por, 1),
  ('KYC — Sports team', 5, 'National identity documents of signatories', NULL, 1);

INSERT INTO checklist_type_items (company_id, checklist_type_id, label, description, is_mandatory, sort_order)
SELECT @company_id, t.id, k.label, k.description, k.is_mandatory, k.sort_order
  FROM tmp_kyc_items k
  JOIN checklist_types t ON t.company_id = @company_id AND t.name = k.checklist
 WHERE NOT EXISTS (
   SELECT 1 FROM checklist_type_items i
    WHERE i.checklist_type_id = t.id AND i.label = k.label AND i.retired_at IS NULL
 );

DROP TEMPORARY TABLE tmp_kyc_items;

-- ── Client type → checklist ─────────────────────────────────────────
INSERT IGNORE INTO client_type_checklists (client_type_id, checklist_type_id)
SELECT ct.id, t.id
  FROM (
    SELECT 'Company' AS client_type, 'KYC — Company' AS checklist
    UNION ALL SELECT 'Agent', 'KYC — Sole trader / Agent'
    UNION ALL SELECT 'Sole proprietor', 'KYC — Sole trader / Agent'
    UNION ALL SELECT 'Stokvel', 'KYC — Stokvel'
    UNION ALL SELECT 'Cooperative / Association', 'KYC — Cooperative / Association'
    UNION ALL SELECT 'School', 'KYC — School'
    UNION ALL SELECT 'Partnership', 'KYC — Partnership'
    UNION ALL SELECT 'Trust', 'KYC — Trust wallet'
    UNION ALL SELECT 'Church', 'KYC — Church'
    UNION ALL SELECT 'NGO / Non-profit', 'KYC — NGO / Non-profit'
    UNION ALL SELECT 'Sports team', 'KYC — Sports team'
  ) m
  JOIN client_types ct ON ct.company_id = @company_id AND ct.name = m.client_type
  JOIN checklist_types t ON t.company_id = @company_id AND t.name = m.checklist;

-- Existing clients of those types get their checklist too.
INSERT IGNORE INTO client_checklists (company_id, client_id, checklist_type_id)
SELECT c.company_id, c.id, l.checklist_type_id
  FROM crm_clients c
  JOIN client_type_checklists l ON l.client_type_id = c.client_type_id
 WHERE c.company_id = @company_id;
