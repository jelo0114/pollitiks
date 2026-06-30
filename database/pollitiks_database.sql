-- =============================================================================
-- POLLITIKS · Barangay Banca-Banca Polling System
-- MySQL / MariaDB schema + seed data
--
-- Compatible with:
--   • XAMPP (phpMyAdmin → Import, or mysql CLI)
--   • InfinityFree (MySQL Databases → phpMyAdmin → Import)
--
-- XAMPP quick start:
--   1. Open phpMyAdmin → http://localhost/phpmyadmin
--   2. Import this file OR paste in SQL tab
--
-- InfinityFree quick start:
--   1. Create database in control panel (note the full name, e.g. if0_12345678_pollitiks)
--   2. Replace `pollitiks_db` below with YOUR database name OR create DB first then remove CREATE DATABASE line
--   3. Import via phpMyAdmin
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
SET SQL_MODE = 'NO_AUTO_VALUE_ON_ZERO';

-- ---------------------------------------------------------------------------
-- DATABASE (skip CREATE on InfinityFree if DB already exists — use USE only)
-- ---------------------------------------------------------------------------
-- CREATE DATABASE IF NOT EXISTS `pollitiks_db`
--   CHARACTER SET utf8mb4
--   COLLATE utf8mb4_unicode_ci;

-- USE `pollitiks_db`;

-- ---------------------------------------------------------------------------
-- DROP (re-import clean)
-- ---------------------------------------------------------------------------
DROP TABLE IF EXISTS `feedback_replies`;
DROP TABLE IF EXISTS `poll_responses`;
DROP TABLE IF EXISTS `poll_candidates`;
DROP TABLE IF EXISTS `polls`;
DROP TABLE IF EXISTS `announcements`;
DROP TABLE IF EXISTS `user_settings`;
DROP TABLE IF EXISTS `user_sessions`;
DROP TABLE IF EXISTS `landmarks`;
DROP TABLE IF EXISTS `puroks`;
DROP TABLE IF EXISTS `system_settings`;
DROP TABLE IF EXISTS `users`;

-- ---------------------------------------------------------------------------
-- USERS  (index.html → Login & Register)
-- Fields: voterId, fullname, email, age, purok, password, role, dateRegistered
-- ---------------------------------------------------------------------------
CREATE TABLE `users` (
  `id`              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `voter_id`        VARCHAR(50)  NOT NULL,
  `fullname`        VARCHAR(150) NOT NULL,
  `email`           VARCHAR(150) NOT NULL,
  `age`             TINYINT UNSIGNED NOT NULL,
  `purok`           VARCHAR(50)  NOT NULL,
  `password_hash`   VARCHAR(255) NOT NULL COMMENT 'Use PHP password_hash(); demo uses plain for migration',
  `role`            ENUM('admin','respondent') NOT NULL DEFAULT 'respondent',
  `date_registered` DATE NOT NULL,
  `created_at`      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_users_voter_id` (`voter_id`),
  UNIQUE KEY `uk_users_email` (`email`),
  KEY `idx_users_role` (`role`),
  KEY `idx_users_purok` (`purok`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- PUROKS  (Register dropdown + Heatmap + vote analytics)
-- ---------------------------------------------------------------------------
CREATE TABLE `puroks` (
  `id`           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`         VARCHAR(50)  NOT NULL,
  `label`        VARCHAR(100) NULL COMMENT 'Display label e.g. Purok 1 - Riverside',
  `description`  VARCHAR(150) NULL,
  `center_lat`   DECIMAL(10,7) NULL,
  `center_lng`   DECIMAL(10,7) NULL,
  `bounds_sw_lat` DECIMAL(10,7) NULL,
  `bounds_sw_lng` DECIMAL(10,7) NULL,
  `bounds_ne_lat` DECIMAL(10,7) NULL,
  `bounds_ne_lng` DECIMAL(10,7) NULL,
  `border_color` VARCHAR(20)  NULL,
  `fill_color`   VARCHAR(30)  NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_puroks_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- POLLS  (admin_dashboard.html → Create Poll)
-- ---------------------------------------------------------------------------
CREATE TABLE `polls` (
  `id`               VARCHAR(50)  NOT NULL,
  `title`            VARCHAR(255) NOT NULL,
  `position`         ENUM('kapitan','kagawad','SK','SK Kagawad') NOT NULL,
  `question`         TEXT NOT NULL,
  `created_at`       DATE NOT NULL,
  `expiration_date`  DATE NULL,
  `enable_comments`  TINYINT(1) NOT NULL DEFAULT 1,
  `active`           TINYINT(1) NOT NULL DEFAULT 1,
  `ended`            TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_polls_active` (`active`, `ended`),
  KEY `idx_polls_position` (`position`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- POLL CANDIDATES  (choices + party list + photo + color)
-- ---------------------------------------------------------------------------
CREATE TABLE `poll_candidates` (
  `id`              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `poll_id`         VARCHAR(50)  NOT NULL,
  `candidate_name`  VARCHAR(150) NOT NULL,
  `party_list`      VARCHAR(150) NOT NULL DEFAULT '',
  `photo`           LONGTEXT NULL COMMENT 'Base64 or URL',
  `choice_color`    VARCHAR(20)  NOT NULL DEFAULT '#1f6e5c',
  `sort_order`      TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_candidates_poll` (`poll_id`),
  CONSTRAINT `fk_candidates_poll`
    FOREIGN KEY (`poll_id`) REFERENCES `polls` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- POLL RESPONSES / VOTES  (respondent_dashboard.html → Submit Vote)
-- ---------------------------------------------------------------------------
CREATE TABLE `poll_responses` (
  `id`             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `poll_id`        VARCHAR(50)  NOT NULL,
  `respondent_id`  INT UNSIGNED NOT NULL,
  `choice`         VARCHAR(150) NOT NULL COMMENT 'Candidate name voted',
  `purok`          VARCHAR(50)  NOT NULL,
  `age`            TINYINT UNSIGNED NOT NULL,
  `comment`        TEXT NULL,
  `lat`            DECIMAL(10,7) NULL,
  `lng`            DECIMAL(10,7) NULL,
  `voted_at`       DATETIME NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_one_vote_per_poll` (`poll_id`, `respondent_id`),
  KEY `idx_responses_poll` (`poll_id`),
  KEY `idx_responses_purok` (`purok`),
  KEY `idx_responses_respondent` (`respondent_id`),
  CONSTRAINT `fk_responses_poll`
    FOREIGN KEY (`poll_id`) REFERENCES `polls` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_responses_user`
    FOREIGN KEY (`respondent_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ANNOUNCEMENTS  (notifications.html / respondent_notifications.html)
-- ---------------------------------------------------------------------------
CREATE TABLE `announcements` (
  `id`         VARCHAR(50)  NOT NULL,
  `title`      VARCHAR(255) NOT NULL,
  `content`    TEXT NOT NULL,
  `audience`   VARCHAR(50)  NOT NULL DEFAULT 'all' COMMENT 'all | Purok 1 | Purok 2 ...',
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_announcements_audience` (`audience`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- FEEDBACK REPLIES  (admin replies to vote comments)
-- ---------------------------------------------------------------------------
CREATE TABLE `feedback_replies` (
  `id`           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `feedback_id`  VARCHAR(100) NOT NULL COMMENT 'pollId_respondentId format from app',
  `poll_id`      VARCHAR(50)  NOT NULL,
  `respondent_id` INT UNSIGNED NULL,
  `reply`        TEXT NOT NULL,
  `reply_date`   DATETIME NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_feedback_id` (`feedback_id`),
  KEY `idx_replies_poll` (`poll_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- SYSTEM SETTINGS  (settings.html — admin)
-- ---------------------------------------------------------------------------
CREATE TABLE `system_settings` (
  `id`                      TINYINT UNSIGNED NOT NULL DEFAULT 1,
  `barangay_name`           VARCHAR(150) NOT NULL DEFAULT 'Barangay Banca-Banca',
  `municipality`            VARCHAR(100) NOT NULL DEFAULT 'San Rafael',
  `province`                VARCHAR(100) NOT NULL DEFAULT 'Bulacan',
  `maintenance_mode`        TINYINT(1) NOT NULL DEFAULT 0,
  `election_date`           DATE NULL,
  `campaign_start`          DATE NULL,
  `campaign_end`            DATE NULL,
  `allow_new_registrations` TINYINT(1) NOT NULL DEFAULT 1,
  `admin_name`              VARCHAR(150) NULL,
  `admin_email`             VARCHAR(150) NULL,
  `theme_mode`              VARCHAR(20)  NOT NULL DEFAULT 'light',
  `default_view`            VARCHAR(50)  NOT NULL DEFAULT 'home',
  `last_backup`             DATETIME NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- USER SETTINGS  (respondent_settings.html — per respondent)
-- ---------------------------------------------------------------------------
CREATE TABLE `user_settings` (
  `user_id`              INT UNSIGNED NOT NULL,
  `email_notifications`  TINYINT(1) NOT NULL DEFAULT 1,
  `push_notifications`   TINYINT(1) NOT NULL DEFAULT 0,
  `announcement_alerts`  TINYINT(1) NOT NULL DEFAULT 1,
  `reminder_time`        VARCHAR(10)  NOT NULL DEFAULT '1',
  `theme_mode`           VARCHAR(20)  NOT NULL DEFAULT 'light',
  `font_size`            VARCHAR(20)  NOT NULL DEFAULT 'medium',
  `language`             VARCHAR(20)  NOT NULL DEFAULT 'english',
  `data_collection`      TINYINT(1) NOT NULL DEFAULT 1,
  `show_vote_history`    TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`user_id`),
  CONSTRAINT `fk_user_settings_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- LANDMARKS  (heatmap.html)
-- ---------------------------------------------------------------------------
CREATE TABLE `landmarks` (
  `id`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`        VARCHAR(150) NOT NULL,
  `lat`         DECIMAL(10,7) NOT NULL,
  `lng`         DECIMAL(10,7) NOT NULL,
  `icon`        VARCHAR(20)  NOT NULL DEFAULT '🏛️',
  `description` VARCHAR(255) NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- USER SESSIONS  (for future PHP login API)
-- ---------------------------------------------------------------------------
CREATE TABLE `user_sessions` (
  `id`            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`       INT UNSIGNED NOT NULL,
  `session_token` VARCHAR(128) NOT NULL,
  `expires_at`    DATETIME NOT NULL,
  `created_at`    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_session_token` (`session_token`),
  KEY `idx_sessions_user` (`user_id`),
  CONSTRAINT `fk_sessions_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================================
-- SEED DATA (matches default localStorage in index.html & admin_dashboard.html)
-- Passwords stored as plain text for demo — replace with password_hash() in PHP
-- Demo login: admin@pollitiks.ph / admin123  |  demo@banca.ph / pass123
-- =============================================================================

INSERT INTO `puroks` (`name`, `label`, `description`, `center_lat`, `center_lng`, `bounds_sw_lat`, `bounds_sw_lng`, `bounds_ne_lat`, `bounds_ne_lng`, `border_color`, `fill_color`) VALUES
('Purok 1', 'Purok 1 - Riverside',  'Riverside Area',    15.0220000, 120.9180000, 15.0195000, 120.9150000, 15.0245000, 120.9210000, '#c44536', 'rgba(255,200,200,0.35)'),
('Purok 2', 'Purok 2 - Central',    'Central District',  15.0245000, 120.9205000, 15.0220000, 120.9175000, 15.0270000, 120.9235000, '#2c8c5e', 'rgba(200,255,210,0.35)'),
('Purok 3', 'Purok 3 - Silangan',   'Silangan Zone',     15.0190000, 120.9160000, 15.0165000, 120.9130000, 15.0215000, 120.9190000, '#2c6e8c', 'rgba(200,225,255,0.35)'),
('Purok 4', 'Purok 4 - Kanluran',   'Kanluran District', 15.0265000, 120.9250000, 15.0240000, 120.9220000, 15.0290000, 120.9280000, '#b89a2c', 'rgba(255,250,200,0.35)');

INSERT INTO `users` (`id`, `voter_id`, `fullname`, `email`, `age`, `purok`, `password_hash`, `role`, `date_registered`) VALUES
(1, 'ADMIN001', 'Barangay Administrator', 'admin@pollitiks.ph', 35, 'Purok 2', 'admin123',  'admin',      '2026-01-15'),
(2, 'RES-9876', 'Maria Santos',           'demo@banca.ph',      42, 'Purok 1', 'pass123',   'respondent', '2026-02-10'),
(3, 'RES-1234', 'Juan Dela Cruz',         'juan@banca.ph',      28, 'Purok 3', 'pass456',   'respondent', '2026-02-15'),
(4, 'RES-5678', 'Elena Reyes',            'elena@banca.ph',     35, 'Purok 2', 'pass789',   'respondent', '2026-03-01'),
(5, 'RES-9012', 'Ramon Cruz',             'ramon@banca.ph',     52, 'Purok 4', 'pass012',   'respondent', '2026-03-05');

INSERT INTO `polls` (`id`, `title`, `position`, `question`, `created_at`, `expiration_date`, `enable_comments`, `active`, `ended`) VALUES
('p1', 'Barangay Captain Election 2026', 'kapitan',
 'Who is your preferred Barangay Captain?', '2026-03-20', '2026-04-20', 1, 1, 0),
('p2', 'Kagawad Councilor Survey', 'kagawad',
 'Who is your preferred Barangay Kagawad?', '2026-03-21', '2026-04-15', 1, 1, 0);

INSERT INTO `poll_candidates` (`poll_id`, `candidate_name`, `party_list`, `photo`, `choice_color`, `sort_order`) VALUES
('p1', 'Luis Manzano',  'Independent', NULL, '#e63946', 0),
('p1', 'Angel Locsin',  'Independent', NULL, '#2a9d8f', 1),
('p2', 'Alice Reyes',   'Independent', NULL, '#9b59b6', 0),
('p2', 'Ben Cruz',      'Independent', NULL, '#3498db', 1),
('p2', 'Carol Dimagiba','Independent', NULL, '#e67e22', 2);

INSERT INTO `poll_responses` (`poll_id`, `respondent_id`, `choice`, `purok`, `age`, `comment`, `voted_at`) VALUES
('p1', 2, 'Luis Manzano',  'Purok 1', 42, 'Very capable', '2026-03-20 10:30:00'),
('p1', 3, 'Angel Locsin',  'Purok 3', 28, NULL,           '2026-03-21 14:15:00'),
('p1', 4, 'Luis Manzano',  'Purok 2', 35, NULL,           '2026-03-22 09:45:00'),
('p2', 2, 'Alice Reyes',   'Purok 1', 42, NULL,           '2026-03-21 11:00:00'),
('p2', 3, 'Ben Cruz',      'Purok 3', 28, NULL,           '2026-03-22 13:30:00');

INSERT INTO `system_settings` (`id`, `barangay_name`, `municipality`, `province`, `maintenance_mode`, `election_date`, `campaign_start`, `campaign_end`, `allow_new_registrations`, `admin_name`, `admin_email`, `theme_mode`, `default_view`) VALUES
(1, 'Barangay Banca-Banca', 'San Rafael', 'Bulacan', 0, '2026-05-15', '2026-03-01', '2026-05-14', 1, 'Barangay Administrator', 'admin@pollitiks.ph', 'light', 'home');

INSERT INTO `user_settings` (`user_id`, `email_notifications`, `push_notifications`, `announcement_alerts`, `reminder_time`, `theme_mode`, `font_size`, `language`, `data_collection`, `show_vote_history`) VALUES
(2, 1, 0, 1, '1', 'light', 'medium', 'english', 1, 1),
(3, 1, 0, 1, '1', 'light', 'medium', 'english', 1, 1),
(4, 1, 0, 1, '1', 'light', 'medium', 'english', 1, 1),
(5, 1, 0, 1, '1', 'light', 'medium', 'english', 1, 1);

INSERT INTO `announcements` (`id`, `title`, `content`, `audience`, `created_at`) VALUES
('ann_welcome', 'Welcome to Pollitiks',
 'Welcome to the Barangay Banca-Banca Polling System. Your voice matters! Participate in active polls to help shape our community.',
 'all', '2026-03-01 08:00:00');

INSERT INTO `landmarks` (`name`, `lat`, `lng`, `icon`, `description`) VALUES
('Banca-Banca Barangay Hall',       15.0228000, 120.9192000, '🏛️', 'Barangay Administrative Center'),
('Aliana Purified Water Station',   15.0245000, 120.9215000, '💧', 'Water Refilling Station'),
('United Pentecostal Church',       15.0205000, 120.9172000, '⛪', 'United Pentecostal Church');

-- =============================================================================
-- USEFUL QUERIES (Login & Register — for future PHP backend)
-- =============================================================================

-- LOGIN (index.html): match email OR voter_id + password
-- SELECT * FROM users
-- WHERE (email = ? OR voter_id = ?) AND password_hash = ?
-- LIMIT 1;

-- REGISTER (index.html): check duplicate
-- SELECT id FROM users WHERE email = ? OR voter_id = ? LIMIT 1;

-- INSERT new respondent:
-- INSERT INTO users (voter_id, fullname, email, age, purok, password_hash, role, date_registered)
-- VALUES (?, ?, ?, ?, ?, ?, 'respondent', CURDATE());

-- Get poll with candidates:
-- SELECT p.*, c.candidate_name, c.party_list, c.choice_color
-- FROM polls p
-- JOIN poll_candidates c ON c.poll_id = p.id
-- WHERE p.id = ? ORDER BY c.sort_order;

-- Submit vote (one per poll per user):
-- INSERT INTO poll_responses (poll_id, respondent_id, choice, purok, age, comment, voted_at)
-- VALUES (?, ?, ?, ?, ?, ?, NOW());

-- Heatmap votes by purok:
-- SELECT r.purok, r.choice, COUNT(*) AS votes
-- FROM poll_responses r WHERE r.poll_id = ?
-- GROUP BY r.purok, r.choice;
