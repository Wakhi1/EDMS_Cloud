-- =====================================================================
-- Migration: client self-service portal + license applications
-- Adds a third, fully separate identity space (client_accounts —
-- prospective/existing customers, distinct from platform_admins and
-- tenant `users`) plus the license_applications intake queue platform
-- admins review to approve/reject. Idempotent: every statement uses
-- IF NOT EXISTS, safe to re-run.
--
--   mysql -u root -p pspf_edms < database/migrations/002_client_portal.sql
-- =====================================================================

USE `pspf_edms`;

CREATE TABLE IF NOT EXISTS `client_accounts` (
  `id`                    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `email`                 VARCHAR(190) NOT NULL UNIQUE,
  `password_hash`         VARCHAR(255) NOT NULL,
  `full_name`             VARCHAR(150) NOT NULL,
  `phone`                 VARCHAR(30) NULL,
  `company_id`            INT UNSIGNED NULL,   -- set once an application is approved and the company exists
  `is_active`             TINYINT(1) NOT NULL DEFAULT 1,
  `failed_login_attempts` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  `last_login_at`         DATETIME NULL,
  `last_login_ip`         VARCHAR(45) NULL,
  `created_at`            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_client_account_company` FOREIGN KEY (`company_id`) REFERENCES `companies`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS `client_account_sessions` (
  `id`                 CHAR(36) PRIMARY KEY,
  `client_account_id`  INT UNSIGNED NOT NULL,
  `refresh_token_hash` CHAR(64) NOT NULL,
  `user_agent`         VARCHAR(255) NULL,
  `ip_address`         VARCHAR(45) NULL,
  `expires_at`         DATETIME NOT NULL,
  `revoked_at`         DATETIME NULL,
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_casession_account` FOREIGN KEY (`client_account_id`) REFERENCES `client_accounts`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- One row per submitted application. Company identity + branding +
-- requested license metadata live here until a platform admin approves
-- (which provisions the real `companies` + `licenses` rows and copies
-- these fields over) or rejects it.
CREATE TABLE IF NOT EXISTS `license_applications` (
  `id`                            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `client_account_id`             INT UNSIGNED NOT NULL,
  -- Company identity
  `company_name`                  VARCHAR(190) NOT NULL,
  `registration_no`               VARCHAR(80) NULL,
  `tax_id`                        VARCHAR(80) NULL,
  `contact_name`                  VARCHAR(150) NOT NULL,
  `contact_email`                 VARCHAR(190) NOT NULL,
  `contact_phone`                 VARCHAR(30) NULL,
  -- Branding assets (requested — copied onto companies.* on approval)
  `logo_provider`                 VARCHAR(30) NULL,
  `logo_object_key`               VARCHAR(500) NULL,
  `logo_content_type`             VARCHAR(120) NULL,
  `favicon_provider`              VARCHAR(30) NULL,
  `favicon_object_key`            VARCHAR(500) NULL,
  `favicon_content_type`          VARCHAR(120) NULL,
  `theme_primary_color`           CHAR(7) NULL,
  `theme_secondary_color`         CHAR(7) NULL,
  `theme_accent_color`            CHAR(7) NULL,
  `custom_domain`                 VARCHAR(190) NULL,
  -- Requested license metadata
  `requested_license_type`        ENUM('trial','standard','enterprise') NOT NULL DEFAULT 'trial',
  `requested_max_users`           INT UNSIGNED NULL,
  `requested_storage_quota_bytes` BIGINT UNSIGNED NULL,
  `requested_modules_json`        JSON NULL,
  `message`                       TEXT NULL,
  -- Review / outcome
  `status`                        ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `decision_reason`               VARCHAR(500) NULL,
  `reviewed_by`                   INT UNSIGNED NULL,
  `reviewed_at`                   DATETIME NULL,
  `company_id`                    INT UNSIGNED NULL,
  `license_id`                    INT UNSIGNED NULL,
  `created_at`                    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `fk_la_client`   FOREIGN KEY (`client_account_id`) REFERENCES `client_accounts`(`id`),
  CONSTRAINT `fk_la_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `platform_admins`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_la_company`  FOREIGN KEY (`company_id`) REFERENCES `companies`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_la_license`  FOREIGN KEY (`license_id`) REFERENCES `licenses`(`id`) ON DELETE SET NULL,
  INDEX `ix_la_status` (`status`),
  INDEX `ix_la_client` (`client_account_id`)
) ENGINE=InnoDB;
