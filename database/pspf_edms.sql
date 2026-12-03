-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Aug 20, 2026 at 07:32 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `pspf_edms`
--

-- --------------------------------------------------------

--
-- Table structure for table `access_requests`
--

CREATE TABLE `access_requests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `target_type` enum('folder','document') NOT NULL,
  `target_id` int(10) UNSIGNED NOT NULL,
  `requested_level` enum('view','comment','edit','approve','full_control') NOT NULL DEFAULT 'view',
  `reason` varchar(500) DEFAULT NULL,
  `requester_id` int(10) UNSIGNED NOT NULL,
  `status` enum('pending','approved','denied') NOT NULL DEFAULT 'pending',
  `decided_by` int(10) UNSIGNED DEFAULT NULL,
  `decided_at` datetime DEFAULT NULL,
  `decision_note` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_log`
--

CREATE TABLE `audit_log` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED DEFAULT NULL,
  `action` enum('View','Edit','Approve','Capture','Download','Permission','Login','Login failed','Integration','Declare record','Disposal','Create','Delete','MFA','Logout','Backup','Restore') NOT NULL,
  `record_type` varchar(60) DEFAULT NULL,
  `record_id` varchar(60) DEFAULT NULL,
  `detail` varchar(500) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `prev_hash` char(64) DEFAULT NULL,
  `entry_hash` char(64) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `audit_log`
--

INSERT INTO `audit_log` (`id`, `user_id`, `action`, `record_type`, `record_id`, `detail`, `ip_address`, `user_agent`, `prev_hash`, `entry_hash`, `created_at`, `company_id`) VALUES
(1, 1, 'Create', 'user', '1', 'Account registered', '::1', NULL, '0000000000000000000000000000000000000000000000000000000000000000', '1c3bf677f598fced8abbf48065fb7f3ede3a4e76f5de1860cd0afa80c898f919', '2026-08-15 22:01:19', 1),
(2, 2, 'Create', 'user', '2', 'Account registered', '::1', NULL, '1c3bf677f598fced8abbf48065fb7f3ede3a4e76f5de1860cd0afa80c898f919', '906824ee49863ee084ec1d0845a31fd61e75219278ea79acfd0e8435a0601b31', '2026-08-15 22:01:20', 1),
(3, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '906824ee49863ee084ec1d0845a31fd61e75219278ea79acfd0e8435a0601b31', '28dd76403b04cb0410925311e91d0001461c3c6f6cd5b4ce8c4231d2a3477737', '2026-08-15 22:01:32', 1),
(4, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '28dd76403b04cb0410925311e91d0001461c3c6f6cd5b4ce8c4231d2a3477737', 'c6220ae2468e3de4cbfa545f2e58750b9a6dff4ab0085aceb6ee72fadcda4588', '2026-08-15 22:01:32', 1),
(5, NULL, 'Login failed', 'user', 'celimi@gmail.com', 'Unknown account', '::1', NULL, 'c6220ae2468e3de4cbfa545f2e58750b9a6dff4ab0085aceb6ee72fadcda4588', '73e817f400680e6d6ac387c10c6dfaf5f2f49842837fc4dc81220de49fbe4e45', '2026-08-15 22:18:35', 1),
(6, NULL, 'Login failed', 'user', 'celimi@gmail.com', 'Unknown account', '::1', NULL, '73e817f400680e6d6ac387c10c6dfaf5f2f49842837fc4dc81220de49fbe4e45', '7efb37a0367792a8e21f854364370109d0aee31943c44f69f2552570f79e210b', '2026-08-15 22:18:39', 1),
(7, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '7efb37a0367792a8e21f854364370109d0aee31943c44f69f2552570f79e210b', '5d8133773b05d71e30926e5d3f0315b482a3baadb2edb1e6de0e64cdf633235b', '2026-08-15 22:21:20', 1),
(8, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '5d8133773b05d71e30926e5d3f0315b482a3baadb2edb1e6de0e64cdf633235b', '9e697033083982991f1b695ad53d153bf4c0180fd56611d40d6c50d6fe48b85d', '2026-08-15 22:21:47', 1),
(9, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '9e697033083982991f1b695ad53d153bf4c0180fd56611d40d6c50d6fe48b85d', '3c2cc37c2a4f0d0c51978d84fc476bf8c5734f90570c16f9a1dcdf4b8f64a79d', '2026-08-15 22:30:09', 1),
(10, 3, 'Create', 'user', '3', 'Account registered', '::1', NULL, '3c2cc37c2a4f0d0c51978d84fc476bf8c5734f90570c16f9a1dcdf4b8f64a79d', 'f79dbb3a47dcf3693b4e4ecd2d52607f8cc1e0d1ef88dd0a8acc7b1bf9a961c4', '2026-08-15 22:31:29', 1),
(11, 3, 'Login failed', 'user', '3', 'Bad password', '::1', NULL, 'f79dbb3a47dcf3693b4e4ecd2d52607f8cc1e0d1ef88dd0a8acc7b1bf9a961c4', '350d60bc4f2f45b8af69572a6c3ad5fa7315cc3a50c47caf885b2e6724aac45f', '2026-08-15 22:31:30', 1),
(12, 3, 'Login failed', 'user', '3', 'Bad password', '::1', NULL, '350d60bc4f2f45b8af69572a6c3ad5fa7315cc3a50c47caf885b2e6724aac45f', 'abca14c2d9d25ff0987e581eef0e2d6cc423a9c930bb17515e0374251b6cd7e5', '2026-08-15 22:31:30', 1),
(13, 3, 'Login failed', 'user', '3', 'Bad password', '::1', NULL, 'abca14c2d9d25ff0987e581eef0e2d6cc423a9c930bb17515e0374251b6cd7e5', '7722446c3a4b774e0842dffc0e0c25af298ea9cd8f5f7c8b26356282a2958bf5', '2026-08-15 22:31:31', 1),
(14, 3, 'Login', 'user', '3', 'Login successful', '::1', NULL, '7722446c3a4b774e0842dffc0e0c25af298ea9cd8f5f7c8b26356282a2958bf5', '35ef2beda5e89eca2d03a62a4f2424a5369d5a6d4581903f117eac46b298323f', '2026-08-15 22:31:44', 1),
(15, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '35ef2beda5e89eca2d03a62a4f2424a5369d5a6d4581903f117eac46b298323f', '3b40b666a30a4a7903b6e2d5f40ecd789aa21df99f391645813bd7d76405b068', '2026-08-15 22:33:54', 1),
(16, 1, 'Permission', 'module', 'repository', 'Denied access to module \"repository\"', '::1', NULL, '3b40b666a30a4a7903b6e2d5f40ecd789aa21df99f391645813bd7d76405b068', 'f17202ea9403b6e0aa7868caa1a26ecd97951c0116c7362c4d1d0b2050577c09', '2026-08-15 22:33:55', 1),
(17, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'f17202ea9403b6e0aa7868caa1a26ecd97951c0116c7362c4d1d0b2050577c09', '55ef3cd9f331b31708941ef6ce937dcc25eb7bd70c4878af31a155099bc1603e', '2026-08-15 22:34:40', 1),
(18, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '55ef3cd9f331b31708941ef6ce937dcc25eb7bd70c4878af31a155099bc1603e', 'c1b6bfc722ad7aeba78d0b9ff7a3ba7e3a67f545024eeb1c22418c9549c18fd9', '2026-08-15 22:35:05', 1),
(19, 1, 'Permission', 'module', 'audit', 'Denied access to module \"audit\"', '::1', NULL, 'c1b6bfc722ad7aeba78d0b9ff7a3ba7e3a67f545024eeb1c22418c9549c18fd9', '2f86239f9622857a3c029fe6e30b49ff62d0efc66925bcbb9b8b746cfaf087fb', '2026-08-15 22:35:05', 1),
(20, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '2f86239f9622857a3c029fe6e30b49ff62d0efc66925bcbb9b8b746cfaf087fb', 'ce8490bd52505dcea293a9ecc8a24a2193a405dc909c83dbbda36a8654cc063e', '2026-08-15 22:50:20', 1),
(21, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'ce8490bd52505dcea293a9ecc8a24a2193a405dc909c83dbbda36a8654cc063e', 'f78ab885be12973959a02d277acf6a599018bb199debd8cbb91e596c6d2caf7d', '2026-08-15 23:12:27', 1),
(22, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'f78ab885be12973959a02d277acf6a599018bb199debd8cbb91e596c6d2caf7d', '38a5d671c2d0de7ad9276cf1ef54d7a309685d50a5466ad6ae1385451983592e', '2026-08-15 23:12:30', 1),
(23, 1, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '38a5d671c2d0de7ad9276cf1ef54d7a309685d50a5466ad6ae1385451983592e', 'fa84f944c34d8f6e8e9cfe907cbf4cf3018fff632d88ec512657b23e5144f3fb', '2026-08-15 23:12:30', 1),
(24, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'fa84f944c34d8f6e8e9cfe907cbf4cf3018fff632d88ec512657b23e5144f3fb', '17b4e7cf92cfeeca2e659ade819984b888fb9b4b3d55a4eaab83ee52f01dc017', '2026-08-15 23:16:32', 1),
(25, 1, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, 'fa84f944c34d8f6e8e9cfe907cbf4cf3018fff632d88ec512657b23e5144f3fb', '43601fc6beb5763fa610a4a2416362fe10fb0c91affa41e4794b3adbafe24b94', '2026-08-15 23:16:32', 1),
(26, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '43601fc6beb5763fa610a4a2416362fe10fb0c91affa41e4794b3adbafe24b94', '857e96a1ba9bbce0f7b899a72e28a076d26b1243556c546149a8abec47219cab', '2026-08-15 23:19:27', 1),
(27, 1, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '857e96a1ba9bbce0f7b899a72e28a076d26b1243556c546149a8abec47219cab', '7c3cf56963adb21422ad096ceff343ab80fa7ab7dc49ed546a11396fce65ec0e', '2026-08-15 23:19:27', 1),
(28, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '7c3cf56963adb21422ad096ceff343ab80fa7ab7dc49ed546a11396fce65ec0e', 'be790b9403432aa06d8969dbe285bc84adf1abe84bdad60a24347dc443229c66', '2026-08-15 23:21:04', 1),
(29, 1, 'Create', 'folder', '1', 'Pension Claims', '::1', NULL, 'be790b9403432aa06d8969dbe285bc84adf1abe84bdad60a24347dc443229c66', '6a40f39edfe5c9a42117209429982afc54b1826410284dd2968a1a5c18bb8c1a', '2026-08-15 23:21:04', 1),
(30, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '6a40f39edfe5c9a42117209429982afc54b1826410284dd2968a1a5c18bb8c1a', 'a8d2161bcf539b4aef8cd705840653231edd7296f96ca9f3d6cf1b5f79dcf2af', '2026-08-15 23:21:24', 1),
(31, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'a8d2161bcf539b4aef8cd705840653231edd7296f96ca9f3d6cf1b5f79dcf2af', '7745daeb3f96f329efd759ddc4416110409e1407d92b0e120e15efcc156ecfe2', '2026-08-15 23:22:02', 1),
(32, 1, 'Capture', 'document', '1', 'PC-2026-0001 registered (local)', '::1', NULL, '7745daeb3f96f329efd759ddc4416110409e1407d92b0e120e15efcc156ecfe2', '2db8ad5ea6c1eadb3313a66a17242ef993a209eedfcf41ca94b0f2b32ef6ca70', '2026-08-15 23:22:02', 1),
(33, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '2db8ad5ea6c1eadb3313a66a17242ef993a209eedfcf41ca94b0f2b32ef6ca70', 'f1a17fd250f7375b749ff4a119fa3a8851db1b92983caae2ecdf75d5037e57de', '2026-08-15 23:22:26', 1),
(34, 1, 'Capture', 'document', '2', 'PY-2026-0002 registered (local)', '::1', NULL, 'f1a17fd250f7375b749ff4a119fa3a8851db1b92983caae2ecdf75d5037e57de', '875f4005f1b66c9bc56d93d8e7e4168ddf0ccbb833209f34a2fe8bddd43a6e3b', '2026-08-15 23:22:26', 1),
(35, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '875f4005f1b66c9bc56d93d8e7e4168ddf0ccbb833209f34a2fe8bddd43a6e3b', '23a8758d3b5e8f5bce08a17eaa03da86f6692687277de9debb576e86eea88a7c', '2026-08-15 23:41:50', 1),
(36, 1, 'View', 'document', '2', NULL, '::1', NULL, '23a8758d3b5e8f5bce08a17eaa03da86f6692687277de9debb576e86eea88a7c', '014176c42b19cbb607496abe982896d88bb9e80ca919ca7076dc5f16f0801db7', '2026-08-15 23:42:59', 1),
(37, 1, 'Download', 'document', '2', 'Reason: Payment authorisation review', '::1', NULL, '014176c42b19cbb607496abe982896d88bb9e80ca919ca7076dc5f16f0801db7', '364f5b70dcece8ce388abfaebdc7082111f404694d93816de5fde4a404bae0e8', '2026-08-15 23:44:10', 1),
(38, 1, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '364f5b70dcece8ce388abfaebdc7082111f404694d93816de5fde4a404bae0e8', 'ae46d251609eb50524f304a9f3855e828aad9ed1db24e78f0af87d3aec035024', '2026-08-15 23:47:18', 1),
(39, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '364f5b70dcece8ce388abfaebdc7082111f404694d93816de5fde4a404bae0e8', '170b0b03f531d63de34d64d84c5feb489acaa67b7d8dcff2b6c0f8b68455fb1d', '2026-08-15 23:47:18', 1),
(40, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '170b0b03f531d63de34d64d84c5feb489acaa67b7d8dcff2b6c0f8b68455fb1d', '40eccbccb325b1a4cadfdf1228bbcfc8b098280d46c9e87db7ae589b7c1a9a28', '2026-08-15 23:50:07', 1),
(41, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '40eccbccb325b1a4cadfdf1228bbcfc8b098280d46c9e87db7ae589b7c1a9a28', 'd168ed1fb3b0307481b15cc3fdee2134b27223cd15c893d104c6fc367f4275ec', '2026-08-15 23:54:47', 1),
(42, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'd168ed1fb3b0307481b15cc3fdee2134b27223cd15c893d104c6fc367f4275ec', '658da6fd3d575592ee42600644931833b78293e225f3e07a15ba15c5619b5599', '2026-08-15 23:54:48', 1),
(43, 1, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, 'd168ed1fb3b0307481b15cc3fdee2134b27223cd15c893d104c6fc367f4275ec', '059bcab3d28524946ed55d0628c24be2d7882d76e45c029700427ce4ac61ed43', '2026-08-15 23:54:48', 1),
(44, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '059bcab3d28524946ed55d0628c24be2d7882d76e45c029700427ce4ac61ed43', 'dfd3c1e319ad473dff033d92c2ca2be91bdb55fa4c08f562147d8c3e54da4ce5', '2026-08-15 23:56:15', 1),
(45, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'dfd3c1e319ad473dff033d92c2ca2be91bdb55fa4c08f562147d8c3e54da4ce5', 'd324f9ef43cf3db189147cc1607a208e685f62533ab1149adbfa24146ae37617', '2026-08-15 23:56:26', 1),
(46, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, 'd324f9ef43cf3db189147cc1607a208e685f62533ab1149adbfa24146ae37617', 'b22496738282f732a8c198411c667b89b1ff9d9b60205ccc20d8aa671deec097', '2026-08-15 23:57:51', 1),
(47, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'b22496738282f732a8c198411c667b89b1ff9d9b60205ccc20d8aa671deec097', '585e8ad35406560864205d7c11c43fcdae7021148a69c1c85ad2d5675f194a8b', '2026-08-16 00:01:19', 1),
(48, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '585e8ad35406560864205d7c11c43fcdae7021148a69c1c85ad2d5675f194a8b', '3561536a50fae25fe273a6b9bb27f648c1efef447a010d44e91ef66e1651b9bc', '2026-08-16 00:04:36', 1),
(49, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '3561536a50fae25fe273a6b9bb27f648c1efef447a010d44e91ef66e1651b9bc', '3d46cb068303d15776b2dff76ae25bf49649b20692b744fead01b68c28e0c72e', '2026-08-16 00:09:40', 1),
(50, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, '3d46cb068303d15776b2dff76ae25bf49649b20692b744fead01b68c28e0c72e', 'be1ff8b0ae123c29cf0e4f28ce162ede08a1cd521cfb8c924d9802040e59cfa6', '2026-08-16 00:09:57', 1),
(51, 2, 'View', 'document', '2', NULL, '::1', NULL, 'be1ff8b0ae123c29cf0e4f28ce162ede08a1cd521cfb8c924d9802040e59cfa6', '89765a8a737a754c09771bafc57db7ae4135591d13fa672909414a1021c5d4ca', '2026-08-16 00:10:33', 1),
(52, 2, 'Download', 'document', '2', 'Reason: want it', '::1', NULL, '89765a8a737a754c09771bafc57db7ae4135591d13fa672909414a1021c5d4ca', 'fd544e843d501319540fd8d46080553c975fb35bfc5eca6638806c49f895b0e1', '2026-08-16 00:10:48', 1),
(53, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'fd544e843d501319540fd8d46080553c975fb35bfc5eca6638806c49f895b0e1', '964b59bce6f1bf5aa75a481cabc7eef56883080319e5c5345a26f51ed7f6ea90', '2026-08-16 00:25:18', 1),
(54, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, '964b59bce6f1bf5aa75a481cabc7eef56883080319e5c5345a26f51ed7f6ea90', 'a7e96895567e47cd8af5c93de054be9c98415fe68640dc8ed115bc9e9eb37df1', '2026-08-16 00:27:02', 1),
(55, 2, 'View', 'document', '1', NULL, '::1', NULL, 'a7e96895567e47cd8af5c93de054be9c98415fe68640dc8ed115bc9e9eb37df1', 'e472762fdedc1c87247fae9087da84c2e836c98d4ce45542fef8edd883eb7741', '2026-08-16 00:27:13', 1),
(56, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'e472762fdedc1c87247fae9087da84c2e836c98d4ce45542fef8edd883eb7741', 'f50c02f0d6d04f00c965834783758981798ed82aa925ae918d2348962427f877', '2026-08-16 00:46:29', 1),
(57, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'f50c02f0d6d04f00c965834783758981798ed82aa925ae918d2348962427f877', 'ea42f7eb7c5f0805703e2ca7af370d4a3cd5ae2fe8d77678fd2c989d4f7a6618', '2026-08-16 00:47:03', 1),
(58, 1, 'Capture', 'document', '3', 'CS-2026-0003 registered (local)', '::1', NULL, 'ea42f7eb7c5f0805703e2ca7af370d4a3cd5ae2fe8d77678fd2c989d4f7a6618', 'fc84d6b5bda805194a364e8deef78653a62e082ecf0471b3b88bb9c77e8a1e50', '2026-08-16 00:47:04', 1),
(59, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'fc84d6b5bda805194a364e8deef78653a62e082ecf0471b3b88bb9c77e8a1e50', 'ce89b74a8adca9483bb8310e422d56ab94d9b05a279470f2380c659fd459ecac', '2026-08-16 00:47:18', 1),
(60, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'ce89b74a8adca9483bb8310e422d56ab94d9b05a279470f2380c659fd459ecac', 'b1bb3e0bf96e2706a20e1daffb49c6224122e0e3399469b26f4ac5ddac2b6dd0', '2026-08-16 00:47:37', 1),
(61, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'b1bb3e0bf96e2706a20e1daffb49c6224122e0e3399469b26f4ac5ddac2b6dd0', '2dafdea198c5011087f86a556537ceacd24ad0ae9511bf704d2196a0f091a098', '2026-08-16 00:48:18', 1),
(62, 2, 'View', 'document', '3', NULL, '::1', NULL, '2dafdea198c5011087f86a556537ceacd24ad0ae9511bf704d2196a0f091a098', '4677c405615bfef3a4a54b0f3a597be1a1afb7c98e1bb10ef038736e54f1a9df', '2026-08-16 01:16:57', 1),
(63, 2, 'View', 'document', '2', NULL, '::1', NULL, '4677c405615bfef3a4a54b0f3a597be1a1afb7c98e1bb10ef038736e54f1a9df', 'd0624135a434a82a7792ee55453625405cee09a895f33d5fa5b290243ba5450b', '2026-08-16 01:23:41', 1),
(64, 2, 'Create', 'workflow', '1', 'Retirement claim assessment', '::1', NULL, 'd0624135a434a82a7792ee55453625405cee09a895f33d5fa5b290243ba5450b', '896c8f38fb6c0ad8d466be87b90aff5f056b3c855f68075249b87dfc2b02f1d4', '2026-08-16 01:53:18', 1),
(65, 2, 'View', 'document', '1', NULL, '::1', NULL, '896c8f38fb6c0ad8d466be87b90aff5f056b3c855f68075249b87dfc2b02f1d4', '3c80c8f233a7e5e91e225f5d3655e9076adf749b8e5d8d5e895f178332964a46', '2026-08-16 01:53:44', 1),
(66, 2, 'Edit', 'document', '1', 'Workflow \"1\" started', '::1', NULL, '3c80c8f233a7e5e91e225f5d3655e9076adf749b8e5d8d5e895f178332964a46', 'e20d9dd1336dce74622bca17ae0a98c23e627d053b8cfdcfba1eeb38f33832ff', '2026-08-16 01:57:44', 1),
(67, 2, 'View', 'document', '1', NULL, '::1', NULL, 'e20d9dd1336dce74622bca17ae0a98c23e627d053b8cfdcfba1eeb38f33832ff', 'c9b336d08bece0eacbc91529273c49e51ac1ec372379cd003b913d4e1f847801', '2026-08-16 01:57:44', 1),
(68, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'c9b336d08bece0eacbc91529273c49e51ac1ec372379cd003b913d4e1f847801', 'fb859f66a23d69923b42d0bac4afc0edc5bcf2ac4a023321c51d289c4005c157', '2026-08-16 01:58:25', 1),
(69, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'fb859f66a23d69923b42d0bac4afc0edc5bcf2ac4a023321c51d289c4005c157', '6718a9e592c68dcb1009b80d7df51c65c6ae2278d3d8fdaa1683ffc4d7380046', '2026-08-16 02:02:07', 1),
(70, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '6718a9e592c68dcb1009b80d7df51c65c6ae2278d3d8fdaa1683ffc4d7380046', '4612a9e75c8bcea667731f1aef3bff4c7401f28fd5f7f17e2d4c6f86102df12d', '2026-08-16 02:04:39', 1),
(71, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '4612a9e75c8bcea667731f1aef3bff4c7401f28fd5f7f17e2d4c6f86102df12d', '859cce0876ee87333bfb997b99000384a3c4cf3a7f7d1acacb9164533936a6f1', '2026-08-16 02:05:31', 1),
(72, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '859cce0876ee87333bfb997b99000384a3c4cf3a7f7d1acacb9164533936a6f1', '86b92d7586b1b02fac2b7e37c3910468471345fc3e06ad94d27239b58dd98ecd', '2026-08-16 02:06:49', 1),
(73, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '86b92d7586b1b02fac2b7e37c3910468471345fc3e06ad94d27239b58dd98ecd', '408d6ad98f5f8361d9b4870d09d608bbff033001af797c8a7b43466a387c0f09', '2026-08-16 02:07:00', 1),
(74, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '408d6ad98f5f8361d9b4870d09d608bbff033001af797c8a7b43466a387c0f09', '84e1840971f4f3465b4da5d02ef85e7a18b1f0cad94911f916aa4f1ed99b947b', '2026-08-16 02:18:59', 1),
(75, 1, 'Approve', 'document', '1', 'approved', '::1', NULL, '84e1840971f4f3465b4da5d02ef85e7a18b1f0cad94911f916aa4f1ed99b947b', 'be2ba2e06df908f81d18854e0646e0faf81523f988854166f363c02bf97ecda4', '2026-08-16 02:19:42', 1),
(76, 1, 'Logout', 'user', '1', NULL, '::1', NULL, 'be2ba2e06df908f81d18854e0646e0faf81523f988854166f363c02bf97ecda4', '34d7aff87f2f86959c0b10495cb6bda868d373eb330102d540ba66366cee2aa2', '2026-08-16 02:21:16', 1),
(77, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '34d7aff87f2f86959c0b10495cb6bda868d373eb330102d540ba66366cee2aa2', '8ebccc530d8d5b012a11cfcbaf13b9c38aca7da75394450887dc08098a626084', '2026-08-16 02:21:26', 1),
(78, 4, 'Approve', 'document', '1', 'approved', '::1', NULL, '8ebccc530d8d5b012a11cfcbaf13b9c38aca7da75394450887dc08098a626084', 'dc98e1cc9111a4dea86b0d004f721170a67bc9280401272fe25fb14a3c5adec9', '2026-08-16 02:22:18', 1),
(79, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'dc98e1cc9111a4dea86b0d004f721170a67bc9280401272fe25fb14a3c5adec9', '5c9c0e9a7bfca107ea916efd6bb7cbd7377ee2f6a68ba2c501acca382a4a071f', '2026-08-16 02:23:14', 1),
(80, 1, 'Edit', 'document', '1', 'New version v11', '::1', NULL, '5c9c0e9a7bfca107ea916efd6bb7cbd7377ee2f6a68ba2c501acca382a4a071f', 'ed34d66ae9f401d99352e3b4a1a278cddfd04afed4c731e6a94dd2ed9f1df705', '2026-08-16 02:23:14', 1),
(81, 4, 'View', 'document', '2', NULL, '::1', NULL, 'ed34d66ae9f401d99352e3b4a1a278cddfd04afed4c731e6a94dd2ed9f1df705', 'a3f6c91437542523a79d38f8d57606d744740fd57bf3083cda771011bf359d66', '2026-08-16 02:24:01', 1),
(82, 4, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::ffff:127.0.0.1', NULL, 'a3f6c91437542523a79d38f8d57606d744740fd57bf3083cda771011bf359d66', '12c3c08d8af26b3967e336bafef1da1a6248b7f9f9d59696f405e8df34d0b482', '2026-08-16 02:24:12', 1),
(83, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '12c3c08d8af26b3967e336bafef1da1a6248b7f9f9d59696f405e8df34d0b482', '6a7eb5e068656bd80b3be705a50e664e73163fcf96dedd788be4d458f121428a', '2026-08-16 02:25:33', 1),
(84, 1, 'Edit', 'document', '1', 'New version v3', '::1', NULL, '6a7eb5e068656bd80b3be705a50e664e73163fcf96dedd788be4d458f121428a', 'ce4daf67a70ab1a745fc8ace99eea855cdf310b8b1e244cb7d87f79593ad3c08', '2026-08-16 02:25:33', 1),
(85, 4, 'Permission', 'module', 'versions', 'Denied access to module \"versions\"', '::1', NULL, 'ce4daf67a70ab1a745fc8ace99eea855cdf310b8b1e244cb7d87f79593ad3c08', '523817c1d990639fa85ea0be8e6a21b21bcfff1a540b29cb98e15ad7d9787555', '2026-08-16 02:25:46', 1),
(86, 4, 'View', 'document', '1', NULL, '::1', NULL, 'ce4daf67a70ab1a745fc8ace99eea855cdf310b8b1e244cb7d87f79593ad3c08', '42cfbfdad67f43b2d55c8ce7f60c346f0e762eb704ce205ce574f9dcb59bf149', '2026-08-16 02:25:46', 1),
(87, 4, 'Logout', 'user', '4', NULL, '::1', NULL, '42cfbfdad67f43b2d55c8ce7f60c346f0e762eb704ce205ce574f9dcb59bf149', '5416da0c7225b10b037acd46ac46c1728b89c677d0af72cd4860aebea9c148e1', '2026-08-16 02:26:02', 1),
(88, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '5416da0c7225b10b037acd46ac46c1728b89c677d0af72cd4860aebea9c148e1', '127fe81b97d2e6615766357a09cdbd7802c7cc78625d94e59888ca3cc8d071ed', '2026-08-16 02:26:04', 1),
(89, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '127fe81b97d2e6615766357a09cdbd7802c7cc78625d94e59888ca3cc8d071ed', 'b129f57bc07bda8b31407f79b67c7e383abcd0d764ef0e1ece04cef71746499e', '2026-08-16 02:26:05', 1),
(90, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'b129f57bc07bda8b31407f79b67c7e383abcd0d764ef0e1ece04cef71746499e', 'b601784068204410733a6d9c66122478bf3e01ea1ec841332a23c2e6ccbdd108', '2026-08-16 02:26:24', 1),
(91, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'b601784068204410733a6d9c66122478bf3e01ea1ec841332a23c2e6ccbdd108', 'cb27c5c36d91781b9f52badefc3bf399f70595f24ae0a503843eb911347fa69b', '2026-08-16 02:29:16', 1),
(92, 1, 'View', 'document', '1', NULL, '::1', NULL, 'cb27c5c36d91781b9f52badefc3bf399f70595f24ae0a503843eb911347fa69b', 'd006edfb8cfb1fdd6f8da8a8cfb667c02b46d6ab05541e54b88f38dc31b713d4', '2026-08-16 02:29:43', 1),
(93, 1, 'Edit', 'document', '1', 'Restored v1 as current', '::1', NULL, 'd006edfb8cfb1fdd6f8da8a8cfb667c02b46d6ab05541e54b88f38dc31b713d4', 'd361ccfa5446d9d2d092ac06cb57d398df24d6d095f5bafba1398207472fdba7', '2026-08-16 02:30:01', 1),
(94, 1, 'View', 'document', '1', NULL, '::1', NULL, 'd361ccfa5446d9d2d092ac06cb57d398df24d6d095f5bafba1398207472fdba7', '292114058a7398190b760a23795157ca5b9cca18b2c453f004f31e6c524cf345', '2026-08-16 02:30:01', 1),
(95, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '292114058a7398190b760a23795157ca5b9cca18b2c453f004f31e6c524cf345', 'c3fec0733f2bd6ebf4d3e5b3b10fef5bc01d6ec8b816a63af4b09806c7fbfb89', '2026-08-16 02:32:44', 1),
(96, 1, 'Capture', 'document', '4', 'CS-2026-1651 registered (local)', '::1', NULL, 'c3fec0733f2bd6ebf4d3e5b3b10fef5bc01d6ec8b816a63af4b09806c7fbfb89', '99828a9c000298351d15d61d948c8153ff6a3b4e26a83b3b73d240798f9bbaa6', '2026-08-16 02:34:55', 1),
(97, 1, 'View', 'document', '4', NULL, '::1', NULL, '99828a9c000298351d15d61d948c8153ff6a3b4e26a83b3b73d240798f9bbaa6', '05fbd213238d16336ba184994d112893a8751dede165e21c912bb33cbab3a5bf', '2026-08-16 02:35:04', 1),
(98, 1, 'View', 'document', '4', NULL, '::1', NULL, '05fbd213238d16336ba184994d112893a8751dede165e21c912bb33cbab3a5bf', 'd5d4e60b72a59372e676d8a5774bbc666b5a5d0641b9c2549e9bdafdec4d6535', '2026-08-16 02:43:11', 1),
(99, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'd5d4e60b72a59372e676d8a5774bbc666b5a5d0641b9c2549e9bdafdec4d6535', 'e269a88f193f4684dec72d943b6b9f047e5691ad9db3e062748d23cc6a1e9ea7', '2026-08-16 02:54:35', 1),
(100, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'e269a88f193f4684dec72d943b6b9f047e5691ad9db3e062748d23cc6a1e9ea7', '1a73373d2ac911f18bc19e55be268027a30b63a3fead3e24576d42be2fac2f7b', '2026-08-16 02:54:50', 1),
(101, 1, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, '1a73373d2ac911f18bc19e55be268027a30b63a3fead3e24576d42be2fac2f7b', '5aab16d8577a7abd04020cb8fe79c472f5f80aa1cd5459a06d17aafac03d0fa0', '2026-08-16 02:55:01', 1),
(102, 1, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, '5aab16d8577a7abd04020cb8fe79c472f5f80aa1cd5459a06d17aafac03d0fa0', '55d4636df5dbed5af7c674bb94e424512210baee8726abd27e4c350d58869d30', '2026-08-16 02:55:08', 1),
(103, 1, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, '55d4636df5dbed5af7c674bb94e424512210baee8726abd27e4c350d58869d30', 'a8386424ce1ef9612611c0ad00b7f2545c00a8d61b8f263b13d2fcd204a3e69c', '2026-08-16 02:55:16', 1),
(104, 1, 'View', 'document', '4', NULL, '::1', NULL, 'a8386424ce1ef9612611c0ad00b7f2545c00a8d61b8f263b13d2fcd204a3e69c', 'ebf5b8b62a82b46e345e02776a738864928f4bd7117f1a97c5d411eef1e24a20', '2026-08-16 02:55:33', 1),
(105, 1, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, 'ebf5b8b62a82b46e345e02776a738864928f4bd7117f1a97c5d411eef1e24a20', 'a5612b44b9cddd5cdb50270becff7d9e70ab5161e401c172997b979ca83a6720', '2026-08-16 03:03:57', 1),
(106, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'a5612b44b9cddd5cdb50270becff7d9e70ab5161e401c172997b979ca83a6720', '586be8560ff04de0c5498e2abf9dae5e5f12dd0dae3569f0a9f8ece0ecedbb13', '2026-08-16 03:12:10', 1),
(107, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '586be8560ff04de0c5498e2abf9dae5e5f12dd0dae3569f0a9f8ece0ecedbb13', '876e4ebbfda9243ec21cbcaada073fee87713154cfe86785782527788677e1e6', '2026-08-16 03:12:31', 1),
(108, 6, 'Login', 'user', '6', 'Password OK, MFA challenge issued', '::1', NULL, '876e4ebbfda9243ec21cbcaada073fee87713154cfe86785782527788677e1e6', '658801b2454f38fa8b61d73c0d32930b55de718f31ea7069b2ab6b10a7d8f6b8', '2026-08-16 03:12:41', 1),
(109, 6, 'MFA', 'user', '6', 'MFA satisfied, login complete', '::1', NULL, '658801b2454f38fa8b61d73c0d32930b55de718f31ea7069b2ab6b10a7d8f6b8', '9f38c12c2f15ca69ed51d06a9153defe0bde832e772b00e4cc6324ca92bb5f18', '2026-08-16 03:15:12', 1),
(110, 6, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '9f38c12c2f15ca69ed51d06a9153defe0bde832e772b00e4cc6324ca92bb5f18', 'e60d4e80dd729183a6d2a787696bf4cfc6fde988e2619a1c27410bb16ee32288', '2026-08-16 03:15:24', 1),
(111, 6, 'Download', 'audit_log', 'export', NULL, '::1', NULL, 'e60d4e80dd729183a6d2a787696bf4cfc6fde988e2619a1c27410bb16ee32288', '136016a9d0f625c99c8e84ba37d8ab2cba701819918ea5bb0ca6e9d8fac5f4b8', '2026-08-16 03:17:37', 1),
(112, 6, 'Download', 'audit_log', 'export', NULL, '::1', NULL, '136016a9d0f625c99c8e84ba37d8ab2cba701819918ea5bb0ca6e9d8fac5f4b8', '6d3cccfe7d9d58f5a3ea5cd3ca8ca1d00454c1dbd2cfd2bcfe10cd4e4d7a63ae', '2026-08-16 03:19:06', 1),
(113, 6, 'Logout', 'user', '6', NULL, '::1', NULL, '6d3cccfe7d9d58f5a3ea5cd3ca8ca1d00454c1dbd2cfd2bcfe10cd4e4d7a63ae', '001be14015faf6fc15ebd4a5b03e9a2efca41eaea080cb66ac75c91a55ded018', '2026-08-16 03:19:35', 1),
(114, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '001be14015faf6fc15ebd4a5b03e9a2efca41eaea080cb66ac75c91a55ded018', '35c9d1243ad7fb424b86d63ac49b68d6fbd80b4af7a2dfbe71fddc29c066fd69', '2026-08-16 03:19:37', 1),
(115, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, '35c9d1243ad7fb424b86d63ac49b68d6fbd80b4af7a2dfbe71fddc29c066fd69', 'cd3e56012bd5a126f8f521b5300295fa0ed9b079417321a3664326a33fe2fbf3', '2026-08-16 03:20:13', 1),
(116, 5, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, 'cd3e56012bd5a126f8f521b5300295fa0ed9b079417321a3664326a33fe2fbf3', '56c17049eee64b943f7f1dc54a190de4ab5656b742ec8a91200543288ecb0799', '2026-08-16 03:20:15', 1),
(117, 5, 'Edit', 'retention_class', '1', NULL, '::1', NULL, '56c17049eee64b943f7f1dc54a190de4ab5656b742ec8a91200543288ecb0799', '25811403d25e5d7111790ae79226d9d8f81e902491f0dd62142b58b1def54272', '2026-08-16 03:21:23', 1),
(118, 5, 'View', 'document', '1', NULL, '::1', NULL, '25811403d25e5d7111790ae79226d9d8f81e902491f0dd62142b58b1def54272', 'c48aabbe2e588d37cab8522c369f2c74f6ea57fccd42ff34178e7455d01c2bd7', '2026-08-16 03:21:36', 1),
(119, 5, 'Declare record', 'document', '1', NULL, '::1', NULL, 'c48aabbe2e588d37cab8522c369f2c74f6ea57fccd42ff34178e7455d01c2bd7', '6281a751af89e37a8699f4c96af11d2cda5ed83a064c4b05e8a53287d8fd0c0f', '2026-08-16 03:21:57', 1),
(120, 5, 'View', 'document', '1', NULL, '::1', NULL, '6281a751af89e37a8699f4c96af11d2cda5ed83a064c4b05e8a53287d8fd0c0f', 'ba01cec092d1d41b257c9faab666f00db704b0b20d9cdf3b7bae814f3fd71e00', '2026-08-16 03:21:57', 1),
(121, 5, 'Disposal', 'document', '1', NULL, '::1', NULL, 'ba01cec092d1d41b257c9faab666f00db704b0b20d9cdf3b7bae814f3fd71e00', 'baeeb9bf8ff576d62c7da8052051aec00ab67b07f0a1e1650cd8ba032c414c7f', '2026-08-16 03:22:53', 1),
(122, 5, 'Logout', 'user', '5', NULL, '::1', NULL, 'baeeb9bf8ff576d62c7da8052051aec00ab67b07f0a1e1650cd8ba032c414c7f', 'd7cc2390ce53dbd5f5eccf1b1a90f5022b8c1d805c7adfccff0e5791a26255ba', '2026-08-16 03:23:42', 1),
(123, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'd7cc2390ce53dbd5f5eccf1b1a90f5022b8c1d805c7adfccff0e5791a26255ba', 'd9febff4a6c4118660c2b88153957398692ee2d5dac45fbb54c06ce6314d0e94', '2026-08-16 03:24:07', 1),
(124, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'd9febff4a6c4118660c2b88153957398692ee2d5dac45fbb54c06ce6314d0e94', '24c147f045a13e1d761b56b1fcc34ddc310f48106ef04d3cfca28b4f72d78762', '2026-08-16 03:24:08', 1),
(125, 1, 'Permission', 'module', 'retention', 'Denied access to module \"retention\"', '::1', NULL, '24c147f045a13e1d761b56b1fcc34ddc310f48106ef04d3cfca28b4f72d78762', '2643309768567479bff476216447e7f7ac99054070be786654d936feb9816403', '2026-08-16 03:24:09', 1),
(126, 1, 'Permission', 'module', 'retention', 'Denied access to module \"retention\"', '::1', NULL, '24c147f045a13e1d761b56b1fcc34ddc310f48106ef04d3cfca28b4f72d78762', '4ffd1533f2a020d9d44af3d4164affc6b7f8c34ef8800fc604e1a26d997ad309', '2026-08-16 03:24:09', 1),
(127, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '4ffd1533f2a020d9d44af3d4164affc6b7f8c34ef8800fc604e1a26d997ad309', 'e566b60544d3537d3d693bb361e02051423fc43eb07e421ca425577f4cd628cc', '2026-08-16 03:24:22', 1),
(128, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'e566b60544d3537d3d693bb361e02051423fc43eb07e421ca425577f4cd628cc', '72159a95538276472a59ae7328e37d4868df666e90accbabbac86c55bb6cd2ea', '2026-08-16 03:24:22', 1),
(129, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'e566b60544d3537d3d693bb361e02051423fc43eb07e421ca425577f4cd628cc', '87c2cd58b7662c7ce3fb593114a65c1e1fba43f41ed37a63a0b2436e8dc16f3d', '2026-08-16 03:24:22', 1),
(130, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '87c2cd58b7662c7ce3fb593114a65c1e1fba43f41ed37a63a0b2436e8dc16f3d', 'c516616ef9d2095a15d953e5c688216005263e7f50034d1d4b740ed267318eb5', '2026-08-16 03:24:22', 1),
(131, 1, 'Logout', 'user', '1', NULL, '::1', NULL, 'c516616ef9d2095a15d953e5c688216005263e7f50034d1d4b740ed267318eb5', '40408060a42f785cda52d00f0aef5915e54f68f76d85468e49fa0eae26913698', '2026-08-16 03:24:38', 1),
(132, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '40408060a42f785cda52d00f0aef5915e54f68f76d85468e49fa0eae26913698', 'e1fd06d7913b30e1a616745807b301e76c3f321b98e42c3e1c5f4f4ade37347f', '2026-08-16 03:24:40', 1),
(133, 4, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, 'e1fd06d7913b30e1a616745807b301e76c3f321b98e42c3e1c5f4f4ade37347f', 'b2cd80a06cf0efc8f2ae12e5c347733d9571c493e1d11ee43841d6a4b03d7c67', '2026-08-16 03:30:09', 1),
(134, 4, 'Permission', 'module', 'retention', 'Denied access to module \"retention\"', '::1', NULL, 'b2cd80a06cf0efc8f2ae12e5c347733d9571c493e1d11ee43841d6a4b03d7c67', 'ef2cabc51a40fa5eddd44c0afb19afdf224eaf3743d6d8742a356910180fd928', '2026-08-16 03:30:12', 1),
(135, 4, 'Permission', 'module', 'retention', 'Denied access to module \"retention\"', '::1', NULL, 'b2cd80a06cf0efc8f2ae12e5c347733d9571c493e1d11ee43841d6a4b03d7c67', '9aa4c227bc15c1c73f71334f07c7a1e4dca521b51532d638bdf863871232fc01', '2026-08-16 03:30:12', 1),
(136, 4, 'Permission', 'module', 'audit', 'Denied access to module \"audit\"', '::1', NULL, '9aa4c227bc15c1c73f71334f07c7a1e4dca521b51532d638bdf863871232fc01', '7a7fc776721238e673eede7e83d248f5a9d90ec8a5dc330930983d7895dd1d55', '2026-08-16 03:30:21', 1),
(137, 4, 'Permission', 'module', 'audit', 'Denied access to module \"audit\"', '::1', NULL, '9aa4c227bc15c1c73f71334f07c7a1e4dca521b51532d638bdf863871232fc01', '249c8ac108963a77ef0070172f371c82139a70c1bfd953342e1225d70f0dd887', '2026-08-16 03:30:21', 1),
(138, 4, 'View', 'document', '4', NULL, '::1', NULL, '249c8ac108963a77ef0070172f371c82139a70c1bfd953342e1225d70f0dd887', 'b116980786b73b542e7c640672fc60bb702c583ac24a8efed3b7743adb83d0f2', '2026-08-16 03:30:40', 1),
(139, 4, 'View', 'document', '3', NULL, '::1', NULL, 'b116980786b73b542e7c640672fc60bb702c583ac24a8efed3b7743adb83d0f2', 'e64d5fad38470f96c01118389e90348199c4687b8411eb11a2328c9e91bc22c2', '2026-08-16 03:32:39', 1),
(140, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'e64d5fad38470f96c01118389e90348199c4687b8411eb11a2328c9e91bc22c2', '8272c0da00991db25388786134a684fa88cd59d221bb37a1f2ef1c00db3d3ded', '2026-08-16 03:50:43', 1),
(141, 2, 'Logout', 'user', '2', NULL, '::1', NULL, '8272c0da00991db25388786134a684fa88cd59d221bb37a1f2ef1c00db3d3ded', '5bf8ea3483402f5b42d166c7e553143146c91724a94169f64fa89c83be26e972', '2026-08-16 03:54:24', 1),
(142, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '5bf8ea3483402f5b42d166c7e553143146c91724a94169f64fa89c83be26e972', '10588d89c9a6b7e67e595124c748d6c360291ee353c6a7ea1169257956a7963c', '2026-08-16 03:54:33', 1),
(143, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '10588d89c9a6b7e67e595124c748d6c360291ee353c6a7ea1169257956a7963c', 'e2dff4694a682989c1d72ad51bed391bc62e160f07c7f3bb486d7592c79023dc', '2026-08-16 03:55:44', 1),
(144, 2, 'Edit', 'user', '3', 'Locked', '::1', NULL, 'e2dff4694a682989c1d72ad51bed391bc62e160f07c7f3bb486d7592c79023dc', 'f3a3d197579f1359bbced8bd45d2eeac7b44aead158a0d59de2c61b879ddcfaa', '2026-08-16 04:11:02', 1),
(145, 2, 'Edit', 'user', '3', 'Unlocked', '::1', NULL, 'f3a3d197579f1359bbced8bd45d2eeac7b44aead158a0d59de2c61b879ddcfaa', '1cce661173025348e7ea9f906846c7ffe273a1183f5013e92e00b748a511ceca', '2026-08-16 04:11:30', 1),
(146, 2, 'Edit', 'group', '1', 'Added user 4', '::1', NULL, '1cce661173025348e7ea9f906846c7ffe273a1183f5013e92e00b748a511ceca', '82d9e9eb34002213442f7d6c8a097c9cd52e8f40838301484eb72ede6dc24b1a', '2026-08-16 04:11:53', 1),
(147, 2, 'Permission', 'folder', '1', 'Granted view to user #6', '::1', NULL, '82d9e9eb34002213442f7d6c8a097c9cd52e8f40838301484eb72ede6dc24b1a', 'ecca855c320c61472534996f3d1f339a0a6cd727e4d37a744d53a2446380e1e4', '2026-08-16 04:14:42', 1),
(148, 2, 'View', 'document', '1', NULL, '::1', NULL, 'ecca855c320c61472534996f3d1f339a0a6cd727e4d37a744d53a2446380e1e4', '4f7870a325df088f1ea77025cd9538c0581cf3deabad1fc905682d97e80b1eb2', '2026-08-16 04:14:59', 1),
(149, 2, 'Permission', 'document', '1', 'Granted view to user #2', '::1', NULL, '4f7870a325df088f1ea77025cd9538c0581cf3deabad1fc905682d97e80b1eb2', 'd8944751e60edfd098187101ace7ff2bcd43fb10fda8007bd1347b952dc596c6', '2026-08-16 04:15:48', 1),
(150, 2, 'Permission', 'document', '1', 'Revoked view from user #2', '::1', NULL, 'd8944751e60edfd098187101ace7ff2bcd43fb10fda8007bd1347b952dc596c6', 'f1a7cf69bc4ea33f6323226d77a198e79a4cc2ff0661d845d7dc9b1f5813c9ff', '2026-08-16 04:16:15', 1),
(151, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'f1a7cf69bc4ea33f6323226d77a198e79a4cc2ff0661d845d7dc9b1f5813c9ff', '860891c0a99116fae92745015a1c98dc7778770569b85ecbbd764ad6e5383e01', '2026-08-16 04:20:11', 1),
(152, 2, 'Permission', 'role_module', '5:permissions', NULL, '::1', NULL, '860891c0a99116fae92745015a1c98dc7778770569b85ecbbd764ad6e5383e01', '781f92a1873cac0eb04ca52a664270b755120044fa0672ebbd8c11d6a088aa0d', '2026-08-16 04:37:10', 1),
(153, 2, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '781f92a1873cac0eb04ca52a664270b755120044fa0672ebbd8c11d6a088aa0d', '40c0955fa3877350eaf919b6de42333e3852b342d1d86e0f027f6fbeb09fb805', '2026-08-16 04:37:30', 1),
(154, 2, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '40c0955fa3877350eaf919b6de42333e3852b342d1d86e0f027f6fbeb09fb805', 'e9839f63c12835727e67500d5bb064fe354ee726080022b1fdb9c15f5e88ec9d', '2026-08-16 04:37:59', 1),
(155, 2, 'Permission', 'role_module', '5:permissions', NULL, '::1', NULL, 'e9839f63c12835727e67500d5bb064fe354ee726080022b1fdb9c15f5e88ec9d', '09c04e8ed91d6416ba5c28d557def702605a3700bdb4ea922dde085f91b0afce', '2026-08-16 04:39:03', 1),
(156, 2, 'Edit', 'user', '6', 'Role changed to 3', '::1', NULL, '09c04e8ed91d6416ba5c28d557def702605a3700bdb4ea922dde085f91b0afce', 'bcd9754c88899a4fdf7f03949d5973dcaa451d7a4a4383f79a0337065b7b3010', '2026-08-16 04:44:01', 1),
(157, 2, 'Edit', 'user', '6', 'Role changed to 6', '::1', NULL, 'bcd9754c88899a4fdf7f03949d5973dcaa451d7a4a4383f79a0337065b7b3010', '80afd46c5287c6f181c2e7ecdc34cd8aa5590b09b31d3672e53d51144ac2f304', '2026-08-16 10:32:00', 1),
(158, 2, 'Capture', 'capture_batch', '1', 'network_scanner: 10 records', '::1', NULL, '80afd46c5287c6f181c2e7ecdc34cd8aa5590b09b31d3672e53d51144ac2f304', '7f4fbe0f1a5d947d144be8155953e96127bed16f3a0afcfac355332a6dd9f979', '2026-08-16 14:20:49', 1),
(159, 2, 'Integration', 'integration', 'aws_s3', 'connected', '::1', NULL, '7f4fbe0f1a5d947d144be8155953e96127bed16f3a0afcfac355332a6dd9f979', 'e40e5223b433dde851933488e0df9e2bc517878c709e13fc2de152d59954db95', '2026-08-16 14:46:47', 1),
(160, 2, 'Edit', 'user', '3', 'Role changed to 3', '::1', NULL, 'e40e5223b433dde851933488e0df9e2bc517878c709e13fc2de152d59954db95', '06368ab0830c77ba7a9d4b090831f2892e06c29ef462f99680a5da8f655c0c5c', '2026-08-16 14:48:31', 1),
(161, 2, 'Edit', 'user', '3', 'Role changed to 1', '::1', NULL, '06368ab0830c77ba7a9d4b090831f2892e06c29ef462f99680a5da8f655c0c5c', '95cb90dfae292cae2033db80c2a2c80ea93419fa5d375e644894178be8220db2', '2026-08-16 14:49:42', 1),
(162, 2, 'Edit', 'user', '3', 'Locked', '::1', NULL, '95cb90dfae292cae2033db80c2a2c80ea93419fa5d375e644894178be8220db2', 'c9f085823881d68c339ce97fe47435cd88815a246f1e7d8c581c6c9781798434', '2026-08-16 14:50:19', 1),
(163, 2, 'Edit', 'user', '3', 'Unlocked', '::1', NULL, 'c9f085823881d68c339ce97fe47435cd88815a246f1e7d8c581c6c9781798434', 'ac7cac0f0b84e12dc8d463daed5b123e6cfb0a8b4d249c250584a085d13bf2df', '2026-08-16 14:51:15', 1),
(164, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'ac7cac0f0b84e12dc8d463daed5b123e6cfb0a8b4d249c250584a085d13bf2df', '4e8cc845fc7ade5231277a2413522142c02edd42ad6f36d280927c6eacec8ad7', '2026-08-16 14:52:11', 1),
(165, 2, 'Edit', 'document', '2', 'Workflow \"1\" started', '::1', NULL, '4e8cc845fc7ade5231277a2413522142c02edd42ad6f36d280927c6eacec8ad7', 'a9860525e20002a10026e78dcba61f816f191dc5cbd75403f0f37faef980f3a3', '2026-08-16 14:52:11', 1),
(166, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'a9860525e20002a10026e78dcba61f816f191dc5cbd75403f0f37faef980f3a3', '31e40ca6b0edc4db99e8579a449828ebba7b3bafd444d755c726baea955e49d9', '2026-08-16 14:53:07', 1),
(167, 1, 'Approve', 'document', '2', 'approved', '::1', NULL, '31e40ca6b0edc4db99e8579a449828ebba7b3bafd444d755c726baea955e49d9', 'f3f9d322173582f775872ef4d4ae09c0c46bee1f3cea7438b2fd2407190731bb', '2026-08-16 14:53:07', 1),
(168, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'f3f9d322173582f775872ef4d4ae09c0c46bee1f3cea7438b2fd2407190731bb', '1f30aae11ec6af3d6fd4d3ad461a662d2ea36169007372472ac2ed01bcff6f96', '2026-08-16 14:53:52', 1),
(169, 4, 'Approve', 'document', '2', 'approved', '::1', NULL, '1f30aae11ec6af3d6fd4d3ad461a662d2ea36169007372472ac2ed01bcff6f96', '6701fa7137d690fe428797526ed2d2fda2288f40eb799fbdcc4932796f9502c4', '2026-08-16 14:53:52', 1),
(170, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, '6701fa7137d690fe428797526ed2d2fda2288f40eb799fbdcc4932796f9502c4', '890492434172f61915325c2c38975e3f53472187555d53dde2dbeffd7cac61ed', '2026-08-16 14:54:44', 1),
(171, 2, 'Edit', 'document', '3', 'Workflow \"1\" started', '::1', NULL, '890492434172f61915325c2c38975e3f53472187555d53dde2dbeffd7cac61ed', '5fb04d7ce70fe1cc650a6b055088c6cd86b4ba254e8bcf12ee19c0d662e535b4', '2026-08-16 14:54:44', 1),
(172, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '5fb04d7ce70fe1cc650a6b055088c6cd86b4ba254e8bcf12ee19c0d662e535b4', '9bd072973e07f96d9b58071f36d462bb2f4409b500a9986dbda92c4373fb59e3', '2026-08-16 14:54:44', 1),
(173, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '9bd072973e07f96d9b58071f36d462bb2f4409b500a9986dbda92c4373fb59e3', '1841c2a971da09934f4d8de1c625ed020fb8d58153028ee597c8dbfcb765b59a', '2026-08-16 14:55:08', 1),
(174, 1, 'Approve', 'document', '3', 'rejected', '::1', NULL, '1841c2a971da09934f4d8de1c625ed020fb8d58153028ee597c8dbfcb765b59a', 'd6d3b8a14cf1d34510e84258b8672ab455dd091edaaf3e60486905ee657c3a79', '2026-08-16 14:55:08', 1),
(175, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'd6d3b8a14cf1d34510e84258b8672ab455dd091edaaf3e60486905ee657c3a79', '49d07be53b75e918b41b39c39021b850dc50c20aa9d0799277c87f9e42b155b2', '2026-08-16 14:56:06', 1),
(176, 2, 'Disposal', 'document', '4', NULL, '::1', NULL, '49d07be53b75e918b41b39c39021b850dc50c20aa9d0799277c87f9e42b155b2', '477d219c631c6af8de365b5a962f8b48e3dc26263e997a4c2ba9d575c19cef30', '2026-08-16 14:56:06', 1),
(177, 2, 'Logout', 'user', '2', NULL, '::1', NULL, '477d219c631c6af8de365b5a962f8b48e3dc26263e997a4c2ba9d575c19cef30', '4de6c492d1320c370cc659a7d61f937706d4920708fe7b3bd0d9dc3f0217856c', '2026-08-16 14:58:59', 1),
(178, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '4de6c492d1320c370cc659a7d61f937706d4920708fe7b3bd0d9dc3f0217856c', '1d167846a38d21011b7afafec65f676959f52f17504ed710fac4d3b89b6b83e7', '2026-08-16 14:59:27', 1),
(179, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '1d167846a38d21011b7afafec65f676959f52f17504ed710fac4d3b89b6b83e7', 'bdb8a940f1d6cc939f5877b66a4f2579afc6758111d7cdb7933fa5ab0c5c4e0f', '2026-08-16 14:59:27', 1),
(180, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'bdb8a940f1d6cc939f5877b66a4f2579afc6758111d7cdb7933fa5ab0c5c4e0f', 'fe41e3cd2c81c048bc74939c169e80febb467b7de92595a7491916f340c2e5a9', '2026-08-16 15:06:02', 1),
(181, 1, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, 'fe41e3cd2c81c048bc74939c169e80febb467b7de92595a7491916f340c2e5a9', 'b9634a878d2768d3d019de7cd63006d209dcca7b933362bac6bbbaa5aa1b6fe9', '2026-08-16 15:08:50', 1),
(182, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'b9634a878d2768d3d019de7cd63006d209dcca7b933362bac6bbbaa5aa1b6fe9', '672353d84e55aa0c719b1478b2a3afa5199359b9ba7ab2da7e7d072e14eec737', '2026-08-16 15:16:36', 1),
(183, 1, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, '672353d84e55aa0c719b1478b2a3afa5199359b9ba7ab2da7e7d072e14eec737', '71e294631b4bc49ace4f308b732e9fbe821f4c27f01bd768aa39519464b5134d', '2026-08-16 15:17:40', 1),
(184, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '71e294631b4bc49ace4f308b732e9fbe821f4c27f01bd768aa39519464b5134d', '877858ff9662a30287cc031b13da482d89c5d4fddfe6c0d5b78918d7459fd895', '2026-08-16 15:19:58', 1),
(185, 1, 'View', 'document', '4', NULL, '::1', NULL, '877858ff9662a30287cc031b13da482d89c5d4fddfe6c0d5b78918d7459fd895', 'e6656fcb2c1829ea2fd3eba36f8651865140d2461b023dd2d2389b7541b5d768', '2026-08-16 15:24:22', 1),
(186, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, 'e6656fcb2c1829ea2fd3eba36f8651865140d2461b023dd2d2389b7541b5d768', 'b3b432ad7acadf190abe2073273519f48d0cf181e84ef74d117d3a0a6e35f08e', '2026-08-16 15:24:39', 1),
(187, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'b3b432ad7acadf190abe2073273519f48d0cf181e84ef74d117d3a0a6e35f08e', '5e00654a05b57105ed1cda4e8f52f8bae62c85cb00fdae4a1149cb4b3ab796b3', '2026-08-16 15:24:42', 1),
(188, 1, 'Capture', 'capture_batch', '2', 'device_upload: 3 records', '::1', NULL, '5e00654a05b57105ed1cda4e8f52f8bae62c85cb00fdae4a1149cb4b3ab796b3', '830439dfe7f1b3becb4ce30fcfc2719933f6485d29fcc7145b1d6a2b08e4a69d', '2026-08-16 15:25:42', 1),
(189, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '830439dfe7f1b3becb4ce30fcfc2719933f6485d29fcc7145b1d6a2b08e4a69d', '2624945ac4f9d9b8ae8d69d27663136cf1c3cfccefacce126eeddc236788f705', '2026-08-16 15:26:55', 1),
(190, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, '2624945ac4f9d9b8ae8d69d27663136cf1c3cfccefacce126eeddc236788f705', 'a5d1d8157a28ec929a3b9b8c3ce5fa66cac00ac73cfcd1a14d75b9078a55df4b', '2026-08-16 15:27:40', 1),
(191, 2, 'View', 'document', '4', NULL, '::1', NULL, 'a5d1d8157a28ec929a3b9b8c3ce5fa66cac00ac73cfcd1a14d75b9078a55df4b', '3ec01d1f0f7ea0557bd5c8acb2af3d9843b7263c7ce6993ea4561280db34f849', '2026-08-16 15:28:13', 1),
(192, 2, 'View', 'document', '4', NULL, '::1', NULL, '3ec01d1f0f7ea0557bd5c8acb2af3d9843b7263c7ce6993ea4561280db34f849', '64ef64ea5f3577e9c11292f2118964f402f593b65acaac75603eea1a46f5eced', '2026-08-16 15:29:01', 1),
(193, 2, 'View', 'document', '4', NULL, '::1', NULL, '64ef64ea5f3577e9c11292f2118964f402f593b65acaac75603eea1a46f5eced', 'd690ba74e7bcf8662f998672bae4fb397572710d8efd656cdb86f87ec3c1f808', '2026-08-16 15:34:58', 1),
(194, 2, 'View', 'document', '2', NULL, '::1', NULL, 'd690ba74e7bcf8662f998672bae4fb397572710d8efd656cdb86f87ec3c1f808', 'eeae85c34a6c4324e9f0c53d56db0018bcc96e025e22face469d72d54e293dbd', '2026-08-16 15:37:01', 1),
(195, 2, 'View', 'document', '2', NULL, '::1', NULL, 'eeae85c34a6c4324e9f0c53d56db0018bcc96e025e22face469d72d54e293dbd', 'e48ef63192b9731463e1840538ecda8d8069d32b21df32b7a5abbbd150fe6f3e', '2026-08-16 15:40:17', 1),
(196, 2, 'Download', 'document', '2', 'Reason: Verifying document preview rendering', '::1', NULL, 'e48ef63192b9731463e1840538ecda8d8069d32b21df32b7a5abbbd150fe6f3e', 'b245bf27d538b239f8c6882758070b27308a475492415ff071b41ddc8d8d1faf', '2026-08-16 15:40:54', 1),
(197, 2, 'View', 'document', '3', NULL, '::1', NULL, 'b245bf27d538b239f8c6882758070b27308a475492415ff071b41ddc8d8d1faf', 'ec30814bc1027c8614710822fa165136a3a6e0b719d887a97d14f4b4af9be75f', '2026-08-16 15:44:29', 1),
(198, 2, 'Download', 'document', '3', NULL, '::1', NULL, 'ec30814bc1027c8614710822fa165136a3a6e0b719d887a97d14f4b4af9be75f', '8abab6d0e776acd679fbbfb0c31b24a67d75d8979c5a51c9236e74f47840eb98', '2026-08-16 15:44:29', 1),
(199, 2, 'View', 'document', '3', NULL, '::1', NULL, '8abab6d0e776acd679fbbfb0c31b24a67d75d8979c5a51c9236e74f47840eb98', '65065062f18a07b98dd07a67124c9aa2374375535e82d4cddb3984165308dc05', '2026-08-16 15:57:19', 1),
(200, 2, 'Download', 'document', '3', NULL, '::1', NULL, '65065062f18a07b98dd07a67124c9aa2374375535e82d4cddb3984165308dc05', '007c1f3505895174e58d749be5dfd16c5716cb3818553683cf011bac274e5ff7', '2026-08-16 15:57:20', 1),
(201, NULL, 'Login failed', 'user', 'test.manager@pspf.co.sz', 'Unknown account', '::1', NULL, '007c1f3505895174e58d749be5dfd16c5716cb3818553683cf011bac274e5ff7', 'a9678be261981bcba8c4e95ff4dac6e3442f7540b40b4fd357a968848101b6ad', '2026-08-16 17:12:21', 1),
(202, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'a9678be261981bcba8c4e95ff4dac6e3442f7540b40b4fd357a968848101b6ad', '064854fa5dda32e743336cfd9295b56331543e4c73dba4ec289e79570b1d9802', '2026-08-16 17:14:01', 1),
(203, 2, 'Integration', 'integration', 'scratch_test', 'Created', '::1', NULL, '064854fa5dda32e743336cfd9295b56331543e4c73dba4ec289e79570b1d9802', '6a1892161d705fdefcb6f3140b2ce1c7ec261e6f254a4356fe9079b871cd10d3', '2026-08-16 17:14:16', 1),
(204, 2, 'Integration', 'integration', 'scratch_test', NULL, '::1', NULL, '6a1892161d705fdefcb6f3140b2ce1c7ec261e6f254a4356fe9079b871cd10d3', 'd897dbefb800af39d4c4c1a93bd9f709008307c33cde84682a501bfc69a87926', '2026-08-16 17:14:16', 1),
(205, 2, 'Integration', 'integration', 'scratch_test', 'Deleted', '::1', NULL, 'd897dbefb800af39d4c4c1a93bd9f709008307c33cde84682a501bfc69a87926', '3fd02f12ee6e871107bc6526ef5c3fdfb9918617716a523038d6253a270c535b', '2026-08-16 17:14:16', 1),
(206, 2, 'Integration', 'integration', 'aws_s3', 'Test connection: Bucket \"demo-1719910682\" reachable in eu-north-1', '::1', NULL, '3fd02f12ee6e871107bc6526ef5c3fdfb9918617716a523038d6253a270c535b', 'a0ebe8c9879c8bd6d4c902af511f6a9d1e4b2fdfafb5c561317769458c79ef83', '2026-08-16 17:14:32', 1),
(207, 2, 'Integration', 'integration', 'gcp_storage', 'Test connection: ENOENT: no such file or directory, open \'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\gcp-service-account.json\'', '::1', NULL, 'a0ebe8c9879c8bd6d4c902af511f6a9d1e4b2fdfafb5c561317769458c79ef83', '0046e4d9fd10c066152a08a38ae5a1a73ee89f32d39b7bf1f3babcfb9e472813', '2026-08-16 17:14:32', 1),
(208, 2, 'Integration', 'integration', 'azure_blob', 'Test connection: Invalid URL', '::1', NULL, '0046e4d9fd10c066152a08a38ae5a1a73ee89f32d39b7bf1f3babcfb9e472813', '1020c33a265d1df2e5552b2aa1ff0e0823cad615142cc221df43f7357a2a6ac0', '2026-08-16 17:14:32', 1),
(209, 2, 'Integration', 'integration', 'local', 'Test connection: Writable at C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', '::1', NULL, '1020c33a265d1df2e5552b2aa1ff0e0823cad615142cc221df43f7357a2a6ac0', 'cfbfa05acac85694ea88f9c9076fcaeb4609c505a119fa3fe114273f5117373d', '2026-08-16 17:14:32', 1),
(210, 2, 'Integration', 'integration', 'smtp', 'Test connection: Connected to smtp.gmail.com:587', '::1', NULL, 'cfbfa05acac85694ea88f9c9076fcaeb4609c505a119fa3fe114273f5117373d', '0137035bc160063bcbb7db8ecfefc7dac5614ee4444c66674b2fae1c017df181', '2026-08-16 17:14:36', 1),
(211, 2, 'Integration', 'integration', 'local', 'Created folder: scratch-test-dir', '::1', NULL, '0137035bc160063bcbb7db8ecfefc7dac5614ee4444c66674b2fae1c017df181', 'be368bccead83ee796e17e4f2d78629b4be7b91a256c53dfbd251ad5604808bd', '2026-08-16 17:15:10', 1),
(212, 2, 'Integration', 'integration', 'aws_s3', 'Created folder: scratch-test-dir', '::1', NULL, 'be368bccead83ee796e17e4f2d78629b4be7b91a256c53dfbd251ad5604808bd', '2f8f302f1f343c31c9fd15e864f56387ab88174bc4e551751f21fa404a99065e', '2026-08-16 17:15:12', 1);
INSERT INTO `audit_log` (`id`, `user_id`, `action`, `record_type`, `record_id`, `detail`, `ip_address`, `user_agent`, `prev_hash`, `entry_hash`, `created_at`, `company_id`) VALUES
(213, 2, 'Integration', 'integration', 'local', 'Set as active storage provider', '::1', NULL, '2f8f302f1f343c31c9fd15e864f56387ab88174bc4e551751f21fa404a99065e', 'd07bef0924e825ec31b6ec001135005289610cd1a43613406b19a7d81860bd68', '2026-08-16 17:16:21', 1),
(214, 2, 'Integration', 'integration', 'aws_s3', 'Set as active storage provider', '::1', NULL, 'd07bef0924e825ec31b6ec001135005289610cd1a43613406b19a7d81860bd68', '3ac1faf021ec85929c02871679e0b943405e66964cb3a972daf2de3ac0469b11', '2026-08-16 17:16:55', 1),
(215, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '3ac1faf021ec85929c02871679e0b943405e66964cb3a972daf2de3ac0469b11', '9b316e37adb5e45ac14d642bb746a885a63114822ec6f4a69a7d59d3e3b070b3', '2026-08-16 17:17:29', 1),
(216, 1, 'Permission', 'route', '/api/integrations', 'Denied — role Records Officer not in [System Administrator]', '::1', NULL, '9b316e37adb5e45ac14d642bb746a885a63114822ec6f4a69a7d59d3e3b070b3', '21f3dd29d01166415fc300a043cf2ef00c6a89cf3b19f2c75f0eaa11fa174901', '2026-08-16 17:17:47', 1),
(217, 1, 'Permission', 'route', '/api/integrations/hris', 'Denied — role Records Officer not in [System Administrator]', '::1', NULL, '21f3dd29d01166415fc300a043cf2ef00c6a89cf3b19f2c75f0eaa11fa174901', 'd65de00c9b4c3499b4322e983fad16cfe716110b6db6a002701046f7d8016013', '2026-08-16 17:17:47', 1),
(218, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'd65de00c9b4c3499b4322e983fad16cfe716110b6db6a002701046f7d8016013', '87ce1a39f5c309f9bcb96e866808e8a38cd6383f7b25b93b0d2e4c5c325e9d07', '2026-08-16 18:31:34', 1),
(219, 2, 'MFA', 'user', '2', 'TOTP enrolled', '::1', NULL, '87ce1a39f5c309f9bcb96e866808e8a38cd6383f7b25b93b0d2e4c5c325e9d07', 'ff0b42bfceed9f57e0537d2ead8dd127c76376a060973f272ff24aff8a2b0f7b', '2026-08-16 18:32:07', 1),
(220, 2, 'MFA', 'user', '2', 'Backup codes regenerated', '::1', NULL, 'ff0b42bfceed9f57e0537d2ead8dd127c76376a060973f272ff24aff8a2b0f7b', 'b2e826dc9544639bb3efaf51285ffe2b04b6022f0cb29ba4e3cd61a7729b0a8a', '2026-08-16 18:32:22', 1),
(221, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'b2e826dc9544639bb3efaf51285ffe2b04b6022f0cb29ba4e3cd61a7729b0a8a', 'bb7a44cc6f08644173e6e63fdf80c380fe4ec0653fa11b250c2c0974ff392098', '2026-08-16 18:32:28', 1),
(222, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, 'bb7a44cc6f08644173e6e63fdf80c380fe4ec0653fa11b250c2c0974ff392098', '61ba6c9ecabce80451a094b7823701bea4f5bf89044b8190d188dc4b2dfb09e8', '2026-08-16 18:32:37', 1),
(223, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '61ba6c9ecabce80451a094b7823701bea4f5bf89044b8190d188dc4b2dfb09e8', '4885476305587688ae8947fefe52c92e3f6722f8e2c483127094ce0887d65147', '2026-08-16 18:39:25', 1),
(224, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '4885476305587688ae8947fefe52c92e3f6722f8e2c483127094ce0887d65147', '299050094785ca3a8508873de46a201b8378dab311eb266cf8aa51e87b336ef0', '2026-08-16 18:44:23', 1),
(225, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '299050094785ca3a8508873de46a201b8378dab311eb266cf8aa51e87b336ef0', '0b574b73dccd02792adf51b57177288fc6d0ed13408e8edc74b62589938e41db', '2026-08-16 18:45:15', 1),
(226, 2, 'MFA', 'user', '2', 'TOTP enrolled', '::1', NULL, '0b574b73dccd02792adf51b57177288fc6d0ed13408e8edc74b62589938e41db', '096e90879b1a2b65bc3a6367261902355410a85163e0b3ed672379be0862cf7d', '2026-08-16 18:50:18', 1),
(227, 2, 'MFA', 'user', '2', 'Backup codes regenerated', '::1', NULL, '096e90879b1a2b65bc3a6367261902355410a85163e0b3ed672379be0862cf7d', 'd0e439736215571e64ef57a960705859bd0e4580c2416bdf5fde197e93725a71', '2026-08-16 18:50:35', 1),
(228, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'd0e439736215571e64ef57a960705859bd0e4580c2416bdf5fde197e93725a71', 'ac620cd1710bef70111c5a4165a96298152cb9cabcb8e1e085d6fcec654b1fb7', '2026-08-16 18:51:02', 1),
(229, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'ac620cd1710bef70111c5a4165a96298152cb9cabcb8e1e085d6fcec654b1fb7', '8470e921f446ff3770fc0570ed7548ff20da6dbee2449cfbacb975d15d03a7f6', '2026-08-16 18:51:15', 1),
(230, 2, 'Login failed', 'user', '2', 'Bad TOTP code', '::1', NULL, '8470e921f446ff3770fc0570ed7548ff20da6dbee2449cfbacb975d15d03a7f6', 'd7751606220e52ba4a16b4e9e0cfe63182d2addce4af902347b0bfaf028937f2', '2026-08-16 18:51:46', 1),
(231, 2, 'Login failed', 'user', '2', 'Bad TOTP code', '::1', NULL, 'd7751606220e52ba4a16b4e9e0cfe63182d2addce4af902347b0bfaf028937f2', 'ced1619a6db130be7bb4dca09ed8560ebab98628a2b9621668f411de39a6dda5', '2026-08-16 18:51:59', 1),
(232, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, 'ced1619a6db130be7bb4dca09ed8560ebab98628a2b9621668f411de39a6dda5', '0338effb5c3b08f4265b7add804872edad04ce7f749810411df690e7b935f606', '2026-08-16 18:52:13', 1),
(233, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '0338effb5c3b08f4265b7add804872edad04ce7f749810411df690e7b935f606', 'ab30b61d9c497cc42e9fba398bbce9dc6aeeb0f5cf61a3f9dada84bb9d584b18', '2026-08-16 19:01:44', 1),
(234, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, 'ab30b61d9c497cc42e9fba398bbce9dc6aeeb0f5cf61a3f9dada84bb9d584b18', '8e648c607006612a065e8747b283b21c9eb2c390cff9e34459b1ceef4abbd611', '2026-08-16 19:01:45', 1),
(235, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '8e648c607006612a065e8747b283b21c9eb2c390cff9e34459b1ceef4abbd611', 'be4434840bf1bf6969b78529978b5c7e94c8be36a58f5933be0d434a4ccb86fd', '2026-08-16 19:01:45', 1),
(236, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, 'be4434840bf1bf6969b78529978b5c7e94c8be36a58f5933be0d434a4ccb86fd', '2d5dd063b277bbe228a0f8f187761f7a04a95559d7401a031840f666ea169119', '2026-08-16 19:01:45', 1),
(237, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '2d5dd063b277bbe228a0f8f187761f7a04a95559d7401a031840f666ea169119', '841e14ece09db6032eb9c4a7a80b9ae926a4564dd600345c2b1f16ccdb502d18', '2026-08-16 19:01:45', 1),
(238, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '841e14ece09db6032eb9c4a7a80b9ae926a4564dd600345c2b1f16ccdb502d18', '0292ad6f303195a37c0f81fb8c038d2eb5f6765ef5aa576f07279aa1584181d7', '2026-08-16 19:01:45', 1),
(239, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '0292ad6f303195a37c0f81fb8c038d2eb5f6765ef5aa576f07279aa1584181d7', '1f99c55e7c9e33e3219ef2aba670aed01d16cf70df07ae10aa87c655bf93bc35', '2026-08-16 19:01:46', 1),
(240, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '1f99c55e7c9e33e3219ef2aba670aed01d16cf70df07ae10aa87c655bf93bc35', '587d006f12910c270980206950207cc130408750f2b726d8b567bb6749c10f22', '2026-08-16 19:01:46', 1),
(241, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, '587d006f12910c270980206950207cc130408750f2b726d8b567bb6749c10f22', 'c0ad5febc4f08bf3fb0cc21c3735caaab1dd90812ac6e130b6021f0521130766', '2026-08-16 19:01:46', 1),
(242, 2, 'Login failed', 'user', '2', 'Bad password', '::1', NULL, 'c0ad5febc4f08bf3fb0cc21c3735caaab1dd90812ac6e130b6021f0521130766', '928da9532e4acaa76d32fd1eb76e09c63b97e9f080123f5a5576eb4821b45ebf', '2026-08-16 19:01:46', 1),
(243, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '928da9532e4acaa76d32fd1eb76e09c63b97e9f080123f5a5576eb4821b45ebf', '38b240585fa30c575bc04dff4f2a7a04a8e1e9cade5b4ecdd4576914721f015a', '2026-08-16 19:09:04', 1),
(244, 5, 'MFA', 'user', '5', 'TOTP enrolled during login', '::1', NULL, '38b240585fa30c575bc04dff4f2a7a04a8e1e9cade5b4ecdd4576914721f015a', '5901d1f36f084751a8e48d64ca6404cf3107b42fe5630555657c9763b2077ec7', '2026-08-16 19:09:51', 1),
(245, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, '5901d1f36f084751a8e48d64ca6404cf3107b42fe5630555657c9763b2077ec7', '5494dc369141ab187231500fcb28379e3f1812bc0cda583a7745984a2fc7ab73', '2026-08-16 19:09:51', 1),
(246, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '5494dc369141ab187231500fcb28379e3f1812bc0cda583a7745984a2fc7ab73', '5622fe1589d9b0ffa5225588af076dfa73930ece6fe88ed832de12cb712cc82e', '2026-08-16 19:10:13', 1),
(247, 2, 'Logout', 'user', '2', NULL, '::1', NULL, '5622fe1589d9b0ffa5225588af076dfa73930ece6fe88ed832de12cb712cc82e', '99f6f26aa55fb8f3b491d5db31cf13a365679cce7b225c6b43684639b5f5022c', '2026-08-16 19:11:48', 1),
(248, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '99f6f26aa55fb8f3b491d5db31cf13a365679cce7b225c6b43684639b5f5022c', '0945eb5c1d37fbb5593f6cdbce04d6133bb10466746b6ef4f49749d417b2512e', '2026-08-16 19:12:13', 1),
(249, 5, 'MFA', 'user', '5', 'TOTP enrolled during login', '::1', NULL, '0945eb5c1d37fbb5593f6cdbce04d6133bb10466746b6ef4f49749d417b2512e', 'a57f45b6f6e948abe01ac36f0d3cb2c52318d01253b92c170e44b5dbf7888cf3', '2026-08-16 19:13:00', 1),
(250, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, 'a57f45b6f6e948abe01ac36f0d3cb2c52318d01253b92c170e44b5dbf7888cf3', '59ed07fc8a63318d23e51d6d3d92e3bb9204bec22d58bc1764f7a754bf62a584', '2026-08-16 19:13:00', 1),
(251, 5, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '59ed07fc8a63318d23e51d6d3d92e3bb9204bec22d58bc1764f7a754bf62a584', 'aeb4b95dab9d076e35b830b71b33bc6ae793e7c5fc8d108fe9548c3763b1d225', '2026-08-16 19:15:30', 1),
(252, 5, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, 'aeb4b95dab9d076e35b830b71b33bc6ae793e7c5fc8d108fe9548c3763b1d225', 'ca5e8944e3060b59094b71f2bbfd6f0d3c321d969f5c09acc11d0378d51250d7', '2026-08-16 19:15:48', 1),
(253, 5, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, 'aeb4b95dab9d076e35b830b71b33bc6ae793e7c5fc8d108fe9548c3763b1d225', 'be8527d5a3311eaf0b7ac3f4621232fb388d04b0d4518ea27e5610867bcd06a9', '2026-08-16 19:15:48', 1),
(254, 5, 'Logout', 'user', '5', NULL, '::1', NULL, 'be8527d5a3311eaf0b7ac3f4621232fb388d04b0d4518ea27e5610867bcd06a9', 'ab564137c31dba6942a5b40ac493255ab7519c50da41981ac5146abf74deb24b', '2026-08-16 19:15:48', 1),
(255, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, 'ab564137c31dba6942a5b40ac493255ab7519c50da41981ac5146abf74deb24b', '70cf5620860bb3aee088cd9e4102b6f9ab30c21043695e314ce51df4634c99ee', '2026-08-16 19:15:50', 1),
(256, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, '70cf5620860bb3aee088cd9e4102b6f9ab30c21043695e314ce51df4634c99ee', '2511ab414bb60d40cb5599e901dc43f89b1f567beae8356354c95b8737f36bf2', '2026-08-16 19:16:25', 1),
(257, 5, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '2511ab414bb60d40cb5599e901dc43f89b1f567beae8356354c95b8737f36bf2', '15815df3ea71d5f622cc07ab74db66445ce5a669847059d501adc44be9878864', '2026-08-16 19:16:38', 1),
(258, 5, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, '15815df3ea71d5f622cc07ab74db66445ce5a669847059d501adc44be9878864', '4fb5fe65c240396cf5f99969cb449ab832fa352b8e7db4b89dca2f5164b1bfa6', '2026-08-16 19:26:56', 1),
(259, 5, 'Logout', 'user', '5', NULL, '::1', NULL, '4fb5fe65c240396cf5f99969cb449ab832fa352b8e7db4b89dca2f5164b1bfa6', '9c12f9452dcaaa1e55ba5d9cd9dde6f739aef5d7d0fd2b0bd33084e3d9556c44', '2026-08-16 19:27:18', 1),
(260, 6, 'Login', 'user', '6', 'Password OK, MFA challenge issued', '::1', NULL, '9c12f9452dcaaa1e55ba5d9cd9dde6f739aef5d7d0fd2b0bd33084e3d9556c44', '21a5508cf95ab34fefc24f2946e818e49bad3856b737314f5d2de2d8d61a328b', '2026-08-16 19:27:20', 1),
(261, 6, 'MFA', 'user', '6', 'TOTP enrolled during login', '::1', NULL, '21a5508cf95ab34fefc24f2946e818e49bad3856b737314f5d2de2d8d61a328b', 'db097dc61757b62ad5adc618ae8930a14cf7905d4d9ab91c986feaa6bc81a0ac', '2026-08-16 19:28:17', 1),
(262, 6, 'MFA', 'user', '6', 'MFA satisfied, login complete', '::1', NULL, 'db097dc61757b62ad5adc618ae8930a14cf7905d4d9ab91c986feaa6bc81a0ac', 'cfc2def771bc1178df8bd563f1e905ecdf707301f3b97027d90b9b188a8bab33', '2026-08-16 19:28:17', 1),
(263, 6, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, 'cfc2def771bc1178df8bd563f1e905ecdf707301f3b97027d90b9b188a8bab33', 'bd61dc13ea0c2ccb4db5e0458dcc1f341266c17c808cba17ec344b03fbad3e4e', '2026-08-16 19:28:28', 1),
(264, 6, 'Logout', 'user', '6', NULL, '::1', NULL, 'bd61dc13ea0c2ccb4db5e0458dcc1f341266c17c808cba17ec344b03fbad3e4e', 'a4df08da2463fe16f4c210ba7dd1cc857ade0c96da66b8ab2d795fd30739d9bb', '2026-08-16 19:29:36', 1),
(265, 6, 'Login', 'user', '6', 'Password OK, MFA challenge issued', '::1', NULL, 'a4df08da2463fe16f4c210ba7dd1cc857ade0c96da66b8ab2d795fd30739d9bb', '3e76c182a5246cfd56a5c8151df24d59c73b8d9439de57fe1381015bb3b46313', '2026-08-16 19:29:38', 1),
(266, 6, 'MFA', 'user', '6', 'MFA satisfied, login complete', '::1', NULL, '3e76c182a5246cfd56a5c8151df24d59c73b8d9439de57fe1381015bb3b46313', '4bacac2249f14f4bcb31d6c482e61d6960c2d39fe2e5814dea81bded31d49507', '2026-08-16 19:30:14', 1),
(267, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '4bacac2249f14f4bcb31d6c482e61d6960c2d39fe2e5814dea81bded31d49507', '362a4d53ec483115a82d6f657e483cab82df7f3e24016db0c29579a0fc13db6d', '2026-08-16 19:37:15', 1),
(268, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '362a4d53ec483115a82d6f657e483cab82df7f3e24016db0c29579a0fc13db6d', '4d087ab2067d07f41f137a4f24f568afa3dd395fa4776dd3c24ab7efc8fcd96a', '2026-08-16 19:38:03', 1),
(269, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '4d087ab2067d07f41f137a4f24f568afa3dd395fa4776dd3c24ab7efc8fcd96a', 'dc167252766db584fdb265dc8c7aaf6c664d46cb59658dcd63e186bb5c0c0132', '2026-08-16 19:48:48', 1),
(270, 2, 'MFA', 'user', '2', 'TOTP enrolled during login', '::1', NULL, 'dc167252766db584fdb265dc8c7aaf6c664d46cb59658dcd63e186bb5c0c0132', 'e2879bb04baf8292b21796e50ca78280478639d1d3e2e967869512b098b19900', '2026-08-16 19:49:47', 1),
(271, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, 'e2879bb04baf8292b21796e50ca78280478639d1d3e2e967869512b098b19900', '38c759204bee7104012016faa178bea6844d986b2cc0020672ad111354bb7d49', '2026-08-16 19:49:47', 1),
(272, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '38c759204bee7104012016faa178bea6844d986b2cc0020672ad111354bb7d49', '5cef085f34c64ac3bc03a2691f6890b0ffaaeeb1c38a4d7eb23bf0d450a53800', '2026-08-16 19:54:38', 1),
(273, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '5cef085f34c64ac3bc03a2691f6890b0ffaaeeb1c38a4d7eb23bf0d450a53800', '40b84d543c7ae634e18e00a750af5c2abc233c12c676e9cc9456d18140e9127f', '2026-08-16 19:56:26', 1),
(274, 2, 'MFA', 'user', '2', 'TOTP enrolled during login', '::1', NULL, '40b84d543c7ae634e18e00a750af5c2abc233c12c676e9cc9456d18140e9127f', '3b23411ec7f30f22b55549bfa59f9986bba58f7a0fb5daa2f0407d619d3169da', '2026-08-16 19:56:53', 1),
(275, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '3b23411ec7f30f22b55549bfa59f9986bba58f7a0fb5daa2f0407d619d3169da', '2f084c50d3f0d34c1d1702ea191c0b25fbd375e1b28b8616c889422a2d306c33', '2026-08-16 19:56:53', 1),
(276, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '2f084c50d3f0d34c1d1702ea191c0b25fbd375e1b28b8616c889422a2d306c33', '578ac9c4c0a98a3aa1d35ea35aa24437514b04fecf15e6371448c11a3d79bf14', '2026-08-16 20:28:57', 1),
(277, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '578ac9c4c0a98a3aa1d35ea35aa24437514b04fecf15e6371448c11a3d79bf14', '201df0ed585910d9556218027c216fc90eafc5db37ea67d0c0f4584e7c4270e8', '2026-08-16 20:29:51', 1),
(278, 2, 'Integration', 'integration', 'gcp_storage', 'Test connection: Bucket \"docsecure_test-bucket\" reachable', '::1', NULL, '201df0ed585910d9556218027c216fc90eafc5db37ea67d0c0f4584e7c4270e8', 'c533e4230ff3c550ea5ecfd34afdd183772efe572dfe3cf903d2449ac71a04fd', '2026-08-16 20:32:09', 1),
(279, 2, 'Integration', 'integration', 'aws_s3', 'Test connection: Bucket \"demo-1719910682\" reachable in eu-north-1', '::1', NULL, 'c533e4230ff3c550ea5ecfd34afdd183772efe572dfe3cf903d2449ac71a04fd', '1bd34bc8171dee617a080a1e1359f816b58fcd91ee2034071c47b673cfd3c583', '2026-08-16 20:32:23', 1),
(280, 2, 'Integration', 'integration', 'smtp', 'Test connection: Connected to smtp.gmail.com:587', '::1', NULL, '1bd34bc8171dee617a080a1e1359f816b58fcd91ee2034071c47b673cfd3c583', 'ee2fd0004ffc59aee256a58b0de6a39bb260a5d26487bfaad6f8e235e4b2f637', '2026-08-16 20:32:36', 1),
(281, 2, 'Integration', 'integration', 'local', 'Test connection: Writable at C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', '::1', NULL, 'ee2fd0004ffc59aee256a58b0de6a39bb260a5d26487bfaad6f8e235e4b2f637', '324e00ba27edbaab8e2947afe7aa35698985f08d89be3c6d3ecb2ed23d301f79', '2026-08-16 20:32:44', 1),
(282, 2, 'Integration', 'integration', 'azure_blob', 'Set as active storage provider', '::1', NULL, '324e00ba27edbaab8e2947afe7aa35698985f08d89be3c6d3ecb2ed23d301f79', 'c265dc0f22dd734431e40d272084990433b6ab185fc679fb3c7b9d2bec9d2cc3', '2026-08-16 20:37:29', 1),
(283, 2, 'Integration', 'integration', 'aws_s3', 'Set as active storage provider', '::1', NULL, 'c265dc0f22dd734431e40d272084990433b6ab185fc679fb3c7b9d2bec9d2cc3', '0b3015358a2622f7c42222b70de73ff5376ad8e856eb65dd205fcf1f0c2beeef', '2026-08-16 20:37:31', 1),
(284, 2, 'Edit', 'group', '1', 'Added user 2', '::1', NULL, '0b3015358a2622f7c42222b70de73ff5376ad8e856eb65dd205fcf1f0c2beeef', 'df7c2b7d8a3398c8f96708e0dbbb9f2d3567081f0523f57838cacb6a7b9626a4', '2026-08-16 20:41:15', 1),
(285, 2, 'View', 'document', '2', NULL, '::1', NULL, 'df7c2b7d8a3398c8f96708e0dbbb9f2d3567081f0523f57838cacb6a7b9626a4', '8415bc28e8a7cb7e34ef61b3d83bd3a626476ac96f90565b314a380e7444346e', '2026-08-16 20:41:48', 1),
(286, 2, 'View', 'document', '2', NULL, '::1', NULL, '8415bc28e8a7cb7e34ef61b3d83bd3a626476ac96f90565b314a380e7444346e', 'ec8747e1d340a375d245aa6682f0170162cd06b08b2d0146c65c883b30c1403d', '2026-08-16 20:43:48', 1),
(287, 2, 'Integration', 'integration', 'gcp_storage', 'Set as active storage provider', '::1', NULL, 'ec8747e1d340a375d245aa6682f0170162cd06b08b2d0146c65c883b30c1403d', '7038d883dcc8eea8a34d91e2c1503d31918b1f20ba02ee7b3f289b1526720b8b', '2026-08-16 20:47:13', 1),
(288, 2, 'Integration', 'integration', 'aws_s3', 'Set as active storage provider', '::1', NULL, '7038d883dcc8eea8a34d91e2c1503d31918b1f20ba02ee7b3f289b1526720b8b', '487b8f51e212bbadce38dd46e45052e89f6995c4fb895ee19a066194dfad261e', '2026-08-16 20:47:15', 1),
(289, 2, 'Capture', 'document', '5', 'PC-2026-8336 registered (aws_s3)', '::1', NULL, '487b8f51e212bbadce38dd46e45052e89f6995c4fb895ee19a066194dfad261e', 'ffe1f430900324784437e437a423c35798f0bcce4a4a014d565e0f2f90b58d16', '2026-08-16 21:14:41', 1),
(290, 2, 'View', 'document', '5', NULL, '::1', NULL, 'ffe1f430900324784437e437a423c35798f0bcce4a4a014d565e0f2f90b58d16', 'f00857ccdcd0920f5a51c3b3c1bef89a3285a0d249a6c16c63aacd7e2546f898', '2026-08-16 21:15:07', 1),
(291, 2, 'Download', 'document', '5', NULL, '::1', NULL, 'f00857ccdcd0920f5a51c3b3c1bef89a3285a0d249a6c16c63aacd7e2546f898', 'e8de98dba01c2d02a812bce95eefb15affbdf6ee8439523c19b4d4e2fe6c9c9f', '2026-08-16 21:15:10', 1),
(292, 2, 'Download', 'document', '5', NULL, '::1', NULL, 'e8de98dba01c2d02a812bce95eefb15affbdf6ee8439523c19b4d4e2fe6c9c9f', 'd1a10d59e05336d0d9cf1b2fc527af6deb173e5cf004998ecf0fc63f68856b87', '2026-08-16 21:16:10', 1),
(293, 2, 'View', 'document', '5', NULL, '::1', NULL, 'd1a10d59e05336d0d9cf1b2fc527af6deb173e5cf004998ecf0fc63f68856b87', 'c3dca05b8415953048ac4864bc92c97693fb23749699e60eb1d6ab91325934bb', '2026-08-16 21:20:30', 1),
(294, 2, 'Download', 'document', '5', NULL, '::1', NULL, 'c3dca05b8415953048ac4864bc92c97693fb23749699e60eb1d6ab91325934bb', 'cd60f779a81d2f5efd7a8c438a22f821befe7d6603e5c57b882907f1fd3c22ca', '2026-08-16 21:20:51', 1),
(295, 1, 'Login failed', 'user', '1', 'Bad password', '::1', NULL, 'cd60f779a81d2f5efd7a8c438a22f821befe7d6603e5c57b882907f1fd3c22ca', '8fc5b2f79cf35d6ad090fbd45bd7c0d8094ba98d1c1bbb59d5b293825a0f0cba', '2026-08-16 21:38:54', 1),
(296, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '8fc5b2f79cf35d6ad090fbd45bd7c0d8094ba98d1c1bbb59d5b293825a0f0cba', 'b31bfb3deb6568ec53cadadb3e95005c9307778320ed949c2cfa7315511030e5', '2026-08-16 21:46:13', 1),
(297, 1, 'Integration', 'integration', 'local', 'Created folder: smart-upload-test', '::1', NULL, 'b31bfb3deb6568ec53cadadb3e95005c9307778320ed949c2cfa7315511030e5', '55d58a517ab9f4d23263f5b7dd58d0158e551d36d98752e2f6f7c1d8f7d90fd7', '2026-08-16 21:46:27', 1),
(298, 1, 'Capture', 'document', '6', 'CS-2026-TESTPREFIX1 registered (local)', '::1', NULL, '55d58a517ab9f4d23263f5b7dd58d0158e551d36d98752e2f6f7c1d8f7d90fd7', '1ebe822fac6842194fb7335fd57b36fd975f7fa97158b9c97ffb5f8793aaf334', '2026-08-16 21:47:26', 1),
(299, 1, 'Capture', 'document', '7', 'CS-2026-NOOVERRIDE1 registered (aws_s3)', '::1', NULL, '1ebe822fac6842194fb7335fd57b36fd975f7fa97158b9c97ffb5f8793aaf334', '28b244ee4b925118d150f908d0f733706f05860d5bd98846759f127064098582', '2026-08-16 21:48:23', 1),
(300, 2, 'View', 'document', '7', NULL, '::1', NULL, '28b244ee4b925118d150f908d0f733706f05860d5bd98846759f127064098582', '37eba1c53d758cd962135aa9b9ff23bdcd3003400e75cffec0f8995b09d90394', '2026-08-16 21:52:32', 1),
(301, 2, 'View', 'document', '4', NULL, '::1', NULL, '37eba1c53d758cd962135aa9b9ff23bdcd3003400e75cffec0f8995b09d90394', 'e73c478cbf398192f13360ba1ec3d81da6437856ca5e113517359d710a38dca3', '2026-08-16 21:53:00', 1),
(302, 2, 'View', 'document', '7', NULL, '::1', NULL, 'e73c478cbf398192f13360ba1ec3d81da6437856ca5e113517359d710a38dca3', 'adf0c34407dda1f0e170601db6f10e53b8ad4de991c052457db8f90929ed741f', '2026-08-16 21:53:34', 1),
(303, 2, 'View', 'document', '2', NULL, '::1', NULL, 'adf0c34407dda1f0e170601db6f10e53b8ad4de991c052457db8f90929ed741f', '070321641f80fa5e87b48f2d8ae70ac4e46df53ae177fcb8eaf3eba910d3edc8', '2026-08-16 21:56:56', 1),
(304, 2, 'View', 'document', '4', NULL, '::1', NULL, '070321641f80fa5e87b48f2d8ae70ac4e46df53ae177fcb8eaf3eba910d3edc8', '909b2c4e1e6613a7e57ac958e9f9dececbcc7a414485cf68c1fb6b09bb241907', '2026-08-16 21:57:03', 1),
(305, 1, 'Download', 'document', '6', NULL, '::1', NULL, '909b2c4e1e6613a7e57ac958e9f9dececbcc7a414485cf68c1fb6b09bb241907', 'b114e2efbc07becff63c0347d795898011f3a1fc233e95a879576c5a9735796b', '2026-08-16 21:58:51', 1),
(306, 1, 'Download', 'document', '7', NULL, '::1', NULL, 'b114e2efbc07becff63c0347d795898011f3a1fc233e95a879576c5a9735796b', '50c03e403d50ba2fd3a36d73704add95dec337ed67405e0dda387a435182a0d9', '2026-08-16 21:59:10', 1),
(307, 1, 'Download', 'document', '7', NULL, '::1', NULL, '50c03e403d50ba2fd3a36d73704add95dec337ed67405e0dda387a435182a0d9', 'b5600e3aefabfba9aeb482248d765352825b8ef1424f00a31a058ae6b660c4ea', '2026-08-16 21:59:45', 1),
(308, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'b5600e3aefabfba9aeb482248d765352825b8ef1424f00a31a058ae6b660c4ea', '60f58335d3bb00574bb6de33a1b6831f229fc14958922672bad6f3cbf474483e', '2026-08-16 22:02:02', 1),
(309, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '60f58335d3bb00574bb6de33a1b6831f229fc14958922672bad6f3cbf474483e', '213f2b0f02563ab3773f8bbfb3d68b4bceb454a5d20da870503833d433805fb7', '2026-08-16 22:02:02', 1),
(310, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '213f2b0f02563ab3773f8bbfb3d68b4bceb454a5d20da870503833d433805fb7', '61c63759cfecc86c37a81f89250ac52b12789bb50289e5a9d08b569bb7339c6c', '2026-08-16 22:02:18', 1),
(311, 1, 'Download', 'document', '5', NULL, '::1', NULL, '61c63759cfecc86c37a81f89250ac52b12789bb50289e5a9d08b569bb7339c6c', 'ef2a74d683dfdfcb99a1940c09d0bbf20fce6c1df1913a288c8ba0866b0b5f59', '2026-08-16 22:02:20', 1),
(312, 1, 'Download', 'document', '6', NULL, '::1', NULL, 'ef2a74d683dfdfcb99a1940c09d0bbf20fce6c1df1913a288c8ba0866b0b5f59', '44f6c917c8f0aaedcbb680f767662f6a57320fd659daf4b1333b220d8270024c', '2026-08-16 22:02:20', 1),
(313, 1, 'Download', 'document', '7', NULL, '::1', NULL, '44f6c917c8f0aaedcbb680f767662f6a57320fd659daf4b1333b220d8270024c', 'b3e14a0f3b78c5b2bc63ed9c98bc88f3101133b1bd2d4d86dedbb2cd60a81566', '2026-08-16 22:02:21', 1),
(314, 2, 'View', 'document', '7', NULL, '::1', NULL, 'b3e14a0f3b78c5b2bc63ed9c98bc88f3101133b1bd2d4d86dedbb2cd60a81566', 'e8feedaa8af3226530e71dc5d062e76480591cdf560494affcea0915fb432d5c', '2026-08-16 22:03:33', 1),
(315, 2, 'Download', 'document', '7', NULL, '::1', NULL, 'e8feedaa8af3226530e71dc5d062e76480591cdf560494affcea0915fb432d5c', 'd866db3d164f594f4c7a496f13b5a9ac0db933bbfd422984c655787e9a64e050', '2026-08-16 22:03:34', 1),
(316, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'd866db3d164f594f4c7a496f13b5a9ac0db933bbfd422984c655787e9a64e050', 'dca2dd07cb9978e29d85246ad80150d66a3929b523113cd06f9107ab21cd2e25', '2026-08-16 22:03:35', 1),
(317, 2, 'View', 'document', '6', NULL, '::1', NULL, 'dca2dd07cb9978e29d85246ad80150d66a3929b523113cd06f9107ab21cd2e25', 'f12f0555e339b88bb9373776ce4b695c57c71c8f36fff68e96fae1ada4aeac7e', '2026-08-16 22:03:46', 1),
(318, 2, 'Download', 'document', '6', NULL, '::1', NULL, 'f12f0555e339b88bb9373776ce4b695c57c71c8f36fff68e96fae1ada4aeac7e', '7ee02d6dca0f259ea7c8fec34725bd031d5232cd7dcc4efe183a29ff27c18250', '2026-08-16 22:03:47', 1),
(319, 2, 'View', 'document', '5', NULL, '::1', NULL, '7ee02d6dca0f259ea7c8fec34725bd031d5232cd7dcc4efe183a29ff27c18250', '7db212850629e694f249044dfdd5bacedd7a06eedf9ecc4f318b28ca99ee2ab5', '2026-08-16 22:03:59', 1),
(320, 2, 'Download', 'document', '5', NULL, '::1', NULL, '7db212850629e694f249044dfdd5bacedd7a06eedf9ecc4f318b28ca99ee2ab5', '2b386afaf1f74eadaed3687e02d81b7c8e1276f0c8a9b1b32190527a040af1d9', '2026-08-16 22:04:02', 1),
(321, 2, 'View', 'document', '4', NULL, '::1', NULL, '2b386afaf1f74eadaed3687e02d81b7c8e1276f0c8a9b1b32190527a040af1d9', '5478fbb6ae17eae33da0861a6462aba2060ac7fc470212d4c9d1782f8d4d5b1b', '2026-08-16 22:04:42', 1),
(322, 2, 'View', 'document', '2', NULL, '::1', NULL, '5478fbb6ae17eae33da0861a6462aba2060ac7fc470212d4c9d1782f8d4d5b1b', '925b3e89b3242d69f01476b4dad68cfae15e654eb16d69dac4ebaa9073025120', '2026-08-16 22:04:52', 1),
(323, 2, 'View', 'document', '1', NULL, '::1', NULL, '925b3e89b3242d69f01476b4dad68cfae15e654eb16d69dac4ebaa9073025120', '18f42984d6be1643c5396827255870cd2a14e054e7208f14f2e834da7d0f7ef4', '2026-08-16 22:04:56', 1),
(324, 2, 'Capture', 'document', '8', 'MS-2026-3424 registered (local)', '::1', NULL, '18f42984d6be1643c5396827255870cd2a14e054e7208f14f2e834da7d0f7ef4', '7e450ee017e3acccc2432b432ef65afdf24d9d3525d73822f19dd44f461ec213', '2026-08-16 22:05:41', 1),
(325, 2, 'View', 'document', '8', NULL, '::1', NULL, '7e450ee017e3acccc2432b432ef65afdf24d9d3525d73822f19dd44f461ec213', '91ffe926562b93e3b080f919268405997b2ec37a498c8732c205c21c11b1ab54', '2026-08-16 22:05:50', 1),
(326, 2, 'Download', 'document', '8', NULL, '::1', NULL, '91ffe926562b93e3b080f919268405997b2ec37a498c8732c205c21c11b1ab54', '24c69c8c1eb29a74fe183ae6dc232803144866e56b015944bb784e105f74e73d', '2026-08-16 22:05:50', 1),
(327, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '24c69c8c1eb29a74fe183ae6dc232803144866e56b015944bb784e105f74e73d', 'cf249c5f8166109e96d9970e5f6eee8e3187b5d32d9ad24a5c6b6295d4ad4fa2', '2026-08-16 22:10:20', 1),
(328, 1, 'Integration', 'integration', 'aws_s3', 'Created folder: smart-upload-cloud-test', '::1', NULL, 'cf249c5f8166109e96d9970e5f6eee8e3187b5d32d9ad24a5c6b6295d4ad4fa2', '4a55400a3719a2165a03cd67cae0c373fccccddb361107757ce9ca42b04c7b90', '2026-08-16 22:10:22', 1),
(329, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '4a55400a3719a2165a03cd67cae0c373fccccddb361107757ce9ca42b04c7b90', 'd54f3bee1f2ae8a95829fd37a1d573fc48295b336bb5c7c5d1c1b81eb379a15b', '2026-08-16 22:10:44', 1),
(330, 1, 'Capture', 'document', '9', 'CS-2026-CLOUDFOLDER1 registered (aws_s3)', '::1', NULL, 'd54f3bee1f2ae8a95829fd37a1d573fc48295b336bb5c7c5d1c1b81eb379a15b', '58522663f8285936e04e4ec51d3818f566f269580a6f6ad36cccef764e1fd40e', '2026-08-16 22:10:45', 1),
(331, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '58522663f8285936e04e4ec51d3818f566f269580a6f6ad36cccef764e1fd40e', '56d45788045fb810d5406167c265903816338db28d2bb896d4ca0b8acd7e135e', '2026-08-16 22:11:00', 1),
(332, 1, 'Download', 'document', '9', NULL, '::1', NULL, '56d45788045fb810d5406167c265903816338db28d2bb896d4ca0b8acd7e135e', '62f386ec452a29a98338cafe9c84b863a421308640677dedca8994ca27e43a3c', '2026-08-16 22:11:01', 1),
(333, 6, 'Login', 'user', '6', 'Password OK, MFA challenge issued', '::1', NULL, '62f386ec452a29a98338cafe9c84b863a421308640677dedca8994ca27e43a3c', '440a4ee694d7bdd8ea3eade7b53f408939a08de2cc3f393e77ba11c945f418bc', '2026-08-16 22:11:14', 1),
(334, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '440a4ee694d7bdd8ea3eade7b53f408939a08de2cc3f393e77ba11c945f418bc', '3149131daac503c6fe0bacc44dbaa0a1f712dddcbaf090f40ae27282d2632d80', '2026-08-16 22:11:29', 1),
(335, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '3149131daac503c6fe0bacc44dbaa0a1f712dddcbaf090f40ae27282d2632d80', 'bdc1691a4062d1f4f4f4cf30184625b65d8950da35af01229fb872e04eb4c80e', '2026-08-16 22:11:42', 1),
(336, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'bdc1691a4062d1f4f4f4cf30184625b65d8950da35af01229fb872e04eb4c80e', '09c989990cbad52b3f17ef1a14864f2ea0c1a8647e46c703554a4dde5d8d43db', '2026-08-16 22:11:42', 1),
(337, 2, 'Integration', 'integration', 'aws_s3', 'Set as active storage provider', '::1', NULL, '09c989990cbad52b3f17ef1a14864f2ea0c1a8647e46c703554a4dde5d8d43db', 'e6137f9fd3cb78a04436cea40d523e58af281966abb428ad1f72c3c93c148766', '2026-08-16 22:12:15', 1),
(338, 6, 'Permission', 'module', 'approvals', 'Denied access to module \"approvals\"', '::1', NULL, 'e6137f9fd3cb78a04436cea40d523e58af281966abb428ad1f72c3c93c148766', 'ea461338d09224b682f344e1bd6ab2becc214ac135bdabeaa35d98f591043fd8', '2026-08-16 22:15:34', 1),
(339, 6, 'Logout', 'user', '6', NULL, '::1', NULL, 'ea461338d09224b682f344e1bd6ab2becc214ac135bdabeaa35d98f591043fd8', '5b6501002169fb374b204d168802f613dbe482a576e80bf8ee92ab8c176fb6a7', '2026-08-16 22:16:00', 1),
(340, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '5b6501002169fb374b204d168802f613dbe482a576e80bf8ee92ab8c176fb6a7', 'dbaa112131bf6dd12e03fb9655e5ea85a17be033522539349e959edb9d9ac907', '2026-08-16 22:16:02', 1),
(341, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'dbaa112131bf6dd12e03fb9655e5ea85a17be033522539349e959edb9d9ac907', 'd7923d441196d9789f5ba35052fa22c159dbc7f90f34765c19e1b5d7a28ae4aa', '2026-08-16 22:16:02', 1),
(342, 1, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, 'd7923d441196d9789f5ba35052fa22c159dbc7f90f34765c19e1b5d7a28ae4aa', '750f837068a42e6e4f8cda0a0169d994194d9dd8433400d9e38414cc54f1918a', '2026-08-16 22:16:16', 1),
(343, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '750f837068a42e6e4f8cda0a0169d994194d9dd8433400d9e38414cc54f1918a', '8425a77b383c351734098396bbee42ac578044f9aaae1091cb7705cf1a872d96', '2026-08-16 22:23:06', 1),
(344, 1, 'Integration', 'integration', 'aws_s3', 'Created folder: browser-ui-test', '::1', NULL, '8425a77b383c351734098396bbee42ac578044f9aaae1091cb7705cf1a872d96', 'dd18340c24eaa6907ccf9a30d201855611772b8f7ad1f0b864fbc3ada2a57f0e', '2026-08-16 22:24:46', 1),
(345, 7, 'Capture', 'document', '10', 'CS-2026-4162 registered (aws_s3)', NULL, NULL, 'dd18340c24eaa6907ccf9a30d201855611772b8f7ad1f0b864fbc3ada2a57f0e', 'ee8dc75ab8ef9e0221142aba5cb98522e296eb14aa70b04d6d5b3f6bf13b0ff2', '2026-08-16 23:04:17', 1),
(346, 7, 'Capture', 'capture_batch', '3', 'watched_folder: 1/1 captured', NULL, NULL, 'ee8dc75ab8ef9e0221142aba5cb98522e296eb14aa70b04d6d5b3f6bf13b0ff2', 'c5c750d06394ec76162a709f73230a16ef060a616d81343a494416556efce9b9', '2026-08-16 23:04:17', 1),
(347, 7, 'Capture', 'document', '11', 'CS-2026-9682 registered (aws_s3)', NULL, NULL, 'c5c750d06394ec76162a709f73230a16ef060a616d81343a494416556efce9b9', '9bdf167065550c47313c5c8e3a7e0d7f0446bf25027f989756fbbe1673534cad', '2026-08-16 23:06:33', 1),
(348, 7, 'Capture', 'capture_batch', '4', 'watched_folder: 1/1 captured', NULL, NULL, '9bdf167065550c47313c5c8e3a7e0d7f0446bf25027f989756fbbe1673534cad', 'efbf246899aab9a7692ec55bfcec5b4b8b4f11f7760d5f12e256df868c3948ed', '2026-08-16 23:06:33', 1),
(349, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'efbf246899aab9a7692ec55bfcec5b4b8b4f11f7760d5f12e256df868c3948ed', '32b895538c5da4738572dc4e3bc4f91d2caf05ea6e2ac760898702a6a5bcab35', '2026-08-16 23:06:57', 1),
(350, 1, 'Download', 'document', '11', NULL, '::1', NULL, '32b895538c5da4738572dc4e3bc4f91d2caf05ea6e2ac760898702a6a5bcab35', '5835a5fdb6dccee326f72e6f00f62a20e1b4a789ea99ec92a22c5412be6cfa58', '2026-08-16 23:06:58', 1),
(351, 1, 'Capture', 'document', '12', 'CS-2026-4113 registered (aws_s3)', '::1', NULL, '5835a5fdb6dccee326f72e6f00f62a20e1b4a789ea99ec92a22c5412be6cfa58', '6f8ed0b017357e58a133300db80956dd20e76905e2f0724d981ac7ca71b78ef3', '2026-08-16 23:07:16', 1),
(352, 1, 'Capture', 'document', '13', 'CS-2026-1767 registered (aws_s3)', '::1', NULL, '6f8ed0b017357e58a133300db80956dd20e76905e2f0724d981ac7ca71b78ef3', '630da820b4810916b0e39ddeb4002c3d22cdd0e771b76049d0213cf43ed4303c', '2026-08-16 23:07:16', 1),
(353, 1, 'Capture', 'capture_batch', '5', 'manual_upload: 2/2 captured', '::1', NULL, '630da820b4810916b0e39ddeb4002c3d22cdd0e771b76049d0213cf43ed4303c', '5ed5492941fec4a30bda1229249e48ccd4ae02398f3d3ad7b36c8345a8ae7a47', '2026-08-16 23:07:16', 1),
(354, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '5ed5492941fec4a30bda1229249e48ccd4ae02398f3d3ad7b36c8345a8ae7a47', 'e902e8cb03b6f0a7e9465c0a453fea4d3f95033ed10e2a4147eee046336ddddf', '2026-08-16 23:07:32', 1),
(355, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'e902e8cb03b6f0a7e9465c0a453fea4d3f95033ed10e2a4147eee046336ddddf', '8ee000610c964ebcee9b038dc116b1faba91ee4df98442cae154b6e1a85b1eaa', '2026-08-16 23:07:32', 1),
(356, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '8ee000610c964ebcee9b038dc116b1faba91ee4df98442cae154b6e1a85b1eaa', 'c4fb1dbdc108b21edbdd7386a0ab81d2a3159532ac6b54d1ea7db8228bc144bd', '2026-08-16 23:07:32', 1),
(357, 1, 'Download', 'capture_batch', 'export', NULL, '::1', NULL, 'c4fb1dbdc108b21edbdd7386a0ab81d2a3159532ac6b54d1ea7db8228bc144bd', 'd71f26962f9500192d1994515e2e2f212c4611064a5075bb166f08971ac5bd4c', '2026-08-16 23:07:32', 1),
(358, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'd71f26962f9500192d1994515e2e2f212c4611064a5075bb166f08971ac5bd4c', '2ce4f8bf66bf653deb95a4ea800d1fd836fcd272ac19afc4b9bae63a292a7884', '2026-08-16 23:07:44', 1),
(359, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '2ce4f8bf66bf653deb95a4ea800d1fd836fcd272ac19afc4b9bae63a292a7884', 'f590b81844b8e8ab53d7af55872080bc0b60903fca1dfaf163f1ed0c4763a147', '2026-08-16 23:08:41', 1),
(360, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'f590b81844b8e8ab53d7af55872080bc0b60903fca1dfaf163f1ed0c4763a147', 'b3252005b77736bd22b3a0868fd4a32480fab0f266a4130d891bd40f827b3584', '2026-08-16 23:33:37', 1),
(361, 1, 'Download', 'capture_batch', 'export', NULL, '::1', NULL, 'b3252005b77736bd22b3a0868fd4a32480fab0f266a4130d891bd40f827b3584', 'f691279b3edda43d02d2009ae2a97fbb588311c74e6e5f968d906bce7bca8c3f', '2026-08-16 23:37:35', 1),
(362, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'f691279b3edda43d02d2009ae2a97fbb588311c74e6e5f968d906bce7bca8c3f', '9708a56e9f2ef4d244a55a28dbb7ee4db6d57db341128bab2140249f35ac210b', '2026-08-17 00:49:47', 1),
(363, 2, 'MFA', 'user', '2', 'TOTP enrolled during login', '::1', NULL, '9708a56e9f2ef4d244a55a28dbb7ee4db6d57db341128bab2140249f35ac210b', 'a5594a9bf368c46703eea5bfd611f1a8749d68e7d48a30f99909ae73b94b494a', '2026-08-17 00:51:24', 1),
(364, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, 'a5594a9bf368c46703eea5bfd611f1a8749d68e7d48a30f99909ae73b94b494a', 'ee2fccef454a4e3c182b28c0ba5b8f6857276078be0304d8127e77bfbbb59d37', '2026-08-17 00:51:24', 1),
(365, 2, 'Backup', 'backup', '1', 'system-backups/pspf_edms-2026-08-16T22-52-02-436Z.sql.enc (306597 bytes, aws_s3)', '::1', NULL, 'ee2fccef454a4e3c182b28c0ba5b8f6857276078be0304d8127e77bfbbb59d37', '3aa7fcea7c4fbf617514756d4a52e1984e2bbd1dea29de4b86af2df079a84d94', '2026-08-17 00:52:05', 1),
(366, 2, 'Restore', 'backup', '2', 'Restored system-backups/pspf_edms-2026-08-16T22-52-42-563Z.sql.enc. documents rows: 13 -> 13. Safety backup id 3.', '::1', NULL, '3aa7fcea7c4fbf617514756d4a52e1984e2bbd1dea29de4b86af2df079a84d94', 'c84b5974e5a39ae3f63c87e67f7d29c826e9553b3266cd871771b65e93faf775', '2026-08-17 00:53:26', 1),
(367, 2, 'Backup', 'backup', '3', 'system-backups/pspf_edms-2026-08-16T22-56-55-621Z.sql.enc (222290 bytes, aws_s3)', '::1', NULL, 'c84b5974e5a39ae3f63c87e67f7d29c826e9553b3266cd871771b65e93faf775', 'e22e9577684280d4cb99ed5fb14d6317e95edf4a18fed45fedda595c216eaa81', '2026-08-17 00:56:58', 1),
(368, 2, 'Restore', 'backup', '3', 'Restore started (safety backup follows)', '::1', NULL, 'e22e9577684280d4cb99ed5fb14d6317e95edf4a18fed45fedda595c216eaa81', '1b732890e517b4453b2369f9ff2f5f6eb36b4d767d49fca8a16cc209e1a9caf9', '2026-08-17 00:57:31', 1),
(369, 2, 'Backup', 'backup', '4', 'system-backups/pspf_edms-2026-08-16T22-57-31-628Z.sql.enc (222500 bytes, aws_s3)', '::1', NULL, '1b732890e517b4453b2369f9ff2f5f6eb36b4d767d49fca8a16cc209e1a9caf9', '8cb2515488aa93445a528c864a128d2b3dfbe5a5b52fa691e5bab9b5d472df79', '2026-08-17 00:57:34', 1),
(370, 2, 'Restore', 'backup', '3', 'Restored system-backups/pspf_edms-2026-08-16T22-56-55-621Z.sql.enc. documents rows: 13 -> 13. Safety backup id 4.', '::1', NULL, '8cb2515488aa93445a528c864a128d2b3dfbe5a5b52fa691e5bab9b5d472df79', 'f2d2ff83532357cc5202b747611b742cdd91bb7222c29adece70573923f950b8', '2026-08-17 00:57:37', 1),
(371, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'f2d2ff83532357cc5202b747611b742cdd91bb7222c29adece70573923f950b8', 'd654c4015f643ada2877fa6c664b0915f03112ef0fa2cbaeddf80ffb060255d7', '2026-08-17 00:58:10', 1),
(372, 1, 'Permission', 'module', 'users', 'Denied access to module \"users\"', '::1', NULL, 'd654c4015f643ada2877fa6c664b0915f03112ef0fa2cbaeddf80ffb060255d7', 'd4526e16f644424d0ba9d901f21cb40a7aa6107f2e8af1cfd607bf7ccb8e7cb4', '2026-08-17 00:58:22', 1),
(373, 1, 'Permission', 'module', 'departments', 'Denied access to module \"departments\"', '::1', NULL, 'd4526e16f644424d0ba9d901f21cb40a7aa6107f2e8af1cfd607bf7ccb8e7cb4', '35bbcb333a420bfdc32a87290d6bab8a022c000cc27f621c263d7e7e0d09cb29', '2026-08-17 00:58:22', 1),
(374, 1, 'Permission', 'module', 'settings', 'Denied access to module \"settings\"', '::1', NULL, '35bbcb333a420bfdc32a87290d6bab8a022c000cc27f621c263d7e7e0d09cb29', '0921a9bbce6c825f755d81ab368bf4f3f86d68a655e203007ba8d9a57a819cc5', '2026-08-17 00:58:22', 1),
(375, 1, 'Permission', 'route', '/api/backup', 'Denied — role Records Officer not in [System Administrator]', '::1', NULL, '0921a9bbce6c825f755d81ab368bf4f3f86d68a655e203007ba8d9a57a819cc5', '441823309cb317635607706d3d4c23184ec86399cc676b20e34ec851a12a526d', '2026-08-17 00:58:23', 1),
(376, 1, 'Permission', 'route', '/api/document-types', 'Denied — role Records Officer not in [Records Manager, System Administrator]', '::1', NULL, '441823309cb317635607706d3d4c23184ec86399cc676b20e34ec851a12a526d', '80ad4d7ef981f068de79aa91062ecb37b17794729f5af9a989a038d76f11a0b5', '2026-08-17 00:58:23', 1),
(377, 2, 'Create', 'document_type', '6', 'Test Type', '::1', NULL, '80ad4d7ef981f068de79aa91062ecb37b17794729f5af9a989a038d76f11a0b5', '0ca757008382928af64a6a3cb1f56ad5fba3e513c381308104096269a3eb83e9', '2026-08-17 00:58:23', 1),
(378, 2, 'Create', 'department', '6', 'Test Dept', '::1', NULL, '0ca757008382928af64a6a3cb1f56ad5fba3e513c381308104096269a3eb83e9', '5e1e319d129b4b0d6db8d6cf485b64d9bcb858b8b99fb18835117bee4126d36b', '2026-08-17 00:58:34', 1),
(379, 2, 'Edit', 'department', '6', NULL, '::1', NULL, '5e1e319d129b4b0d6db8d6cf485b64d9bcb858b8b99fb18835117bee4126d36b', '3a8b8e7ccf6d17abaae8c597df061ee8eba8c042f29faff275b38b47c819e6d3', '2026-08-17 00:58:34', 1),
(380, 2, 'Delete', 'department', '6', 'Test Dept', '::1', NULL, '3a8b8e7ccf6d17abaae8c597df061ee8eba8c042f29faff275b38b47c819e6d3', '6f5b0f94921a60e22271be38c0821a51c59718d155fbacc9cab044c9ff67cd59', '2026-08-17 00:58:34', 1),
(381, 2, 'Create', 'retention_class', '5', 'Test class', '::1', NULL, '6f5b0f94921a60e22271be38c0821a51c59718d155fbacc9cab044c9ff67cd59', '43b4e2be2607e7c75f60d1e7d040ac90542ca9352831c7eb18abb70b42ddd4a3', '2026-08-17 00:58:34', 1),
(382, 2, 'Create', 'user', '8', 'newtest@pspf.test (Records Officer)', '::1', NULL, '43b4e2be2607e7c75f60d1e7d040ac90542ca9352831c7eb18abb70b42ddd4a3', 'd956f7e0d49fe0a475e3ab3eb26d661a471ad0e0afbcde94cd032b42fb8484ca', '2026-08-17 00:58:35', 1),
(383, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, 'd956f7e0d49fe0a475e3ab3eb26d661a471ad0e0afbcde94cd032b42fb8484ca', 'd74ba45e36d0ae5503451814b2266d0bdd2aca71d9dbc6ee76c0a73b7fd5d3e4', '2026-08-17 00:58:44', 1),
(384, 2, 'Create', 'folder', '2', 'Scratch Folder Test', '::1', NULL, 'd74ba45e36d0ae5503451814b2266d0bdd2aca71d9dbc6ee76c0a73b7fd5d3e4', '60939f443687111bdf910f1f6a7a6428a6edc3022e08d63cf14718761c97a697', '2026-08-17 00:59:06', 1),
(385, 2, 'Edit', 'folder', '2', 'Scratch Folder Renamed', '::1', NULL, '60939f443687111bdf910f1f6a7a6428a6edc3022e08d63cf14718761c97a697', '3a4a25f2dd6388699eb9ba9d708650940daa8f643a006aa8badf30f85528c1e6', '2026-08-17 00:59:06', 1),
(386, 2, 'Delete', 'folder', '2', 'Scratch Folder Renamed', '::1', NULL, '3a4a25f2dd6388699eb9ba9d708650940daa8f643a006aa8badf30f85528c1e6', '6e21eedcefdcfc58b06ccdb10bb2c87c49934d720ec9f82d9b5452d54ad835f4', '2026-08-17 00:59:06', 1),
(387, 2, 'Delete', 'user', '8', 'Deactivated newtest@pspf.test', '::1', NULL, '6e21eedcefdcfc58b06ccdb10bb2c87c49934d720ec9f82d9b5452d54ad835f4', 'a142f2c682e113321db4fe399558fe75ccd27236a8558c7bbb5e91871610b944', '2026-08-17 00:59:06', 1),
(388, 2, 'Edit', 'document', '5', NULL, '::1', NULL, 'a142f2c682e113321db4fe399558fe75ccd27236a8558c7bbb5e91871610b944', '638363ee5ea8434d568670f2dccb2e2c696bde049ce08d323d7163c05675db1f', '2026-08-17 00:59:32', 1),
(389, 2, 'Edit', 'system_setting', 'confidential_reason_required', 'true -> false', '::1', NULL, '638363ee5ea8434d568670f2dccb2e2c696bde049ce08d323d7163c05675db1f', '73d59c7a0a0027b2cb72dd59314dfa0fa48623459655161501fe6ef39d02c3b5', '2026-08-17 00:59:32', 1),
(390, 2, 'Edit', 'system_setting', 'confidential_reason_required', 'false -> true', '::1', NULL, '73d59c7a0a0027b2cb72dd59314dfa0fa48623459655161501fe6ef39d02c3b5', '22340ebf118d5d5be58ebc0723424990824fd58ebd2c674f4fc8ef7a05608dff', '2026-08-17 00:59:32', 1),
(391, 2, 'Create', 'workflow', '2', 'Test WF', '::1', NULL, '22340ebf118d5d5be58ebc0723424990824fd58ebd2c674f4fc8ef7a05608dff', 'e72dcd38a1b4e37c4bf77e5817fae10ad2915422f4c18a2f2266d4c47000137d', '2026-08-17 01:01:42', 1),
(392, 2, 'Edit', 'workflow', '2', NULL, '::1', NULL, 'e72dcd38a1b4e37c4bf77e5817fae10ad2915422f4c18a2f2266d4c47000137d', '3b914577edcfab418f9d414c7a78cb5c4271b1e2292df525e962d4fb8738ed88', '2026-08-17 01:01:43', 1),
(393, 2, 'Delete', 'workflow', '2', 'Test WF', '::1', NULL, '3b914577edcfab418f9d414c7a78cb5c4271b1e2292df525e962d4fb8738ed88', '2fe9bb6b895287023f937c34b0679bbca314d760aa00e6e0e649623f17b93cb4', '2026-08-17 01:01:43', 1),
(394, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '2fe9bb6b895287023f937c34b0679bbca314d760aa00e6e0e649623f17b93cb4', 'e75ef7fe123d89c04710dd0290ef3aac421f7bc8fa1fd75f9adafeb1559e9247', '2026-08-17 01:03:17', 1),
(395, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'e75ef7fe123d89c04710dd0290ef3aac421f7bc8fa1fd75f9adafeb1559e9247', '86d18cab9164346a20d38ed48a0c20223ca2380452e4fe62555f961ad2e5f17b', '2026-08-17 01:48:19', 1),
(396, 1, 'Permission', 'module', 'settings', 'Denied access to module \"settings\"', '::1', NULL, '86d18cab9164346a20d38ed48a0c20223ca2380452e4fe62555f961ad2e5f17b', '2c42e09883696d8359195320a98c4e2c924292d2ad9ecf179a68f01388111f98', '2026-08-17 01:50:27', 1),
(397, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '2c42e09883696d8359195320a98c4e2c924292d2ad9ecf179a68f01388111f98', '58c9a83c39bdff81e91771a3f85ed405324cccb5103b18c29af33f73b251ae8d', '2026-08-17 02:00:48', 1),
(398, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '58c9a83c39bdff81e91771a3f85ed405324cccb5103b18c29af33f73b251ae8d', '66b19b8a854e529b15030cc2f72d1252e1412d3c3e18bac09dd1d172a8323f65', '2026-08-17 10:55:34', 1),
(399, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '66b19b8a854e529b15030cc2f72d1252e1412d3c3e18bac09dd1d172a8323f65', 'de8ca6768a98459ccbd89fbf1c73ff106d522f6af3375517ffd5ee5b52fa5c57', '2026-08-17 10:56:24', 1),
(400, 2, 'Create', 'workflow', '3', 'Finance Sign-off', '::1', NULL, 'de8ca6768a98459ccbd89fbf1c73ff106d522f6af3375517ffd5ee5b52fa5c57', 'c621a9ccd4c45f1f9b57094c15688cb37ad2ace888474deb44b5b9111e9bac76', '2026-08-17 10:58:38', 1),
(401, 2, 'Create', 'workflow', '4', 'Claim Approval', '::1', NULL, 'c621a9ccd4c45f1f9b57094c15688cb37ad2ace888474deb44b5b9111e9bac76', '76b205acb119d353443ebd6706cacca1f93406532f3e643e3769a601e1e9a230', '2026-08-17 11:01:34', 1),
(402, 7, 'Capture', 'document', '14', 'PV-2026-7673 registered (aws_s3)', NULL, NULL, '76b205acb119d353443ebd6706cacca1f93406532f3e643e3769a601e1e9a230', 'd1dfefb8b2cb7efd0fb08581a9c8768beabad2d73e9f63171cbff23af3017f19', '2026-08-17 11:02:00', 1),
(403, 7, 'Capture', 'capture_batch', '6', 'watched_folder: 1/1 captured', NULL, NULL, 'd1dfefb8b2cb7efd0fb08581a9c8768beabad2d73e9f63171cbff23af3017f19', '45068380d6ca133372fe6215484b28584669eb1030cba52b0d9b1b21cc9a9c3d', '2026-08-17 11:02:00', 1),
(404, NULL, 'Edit', 'document', '14', 'Workflow \"4\" started', NULL, NULL, '45068380d6ca133372fe6215484b28584669eb1030cba52b0d9b1b21cc9a9c3d', '652b8baf2e5e07e701d42838a5a69ea51f53f172d7763f091b46454dcc6235c2', '2026-08-17 11:02:00', 1),
(405, 2, 'Logout', 'user', '2', NULL, '::1', NULL, '652b8baf2e5e07e701d42838a5a69ea51f53f172d7763f091b46454dcc6235c2', '2434e1d7f86348106c20367dcfb5be437a0d60a3cc7cbf4a1b4e509fe2318b4d', '2026-08-17 11:03:16', 1),
(406, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '2434e1d7f86348106c20367dcfb5be437a0d60a3cc7cbf4a1b4e509fe2318b4d', '71f4f70e328a205c728c474e1cc83aad5cb859470ee25da2e804c0d83a74863a', '2026-08-17 11:04:31', 1),
(407, NULL, 'Edit', 'document', '14', 'Workflow \"3\" started', '::1', NULL, '71f4f70e328a205c728c474e1cc83aad5cb859470ee25da2e804c0d83a74863a', '297f179aa5282416b8c3188a4eb6d0c613193c3400888e02827e77ebac280b7f', '2026-08-17 11:05:16', 1),
(408, 4, 'Approve', 'document', '14', 'approved', '::1', NULL, '297f179aa5282416b8c3188a4eb6d0c613193c3400888e02827e77ebac280b7f', 'a34a46f29277482299d80c449ef804e7b0758a889055cc39dbdf1e0b3c3c0e41', '2026-08-17 11:05:16', 1),
(409, 4, 'Logout', 'user', '4', NULL, '::1', NULL, 'a34a46f29277482299d80c449ef804e7b0758a889055cc39dbdf1e0b3c3c0e41', 'ddcf9f7906aab5d491d6fd79318f1f8e29c0eef6860b349393fcf322544356a7', '2026-08-17 11:07:45', 1),
(410, 9, 'Login', 'user', '9', 'Password OK, MFA challenge issued', '::1', NULL, 'ddcf9f7906aab5d491d6fd79318f1f8e29c0eef6860b349393fcf322544356a7', 'bd6b1071299a57a159228aa30d0dea6b64bc477b5e9c4d776499294c3d104859', '2026-08-17 11:08:39', 1),
(411, 9, 'MFA', 'user', '9', 'MFA satisfied, login complete', '::1', NULL, 'bd6b1071299a57a159228aa30d0dea6b64bc477b5e9c4d776499294c3d104859', '34d3eb27bfeac992ab61cc1136b837b00307719ffe20d30609f5b1434b868ebc', '2026-08-17 11:09:25', 1),
(412, 9, 'View', 'document', '14', NULL, '::1', NULL, '34d3eb27bfeac992ab61cc1136b837b00307719ffe20d30609f5b1434b868ebc', '3e226c09e42605dbb9a57bde30019ba443aa4796f71d953b144d2aed23eb4a64', '2026-08-17 11:10:36', 1),
(413, 9, 'Download', 'document', '14', NULL, '::1', NULL, '3e226c09e42605dbb9a57bde30019ba443aa4796f71d953b144d2aed23eb4a64', '8237d769ddd440339c55d5a00c1764f5ef2daa68b10c81fcebc4bbe4addf5b60', '2026-08-17 11:10:38', 1),
(414, 9, 'Approve', 'document', '14', 'approved', '::1', NULL, '8237d769ddd440339c55d5a00c1764f5ef2daa68b10c81fcebc4bbe4addf5b60', 'f22a584828b611f98d6abf9e384388d0daba2828d2c40e2aac33c9bcf840db62', '2026-08-17 11:11:43', 1),
(415, 7, 'Capture', 'capture_batch', '7', 'watched_folder: 0/1 captured', NULL, NULL, 'f22a584828b611f98d6abf9e384388d0daba2828d2c40e2aac33c9bcf840db62', 'fe4085a346bd1d0eab04358bd13d71b91459a55ff25341958499d51c498a8bd4', '2026-08-17 11:12:19', 1),
(416, 9, 'Logout', 'user', '9', NULL, '::1', NULL, 'fe4085a346bd1d0eab04358bd13d71b91459a55ff25341958499d51c498a8bd4', '329f2ab79e22a3a32538686a918bedd7934aac60a8c10f032d9a0630ae93a4d6', '2026-08-17 11:13:16', 1),
(417, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '329f2ab79e22a3a32538686a918bedd7934aac60a8c10f032d9a0630ae93a4d6', '12609e720850857574cc95421e4f7a10f06e8c6799ee4961a8ddd875e71fe1a7', '2026-08-17 11:14:08', 1),
(418, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '12609e720850857574cc95421e4f7a10f06e8c6799ee4961a8ddd875e71fe1a7', 'cd884a273724eb279bb192d0f502b6184d59197d01e1f586591635c5a40e953e', '2026-08-17 11:15:05', 1),
(419, 7, 'Capture', 'document', '15', 'PV-2026-0334 registered (aws_s3)', NULL, NULL, 'cd884a273724eb279bb192d0f502b6184d59197d01e1f586591635c5a40e953e', '54efb7faab551fa6b20fc466685ee1dfd2df724e79f644addf5a7f2b387932cd', '2026-08-17 11:18:20', 1),
(420, 7, 'Capture', 'capture_batch', '8', 'watched_folder: 1/1 captured', NULL, NULL, '54efb7faab551fa6b20fc466685ee1dfd2df724e79f644addf5a7f2b387932cd', '3b1309c3d35127e27206d7882aaba68bc51c26c6fce0ccf0185554cbea93a91d', '2026-08-17 11:18:20', 1);
INSERT INTO `audit_log` (`id`, `user_id`, `action`, `record_type`, `record_id`, `detail`, `ip_address`, `user_agent`, `prev_hash`, `entry_hash`, `created_at`, `company_id`) VALUES
(421, NULL, 'Edit', 'document', '15', 'Workflow \"4\" started', NULL, NULL, '3b1309c3d35127e27206d7882aaba68bc51c26c6fce0ccf0185554cbea93a91d', 'e4f417cb5f46cf5f17eaa0f5ec0af0288afeae330d5b6e9ef9fc8ab2143649db', '2026-08-17 11:18:20', 1),
(422, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'e4f417cb5f46cf5f17eaa0f5ec0af0288afeae330d5b6e9ef9fc8ab2143649db', '242ac15c5c043e75b2f7dd4ffe667e11d05cc0af4f6bdca95aed4aa63a7accbd', '2026-08-17 11:19:28', 1),
(423, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '242ac15c5c043e75b2f7dd4ffe667e11d05cc0af4f6bdca95aed4aa63a7accbd', 'b03920c62d6e1371014e12b41d6b42098221236abd76756988ec2057de2f00bb', '2026-08-17 11:21:16', 1),
(424, 4, 'Approve', 'document', '15', 'rejected', '::1', NULL, 'b03920c62d6e1371014e12b41d6b42098221236abd76756988ec2057de2f00bb', 'f4150545e3bfbd622616ee3f26cd6392d2a03232eda040734f1648e985ff80fa', '2026-08-17 11:22:28', 1),
(425, 7, 'Capture', 'document', '16', 'PV-2026-2568 registered (aws_s3)', NULL, NULL, 'f4150545e3bfbd622616ee3f26cd6392d2a03232eda040734f1648e985ff80fa', 'f97c2d8504198a514de354351bf15556e51a1c243b5a351c65b7476dfa08e4a7', '2026-08-17 11:23:00', 1),
(426, 7, 'Capture', 'capture_batch', '9', 'watched_folder: 1/1 captured', NULL, NULL, 'f97c2d8504198a514de354351bf15556e51a1c243b5a351c65b7476dfa08e4a7', '201968d1ed908fcea3069632edc8770fe664b61157ad0d53ff1748d83f99e709', '2026-08-17 11:23:00', 1),
(427, NULL, 'Edit', 'document', '16', 'Workflow \"4\" started', NULL, NULL, '201968d1ed908fcea3069632edc8770fe664b61157ad0d53ff1748d83f99e709', '847a9bd7a1a748318a732a0f15654b429bbecf11886fd91780a43bdf08905c90', '2026-08-17 11:23:00', 1),
(428, NULL, 'Approve', 'document', '16', 'escalated (step \"Manager review\" -> Records Manager)', NULL, NULL, '847a9bd7a1a748318a732a0f15654b429bbecf11886fd91780a43bdf08905c90', '13ad62fbbdf83d0e9b333950e86d668fcd5238d1cc8922839d3a8fe8d1e4a455', '2026-08-17 11:23:58', 1),
(429, 4, 'Permission', 'route', '/api/backup', 'Denied — role Approving Manager not in [System Administrator]', '::1', NULL, '13ad62fbbdf83d0e9b333950e86d668fcd5238d1cc8922839d3a8fe8d1e4a455', '172e22384f4ea58db0565091cf347d4b1c968eecfd6ff10d8a966588763e9e9f', '2026-08-17 11:24:00', 1),
(430, 4, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, '172e22384f4ea58db0565091cf347d4b1c968eecfd6ff10d8a966588763e9e9f', 'f197a2a9e6958057c775817e9ffd7aad6fffc58834ad58a58c31780e29ed8c04', '2026-08-17 11:29:34', 1),
(431, 4, 'Logout', 'user', '4', NULL, '::1', NULL, 'f197a2a9e6958057c775817e9ffd7aad6fffc58834ad58a58c31780e29ed8c04', 'c206259a1ecbd4c34444f9820f290e835789d37d3eee07d746d205ae8f2fcbc0', '2026-08-17 11:29:50', 1),
(432, NULL, 'Login failed', 'user', 'manager@pspf.test', 'AD bind failed: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, 'c206259a1ecbd4c34444f9820f290e835789d37d3eee07d746d205ae8f2fcbc0', 'ef7e9107869c33697bb280a4fcf94deb94f5675d165929beb8d8c03551b970f7', '2026-08-17 12:08:42', 1),
(433, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'ef7e9107869c33697bb280a4fcf94deb94f5675d165929beb8d8c03551b970f7', '3b9f8cad5fc229c2838af309b34b01d9c1b24aa8b71848b953ee02602d359b1c', '2026-08-17 12:10:13', 1),
(434, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '3b9f8cad5fc229c2838af309b34b01d9c1b24aa8b71848b953ee02602d359b1c', '975b2b2a4ec234a8217591a89264580ef17926f0045e7cfe3b9f9c2fccab7d1f', '2026-08-17 12:11:16', 1),
(435, 2, 'Integration', 'integration', 'ad', 'Test connection: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, '975b2b2a4ec234a8217591a89264580ef17926f0045e7cfe3b9f9c2fccab7d1f', '376d7f543889d5b6e4e16eedc8007855b15644dd8f1853bf5812d78a34dd946a', '2026-08-17 12:12:58', 1),
(436, 2, 'Create', 'user', '10', 'admin@test.com (System Administrator)', '::1', NULL, '376d7f543889d5b6e4e16eedc8007855b15644dd8f1853bf5812d78a34dd946a', 'fb2b533cd00c8e5edbed89ef8f57425c0dc80c0c5fd1284f2a9f0d342d23d1c6', '2026-08-17 12:23:32', 1),
(437, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'fb2b533cd00c8e5edbed89ef8f57425c0dc80c0c5fd1284f2a9f0d342d23d1c6', 'b117db6ad9662543965d5d540b968075993ab82d3e8521e5c81cee9c8b4c7ef7', '2026-08-17 12:25:24', 1),
(438, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, 'b117db6ad9662543965d5d540b968075993ab82d3e8521e5c81cee9c8b4c7ef7', '207a876233e27c621a9b1ede2c2f99dadc44a43a1179c8af7f10480b0147b973', '2026-08-17 12:25:52', 1),
(439, 10, 'MFA', 'user', '10', 'Backup codes regenerated', '::1', NULL, '207a876233e27c621a9b1ede2c2f99dadc44a43a1179c8af7f10480b0147b973', 'a762f836e1ca1535bedb078dfa7c657c94da8b6ccb507b872c0ffd3fcb2304b7', '2026-08-17 12:38:51', 1),
(440, 10, 'MFA', 'user', '10', 'TOTP enrolled', '::1', NULL, 'a762f836e1ca1535bedb078dfa7c657c94da8b6ccb507b872c0ffd3fcb2304b7', 'a7c0c32ad5b7b7427a14573a1c00c4829233ce0c709d8532c1dbdaebab7335a1', '2026-08-17 12:46:54', 1),
(441, 10, 'Logout', 'user', '10', NULL, '::1', NULL, 'a7c0c32ad5b7b7427a14573a1c00c4829233ce0c709d8532c1dbdaebab7335a1', '2ee9e65155b35da97e1d238890675bd576c31020f0a330cf8f0385ebccc54249', '2026-08-17 12:48:12', 1),
(442, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '2ee9e65155b35da97e1d238890675bd576c31020f0a330cf8f0385ebccc54249', '07ed2ebde3a0666d98488f21963278b9f46504c2b11e7dcf2c24bd29612b48d7', '2026-08-17 12:48:38', 1),
(443, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '07ed2ebde3a0666d98488f21963278b9f46504c2b11e7dcf2c24bd29612b48d7', 'ad4360fbf46a3932aefb8d92f832ff38991f973de95acbd8df16899f8c75c0ea', '2026-08-17 12:48:54', 1),
(444, 10, 'Integration', 'integration', 'ad', 'Test connection: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, 'ad4360fbf46a3932aefb8d92f832ff38991f973de95acbd8df16899f8c75c0ea', '783e4013c7ef5d8746253ba84819e1d77f5ea0ed12c488f99cdf17a778f06cfe', '2026-08-17 13:18:55', 1),
(445, 10, 'Integration', 'integration', 'watched_folder', 'Test connection: Watching C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\watched-intake', '::1', NULL, '783e4013c7ef5d8746253ba84819e1d77f5ea0ed12c488f99cdf17a778f06cfe', '09c68848530c86a6a5a70ff7e44b614f31bfeabf5b9beb5bdbe3371b3b99ef37', '2026-08-17 13:19:15', 1),
(446, 2, 'Download', 'audit_log', 'export', '445 rows', '::1', NULL, '09c68848530c86a6a5a70ff7e44b614f31bfeabf5b9beb5bdbe3371b3b99ef37', '31205583eec1ae17b3b59843a2171004b20e9be058a2f2bfa03b08b822e30722', '2026-08-17 13:21:08', 1),
(447, 2, 'Download', 'audit_log', 'export', '98 rows', '::1', NULL, '31205583eec1ae17b3b59843a2171004b20e9be058a2f2bfa03b08b822e30722', '9ce603fd4ee3de0bdf588bf823a868bce057f13b7eaacb5346a0ae37538f6a06', '2026-08-17 13:21:08', 1),
(448, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '9ce603fd4ee3de0bdf588bf823a868bce057f13b7eaacb5346a0ae37538f6a06', 'f1e1c6439c42c9df07621675405143520dd7e9375ca5c34e91cbc5f6a0480ae2', '2026-08-17 13:31:01', 1),
(449, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'f1e1c6439c42c9df07621675405143520dd7e9375ca5c34e91cbc5f6a0480ae2', 'bc97ce37f234593303148100f579e6f58dce1edd67f8e2fb33bc75c42547fbfd', '2026-08-17 13:32:31', 1),
(450, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, 'bc97ce37f234593303148100f579e6f58dce1edd67f8e2fb33bc75c42547fbfd', '43eb049a9038a711d111d185b801d470f7aeeb53a39a4f93bee39b06955ae962', '2026-08-17 13:34:32', 1),
(451, 2, 'Edit', 'user', '1', 'Department changed to 4', '::1', NULL, '43eb049a9038a711d111d185b801d470f7aeeb53a39a4f93bee39b06955ae962', '9ff0b04f7bde5eb7dc84194fb4bb6d99d2f70464e01f45538979c7b9fdd313f2', '2026-08-17 13:58:00', 1),
(452, 2, 'Edit', 'user', '3', 'Password reset by administrator', '::1', NULL, '9ff0b04f7bde5eb7dc84194fb4bb6d99d2f70464e01f45538979c7b9fdd313f2', 'f59d4d1b90cd0c399ba89618169e11120dc466c46ed767b41dc65eef582cca39', '2026-08-17 14:01:32', 1),
(453, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'f59d4d1b90cd0c399ba89618169e11120dc466c46ed767b41dc65eef582cca39', 'a84a91955cd0a07c0cac6eeb3f2c8e8a4e23ccd56c3d67faf0a4b1b167366baf', '2026-08-17 14:44:13', 1),
(454, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'a84a91955cd0a07c0cac6eeb3f2c8e8a4e23ccd56c3d67faf0a4b1b167366baf', '62c8cf481998e44ca0056085743968a343c3d820e4af616b3830126d835b1bae', '2026-08-17 14:45:04', 1),
(455, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '62c8cf481998e44ca0056085743968a343c3d820e4af616b3830126d835b1bae', 'e90524afac566d15a5e393f2189e9686d7597930ac829b21d7cc795ac5592786', '2026-08-17 14:45:12', 1),
(456, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'e90524afac566d15a5e393f2189e9686d7597930ac829b21d7cc795ac5592786', '4254ac2fc7603f11d50ac218166b962593041b55fd6108c6af67b9ba30dcb1a7', '2026-08-17 14:46:01', 1),
(457, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '4254ac2fc7603f11d50ac218166b962593041b55fd6108c6af67b9ba30dcb1a7', '26edc99cbc7750b51910bb05065fe4e7d017323f8722d0b4cbee7d8ada7563cd', '2026-08-17 14:49:45', 1),
(458, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '26edc99cbc7750b51910bb05065fe4e7d017323f8722d0b4cbee7d8ada7563cd', 'e13df0bdcd11c345aec9cf67250ac06d3c6eb2aa17db722a3eafdfafc49022e0', '2026-08-17 14:50:13', 1),
(459, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'e13df0bdcd11c345aec9cf67250ac06d3c6eb2aa17db722a3eafdfafc49022e0', '49aa8c03204d1e67c9c757028a97cf9420a4b2c339e43d9033ed5862598f7d7b', '2026-08-17 14:50:33', 1),
(460, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '49aa8c03204d1e67c9c757028a97cf9420a4b2c339e43d9033ed5862598f7d7b', '6827c21572646ac5d35b1b4fae95bd80cb72181ba756a3581507990aff2864a2', '2026-08-17 14:50:33', 1),
(461, 10, 'Integration', 'integration', 'sms', 'Test connection: VONAGE_API_KEY / VONAGE_API_SECRET are not set in the environment', '::1', NULL, '6827c21572646ac5d35b1b4fae95bd80cb72181ba756a3581507990aff2864a2', '63427c758f1346d59039382aca66f0798a673f1917f60f85659e343686f58f8b', '2026-08-17 14:50:42', 1),
(462, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '63427c758f1346d59039382aca66f0798a673f1917f60f85659e343686f58f8b', '51bb0f05d82d66131fb32955a6d529e3d868046871617668bb27133b6f926eed', '2026-08-17 14:51:41', 1),
(463, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '51bb0f05d82d66131fb32955a6d529e3d868046871617668bb27133b6f926eed', 'a6cff1be1620de727a9d24e760913357728cfe359b592495536fb47e59d967ad', '2026-08-17 14:54:16', 1),
(464, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'a6cff1be1620de727a9d24e760913357728cfe359b592495536fb47e59d967ad', 'caa85b2d360f52284755c604a8edf4d3444b89fe2db0a7f3b63192aae43c31be', '2026-08-17 14:54:16', 1),
(465, 10, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €2.00', '::1', NULL, 'caa85b2d360f52284755c604a8edf4d3444b89fe2db0a7f3b63192aae43c31be', 'e639814089b9965756861dc1c1a4e98ba7672d6555d3bb2950b80bf65d1cd5b2', '2026-08-17 14:54:18', 1),
(466, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'e639814089b9965756861dc1c1a4e98ba7672d6555d3bb2950b80bf65d1cd5b2', '8134a2538f606dc25698868d7a793bcc1ccb8dfa834fe1f3600bac1cb014bd4e', '2026-08-17 14:54:30', 1),
(467, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '8134a2538f606dc25698868d7a793bcc1ccb8dfa834fe1f3600bac1cb014bd4e', 'abc905e3ea32b4a5bec5b4caf92691ee8b0d77dc01827dc6f4beab4f12350193', '2026-08-17 16:34:26', 1),
(468, NULL, 'Login failed', 'user', 'admin@test.com', 'AD bind failed: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, 'abc905e3ea32b4a5bec5b4caf92691ee8b0d77dc01827dc6f4beab4f12350193', 'c7c086821b8f554f4b0dbc80b9013a67ed7b36f5d524d791b93730790ea5bad9', '2026-08-17 16:35:27', 1),
(469, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'c7c086821b8f554f4b0dbc80b9013a67ed7b36f5d524d791b93730790ea5bad9', '5dc2230d781053f186d8841a7ea1887ab4a5b4ec6ff0292a063cd00d39f02757', '2026-08-17 16:35:44', 1),
(470, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '5dc2230d781053f186d8841a7ea1887ab4a5b4ec6ff0292a063cd00d39f02757', 'b4f77b8e4bc6b9361a2e94f71dc02bdb69a0be584806786a02b2241835e4bd2e', '2026-08-17 16:36:26', 1),
(471, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'b4f77b8e4bc6b9361a2e94f71dc02bdb69a0be584806786a02b2241835e4bd2e', '7166d40a4a597ba9e93ab3aff9a61b445a58837980b6ba5588d14579e82dfa00', '2026-08-17 16:37:02', 1),
(472, 10, 'Integration', 'integration', 'ad', 'Test connection: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, '7166d40a4a597ba9e93ab3aff9a61b445a58837980b6ba5588d14579e82dfa00', 'd516e0871de684618a5abb87e70f6a5ece1a8dadd753d0ff487b4c4e785cd74a', '2026-08-17 16:57:20', 1),
(473, 10, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €1.77', '::1', NULL, 'd516e0871de684618a5abb87e70f6a5ece1a8dadd753d0ff487b4c4e785cd74a', '1be9355d03d1cbb3d7e64d16fc886f20d6adc2e598e686e6df7a7740c0b23e9f', '2026-08-17 16:57:39', 1),
(474, 10, 'Backup', 'backup', '5', 'system-backups/pspf_edms-2026-08-17T15-10-25-744Z.sql.enc (235658 bytes, aws_s3)', '::1', NULL, '1be9355d03d1cbb3d7e64d16fc886f20d6adc2e598e686e6df7a7740c0b23e9f', 'fa6b022ae39c6bf4f7cb183630e3c4b1acb552cc5246e2cdd2b17bed86f672a4', '2026-08-17 17:10:29', 1),
(475, 10, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €1.77', '::1', NULL, 'fa6b022ae39c6bf4f7cb183630e3c4b1acb552cc5246e2cdd2b17bed86f672a4', '5c53b886972082838fcb96f546529b208c3a662f73f2b067237c3674d6f95957', '2026-08-17 17:11:15', 1),
(476, 10, 'Integration', 'integration', 'ad', 'Test connection: getaddrinfo ENOTFOUND dc01.pspf.local', '::1', NULL, '5c53b886972082838fcb96f546529b208c3a662f73f2b067237c3674d6f95957', '4747095ab7e054d50c2a8e0dd13ccab070f1d090407d5c787d5f59f7a5f6dcc0', '2026-08-17 17:11:43', 1),
(477, 10, 'View', 'document', '16', NULL, '::1', NULL, '4747095ab7e054d50c2a8e0dd13ccab070f1d090407d5c787d5f59f7a5f6dcc0', '7d98383eec80aeb3af4a0030fb78f4d401535528897738d10527f2dcc0158257', '2026-08-17 18:41:03', 1),
(478, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '7d98383eec80aeb3af4a0030fb78f4d401535528897738d10527f2dcc0158257', 'b4e8375ad6b7365c3caec6d4eb9731d9e1823659602a035ccf4a8333fd6ca700', '2026-08-17 18:44:51', 1),
(479, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'b4e8375ad6b7365c3caec6d4eb9731d9e1823659602a035ccf4a8333fd6ca700', '153a625b4776ed34add9770b9f64c54deb1c32ab20ac636984de8db08d3c0d73', '2026-08-17 18:45:04', 1),
(480, 10, 'MFA', 'user', '10', 'TOTP enrolled during login', '::1', NULL, '153a625b4776ed34add9770b9f64c54deb1c32ab20ac636984de8db08d3c0d73', 'fa9702bf07b230cf6e259e36261bbd56063551ed778cb8e69dcbdd64707ed2aa', '2026-08-17 18:49:12', 1),
(481, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'fa9702bf07b230cf6e259e36261bbd56063551ed778cb8e69dcbdd64707ed2aa', '967390ad14397d5d9adda7fa40b5743e63eac92e562dfaeeae9f723f96f63985', '2026-08-17 18:49:12', 1),
(482, 10, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €1.77', '::1', NULL, '967390ad14397d5d9adda7fa40b5743e63eac92e562dfaeeae9f723f96f63985', '9b5803e5b4223d3d88bc8483a0336b1a89baff01032bf084840430df8dfa6508', '2026-08-17 19:28:47', 1),
(483, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '9b5803e5b4223d3d88bc8483a0336b1a89baff01032bf084840430df8dfa6508', 'e6efffefbbb2aff00fabc5359359de258c260580f6c5cc945d8797e17345b182', '2026-08-17 20:55:31', 1),
(484, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'e6efffefbbb2aff00fabc5359359de258c260580f6c5cc945d8797e17345b182', 'c9ac8c5848e11ef898292d839e877175be943dcd522c4591d0d61f4136b77714', '2026-08-17 20:56:25', 1),
(485, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'c9ac8c5848e11ef898292d839e877175be943dcd522c4591d0d61f4136b77714', 'c1e871abfeeb2bd505265e833d2feadd31159612a692abffd1ca55c150e258d4', '2026-08-17 20:57:24', 1),
(486, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'c1e871abfeeb2bd505265e833d2feadd31159612a692abffd1ca55c150e258d4', '497a8fd0449cb662fd30ae9fa6915697d654f035acfec70915f0c1375e852171', '2026-08-17 20:58:10', 1),
(487, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '497a8fd0449cb662fd30ae9fa6915697d654f035acfec70915f0c1375e852171', 'c65624e77397be9b78ab3d7da517a5f7d1adf80015982f6ccf11ca076396846d', '2026-08-17 21:07:10', 1),
(488, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'c65624e77397be9b78ab3d7da517a5f7d1adf80015982f6ccf11ca076396846d', 'ac7f80a9d07d9aaf97754a3fa75444a9e6de00c9aa87e4221baaf373458045d5', '2026-08-17 21:07:44', 1),
(489, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'ac7f80a9d07d9aaf97754a3fa75444a9e6de00c9aa87e4221baaf373458045d5', '183fa5f909c9e26be6599c534de11eca8475d0d91d1f6606b174f63e8c26d849', '2026-08-17 21:08:11', 1),
(490, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '183fa5f909c9e26be6599c534de11eca8475d0d91d1f6606b174f63e8c26d849', 'f9b7d33f1758cb3409f82231c3f62a5f34a63e372fefff7e4b5b7e37c8f6a19d', '2026-08-17 21:27:26', 1),
(491, 10, 'MFA', 'user', '10', 'TOTP enrolled during login', '::1', NULL, 'f9b7d33f1758cb3409f82231c3f62a5f34a63e372fefff7e4b5b7e37c8f6a19d', '0f02f8e3facee963ec8e774adfab1a3c703d438d0bf6e435863671efa2ed4be6', '2026-08-17 21:27:59', 1),
(492, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '0f02f8e3facee963ec8e774adfab1a3c703d438d0bf6e435863671efa2ed4be6', 'df69487b191e57a5a009779e68099c3bb615652e66556e1ac7f0e13b1217d3f6', '2026-08-17 21:27:59', 1),
(493, 10, 'Logout', 'user', '10', NULL, '::1', NULL, 'df69487b191e57a5a009779e68099c3bb615652e66556e1ac7f0e13b1217d3f6', 'e8452ce73c5a97ba2d4319825a0e6a3c2ed2401c34a491baa41a7031274b471f', '2026-08-17 21:28:20', 1),
(494, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'e8452ce73c5a97ba2d4319825a0e6a3c2ed2401c34a491baa41a7031274b471f', '1cde00c6aa6084dc945d1a30b17666846fea7f11eab5a32d950e0fd4018aff11', '2026-08-17 21:28:34', 1),
(495, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '1cde00c6aa6084dc945d1a30b17666846fea7f11eab5a32d950e0fd4018aff11', '8852145fe8c1b7e5c82f7465132548caba91c567269d7cd405e63bea139737fb', '2026-08-17 21:29:10', 1),
(496, 10, 'MFA', 'user', '10', 'TOTP enrolled', '::1', NULL, '8852145fe8c1b7e5c82f7465132548caba91c567269d7cd405e63bea139737fb', '72a92c45068b155d6bf6cf7f9f1df6ee61b749bf88098763ed91581dd6f8c43a', '2026-08-17 21:47:32', 1),
(497, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '72a92c45068b155d6bf6cf7f9f1df6ee61b749bf88098763ed91581dd6f8c43a', '444c5adae8dd0e1ec588ae8d0957f72df97bc705b0840d18cfd60946e7703cc7', '2026-08-18 11:14:51', 1),
(498, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '444c5adae8dd0e1ec588ae8d0957f72df97bc705b0840d18cfd60946e7703cc7', 'a3dfc8be5c6afd9230e6e65fd9ec9f56e70f905a2b7b3edcc3a372545cd96f62', '2026-08-18 11:15:22', 1),
(499, 10, 'Integration', 'integration', 'local', 'Created folder: rbac-verify-test', '::1', NULL, 'a3dfc8be5c6afd9230e6e65fd9ec9f56e70f905a2b7b3edcc3a372545cd96f62', 'b8e6d9b193360d92e9740e297d569d68bfc422a4e831c1093bbd0caca665f142', '2026-08-18 11:16:20', 1),
(500, 9, 'Login', 'user', '9', 'Password OK, MFA challenge issued', '::1', NULL, 'b8e6d9b193360d92e9740e297d569d68bfc422a4e831c1093bbd0caca665f142', 'a0d34234b097f0177c5a0fc921c49e3e7d794e7558f27155c2c0a577f607e356', '2026-08-18 11:17:09', 1),
(501, 10, 'Integration', 'integration', 'ftp', 'Test connection: No FTP host configured', '::1', NULL, 'a0d34234b097f0177c5a0fc921c49e3e7d794e7558f27155c2c0a577f607e356', 'e59cf750b5bc3878e33aceae0c698dd12cbe169b81972f51472c0368c7534006', '2026-08-18 11:17:20', 1),
(502, 10, 'Integration', 'integration', 'email_intake', 'Test connection: No IMAP host configured', '::1', NULL, 'e59cf750b5bc3878e33aceae0c698dd12cbe169b81972f51472c0368c7534006', '338c65f33bfdfa5ed04ddd6dd0421dbdcd7bfeb54c9e80e09bdb6f8f9e757e28', '2026-08-18 11:17:27', 1),
(503, 10, 'Integration', 'integration', 'smtp', 'Test connection: Connected to smtp.gmail.com:587', '::1', NULL, '338c65f33bfdfa5ed04ddd6dd0421dbdcd7bfeb54c9e80e09bdb6f8f9e757e28', 'a406e7e7c3a9781caa59d4b88c82268a064c455a252f6ecf3f47c32122b2fce2', '2026-08-18 11:17:32', 1),
(504, 9, 'MFA', 'user', '9', 'MFA satisfied, login complete', '::1', NULL, 'a406e7e7c3a9781caa59d4b88c82268a064c455a252f6ecf3f47c32122b2fce2', '0b26f5907c0496d6cd7ad3e316e9d7fe5eb584a5849d5b55eabeb3e85063daf4', '2026-08-18 11:17:52', 1),
(505, 9, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '0b26f5907c0496d6cd7ad3e316e9d7fe5eb584a5849d5b55eabeb3e85063daf4', 'aaba8fbdaa6a3417e362bbdd912b9d42319246558342334b36a103b55d7ea5c7', '2026-08-18 11:18:02', 1),
(506, 9, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'aaba8fbdaa6a3417e362bbdd912b9d42319246558342334b36a103b55d7ea5c7', 'a023f3ca1c256dc22f54abb97a48cafa21b325c5f951e285e62e92c0cea5b2b7', '2026-08-18 11:18:02', 1),
(507, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'a023f3ca1c256dc22f54abb97a48cafa21b325c5f951e285e62e92c0cea5b2b7', '55aeac1634353ba963d2b67b7b41dd6ccc548d3fe29dd60222fad9b0d7f5f5a7', '2026-08-18 11:18:26', 1),
(508, 1, 'Integration', 'integration', 'local', 'Created folder: records-officer-test', '::1', NULL, '55aeac1634353ba963d2b67b7b41dd6ccc548d3fe29dd60222fad9b0d7f5f5a7', '480ab0ccbb11d7397db67d06d57b682efffee710fcea6ef1a61f42cc496a3885', '2026-08-18 11:18:35', 1),
(509, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '480ab0ccbb11d7397db67d06d57b682efffee710fcea6ef1a61f42cc496a3885', 'c5013d2cdf10021a31fc6b35dbfa25b7f184bf78a9b6ce19689f1d27153fa598', '2026-08-18 12:24:46', 1),
(510, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'c5013d2cdf10021a31fc6b35dbfa25b7f184bf78a9b6ce19689f1d27153fa598', 'ef7ce22eb9ae5c4ffd22e63b8766a29dc3a5ff2597fc2c12fa2d4259ec24ae01', '2026-08-18 12:25:10', 1),
(511, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'ef7ce22eb9ae5c4ffd22e63b8766a29dc3a5ff2597fc2c12fa2d4259ec24ae01', '256c2f53293242b639e80f0aec002f9b83dd4e6e6def7a769102ca1acf183277', '2026-08-18 12:25:10', 1),
(512, 10, 'Permission', 'folder', '1', 'Granted view to group #1', '::1', NULL, '256c2f53293242b639e80f0aec002f9b83dd4e6e6def7a769102ca1acf183277', 'aa278434d0a59fd51f5a3d21cdd4e6fb4c2973f305e3a01fd283db92b24dc55f', '2026-08-18 12:25:10', 1),
(513, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'aa278434d0a59fd51f5a3d21cdd4e6fb4c2973f305e3a01fd283db92b24dc55f', 'c973754a78aaf4185751a39f1396113b4ff377f6ad1f8b47e46c9288a2161af9', '2026-08-18 12:25:29', 1),
(514, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'c973754a78aaf4185751a39f1396113b4ff377f6ad1f8b47e46c9288a2161af9', '6b58bbd114f0e695f66ea41b158c0982b0f066e5d256b4bbba02b4d9f5724c2f', '2026-08-18 12:25:30', 1),
(515, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '6b58bbd114f0e695f66ea41b158c0982b0f066e5d256b4bbba02b4d9f5724c2f', 'b8b85ba0d94f8a1a6f2a68ef55bb4c28e843635d1260b535cbbd0024a9b7801b', '2026-08-18 12:25:59', 1),
(516, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, 'b8b85ba0d94f8a1a6f2a68ef55bb4c28e843635d1260b535cbbd0024a9b7801b', '1ba414637b9432ba9978fd5ff34a83159f460054f5fb79ede24da4d1447a6df4', '2026-08-18 12:26:04', 1),
(517, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '1ba414637b9432ba9978fd5ff34a83159f460054f5fb79ede24da4d1447a6df4', 'a9daed230a27172b3d8d9158f3e79e0c26a858ed394beae3f6d0e73a6efed6dd', '2026-08-18 12:26:17', 1),
(518, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, 'a9daed230a27172b3d8d9158f3e79e0c26a858ed394beae3f6d0e73a6efed6dd', '6971c25980b6cb0c7bc6616d172722128eb1b7447e040ee4349992d4324c9b56', '2026-08-18 12:26:30', 1),
(519, 5, 'Login', 'user', '5', 'Password OK, MFA challenge issued', '::1', NULL, '6971c25980b6cb0c7bc6616d172722128eb1b7447e040ee4349992d4324c9b56', '3bcc4b9dcb10875a8fe556880e6a3f8a34941becfde7e7d257f5351ca0701084', '2026-08-18 12:26:43', 1),
(520, 5, 'MFA', 'user', '5', 'MFA satisfied, login complete', '::1', NULL, '3bcc4b9dcb10875a8fe556880e6a3f8a34941becfde7e7d257f5351ca0701084', '134f6c1f6a698ec84c230ecb2569f615cec019620792b3ae1f056ca6823cefcd', '2026-08-18 12:26:46', 1),
(521, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '134f6c1f6a698ec84c230ecb2569f615cec019620792b3ae1f056ca6823cefcd', '5fc3a17a21af3dd05d2beda4981f4eff8b73b80bfcb490bea5bb886d9644b352', '2026-08-18 12:27:24', 1),
(522, 10, 'Permission', 'document', '1', 'Granted view to user #1', '::1', NULL, '5fc3a17a21af3dd05d2beda4981f4eff8b73b80bfcb490bea5bb886d9644b352', 'c981474c17c4ab66ad2fc02bb90759025b561b5dbf6cab26bdfbb4d858287060', '2026-08-18 12:27:54', 1),
(523, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'c981474c17c4ab66ad2fc02bb90759025b561b5dbf6cab26bdfbb4d858287060', '69c31b875d335ad7cdb1c7bd18a41fbd26ec4ebec3de82a2bc208339a0786343', '2026-08-18 12:28:07', 1),
(524, 1, 'View', 'document', '1', NULL, '::1', NULL, '69c31b875d335ad7cdb1c7bd18a41fbd26ec4ebec3de82a2bc208339a0786343', '1b13fb8424905149c0764decc8189d3bef15a0659971463db7244dc72e7da82c', '2026-08-18 12:28:07', 1),
(525, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '1b13fb8424905149c0764decc8189d3bef15a0659971463db7244dc72e7da82c', '88b655acea67b918f3c62e6a09711a128d938d53d425b9c728a1a5a836d5c673', '2026-08-18 12:28:25', 1),
(526, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '88b655acea67b918f3c62e6a09711a128d938d53d425b9c728a1a5a836d5c673', '9174260d47dfd028fd34c522557e4e4ea9126ca0f0fed453bc2fb142d4176e3c', '2026-08-18 12:28:38', 1),
(527, 10, 'Create', 'folder', '3', 'Unrestricted Test Folder', '::1', NULL, '9174260d47dfd028fd34c522557e4e4ea9126ca0f0fed453bc2fb142d4176e3c', 'd7b6f6b44af8e02cb418127434219678d395bde95db67261a60fc6bfaf845427', '2026-08-18 12:28:38', 1),
(528, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'd7b6f6b44af8e02cb418127434219678d395bde95db67261a60fc6bfaf845427', 'c75b69756fdd83147a28951333acd5fb91ebf91d1c776eac60bc3d69d007a66f', '2026-08-18 12:28:54', 1),
(529, 1, 'Edit', 'folder', '3', 'Unrestricted Test Folder Renamed', '::1', NULL, 'c75b69756fdd83147a28951333acd5fb91ebf91d1c776eac60bc3d69d007a66f', '6a5812720bbad6deb54bdb584f41518be21d5e970a9372dbd104d9759dc8b8db', '2026-08-18 12:28:54', 1),
(530, 10, 'Permission', 'folder', '1', 'Revoked view from group #1', '::1', NULL, '6a5812720bbad6deb54bdb584f41518be21d5e970a9372dbd104d9759dc8b8db', 'eff585b9e877ebbe3459ff799b5b08035c245300341f98d0d32bafc204510e0c', '2026-08-18 12:29:25', 1),
(531, 10, 'Permission', 'document', '1', 'Revoked view from user #1', '::1', NULL, 'eff585b9e877ebbe3459ff799b5b08035c245300341f98d0d32bafc204510e0c', '728da6217b3a7f20eaf2156f3ca9bc3486bfc24f3909daad3f162ec5f6664f46', '2026-08-18 12:29:25', 1),
(532, 10, 'Delete', 'folder', '3', 'Unrestricted Test Folder Renamed', '::1', NULL, '728da6217b3a7f20eaf2156f3ca9bc3486bfc24f3909daad3f162ec5f6664f46', 'efad2df5f1c7310205694df2c182cee2eef027ec039f4e62c031f7452d9beafe', '2026-08-18 12:29:25', 1),
(533, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'efad2df5f1c7310205694df2c182cee2eef027ec039f4e62c031f7452d9beafe', '56eeb16b90483239436205461228b04786fbd19f244677d2f9c9516d8522afc3', '2026-08-18 12:29:39', 1),
(534, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '56eeb16b90483239436205461228b04786fbd19f244677d2f9c9516d8522afc3', '01d8697902900ca408684c1e22fc38bf8d3cdb32a4f9844721284695195ae6bb', '2026-08-18 13:42:12', 1),
(535, 10, 'MFA', 'user', '10', 'TOTP enrolled during login', '::1', NULL, '01d8697902900ca408684c1e22fc38bf8d3cdb32a4f9844721284695195ae6bb', '6decc85580fd5e2615f0e8d2c0fc3bec6ebd2d0de1f05f6c06f304235ab95c95', '2026-08-18 13:46:43', 1),
(536, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '6decc85580fd5e2615f0e8d2c0fc3bec6ebd2d0de1f05f6c06f304235ab95c95', 'cc4a23c6edf95fc9e9b6f21c431ec53f5d410d9a5fa8ca40b43bacaa0adda95a', '2026-08-18 13:46:43', 1),
(537, 10, 'Permission', 'folder', '1', 'Granted view to user #1', '::1', NULL, 'cc4a23c6edf95fc9e9b6f21c431ec53f5d410d9a5fa8ca40b43bacaa0adda95a', '393361ea65bdd022383fa513a5c13a6c55ee9d4b0b84d716673d088b984cd626', '2026-08-18 13:48:43', 1),
(538, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '393361ea65bdd022383fa513a5c13a6c55ee9d4b0b84d716673d088b984cd626', 'b05556fed6cf1b8ec3b65cfb3366c3c328dbffa99e27fb0ea0d98c7d294d34f6', '2026-08-18 13:49:44', 1),
(539, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'b05556fed6cf1b8ec3b65cfb3366c3c328dbffa99e27fb0ea0d98c7d294d34f6', '7c836190fae49f5cc54904fc36b8dcf389832c78662e3af4159ec4863105ec83', '2026-08-18 13:50:04', 1),
(540, 4, 'Logout', 'user', '4', NULL, '::1', NULL, '7c836190fae49f5cc54904fc36b8dcf389832c78662e3af4159ec4863105ec83', '79fc366029cd40b23c732f3c3885e5e4f00eae8ca06b23465b297ecdd4567a4f', '2026-08-18 13:50:43', 1),
(541, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '79fc366029cd40b23c732f3c3885e5e4f00eae8ca06b23465b297ecdd4567a4f', '49409c6050b8cfb746bd38764465e784de4af10a58f6b1a5a11bf56b2fa311c0', '2026-08-18 13:51:04', 1),
(542, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '49409c6050b8cfb746bd38764465e784de4af10a58f6b1a5a11bf56b2fa311c0', '7c6b079df9dc452f753296b32b3057c89ea6d2798ef3da51394a2965ff3b6e17', '2026-08-18 13:51:07', 1),
(543, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '7c6b079df9dc452f753296b32b3057c89ea6d2798ef3da51394a2965ff3b6e17', '67a9c6dc594b092dd93667ee38768607efa77e5b1a36682eafce05bbacd43d20', '2026-08-18 13:51:07', 1),
(544, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '7c6b079df9dc452f753296b32b3057c89ea6d2798ef3da51394a2965ff3b6e17', 'ce8c263091711389f70d302de1449de0383515d6806f5b6a8f0d97b5401f83dd', '2026-08-18 13:51:07', 1),
(545, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '7c6b079df9dc452f753296b32b3057c89ea6d2798ef3da51394a2965ff3b6e17', '3b636ee4bae85743840b154769a5f4ecea20da5dbc1181aeb0bd804d5107a75d', '2026-08-18 13:51:07', 1),
(546, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '3b636ee4bae85743840b154769a5f4ecea20da5dbc1181aeb0bd804d5107a75d', 'df64d7a00b976ba0cd190f1e0aa00d782519c7ef96d267b23eb6539d68aa11e9', '2026-08-18 13:51:39', 1),
(547, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'df64d7a00b976ba0cd190f1e0aa00d782519c7ef96d267b23eb6539d68aa11e9', '96299f9f34ee8e598f7171a2e65cc2ebf1eb8aaa81a095d792ad7d0c9d76c355', '2026-08-18 13:55:03', 1),
(548, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '96299f9f34ee8e598f7171a2e65cc2ebf1eb8aaa81a095d792ad7d0c9d76c355', '5e01b91e9eeb56154befaea5c22cbf0e9e1dff167fe62faec8793cb5ba96fee9', '2026-08-18 13:57:42', 1),
(549, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, '5e01b91e9eeb56154befaea5c22cbf0e9e1dff167fe62faec8793cb5ba96fee9', 'dcec932c17e3375f2d1ddd814850a9a0f6c419ee1d066e6a83fe2db01322958b', '2026-08-18 13:58:23', 1),
(550, 10, 'Permission', 'folder', '1', 'Granted full_control to user #1', '::1', NULL, 'dcec932c17e3375f2d1ddd814850a9a0f6c419ee1d066e6a83fe2db01322958b', '58423e193c18498ead06ec55d5137380ce0b30e9fa7480bc34dd7a4af7a1e31f', '2026-08-18 14:36:15', 1),
(551, 10, 'Edit', 'user', '10', 'Department changed to 4', '::1', NULL, '58423e193c18498ead06ec55d5137380ce0b30e9fa7480bc34dd7a4af7a1e31f', 'a36a860cc7707eaa379a7eb31c4dadf6788f814e8288d7f817b76257b97965a4', '2026-08-18 14:38:55', 1),
(552, 10, 'View', 'document', '13', NULL, '::1', NULL, 'a36a860cc7707eaa379a7eb31c4dadf6788f814e8288d7f817b76257b97965a4', 'fb898cfedaf2dd3cd51bc683b08f2e4606c2be02768f22228c09d6c6ce08849d', '2026-08-18 14:44:37', 1),
(553, 10, 'Download', 'document', '13', NULL, '::1', NULL, 'fb898cfedaf2dd3cd51bc683b08f2e4606c2be02768f22228c09d6c6ce08849d', '7f503705f70e9edbed892f46a7505a68c9f1fc630b08013e36947358587d5929', '2026-08-18 14:44:38', 1),
(554, 10, 'Download', 'document', '13', NULL, '::1', NULL, '7f503705f70e9edbed892f46a7505a68c9f1fc630b08013e36947358587d5929', 'fa172b89730fe5da4cefb88d2babd476c644b2b2f17fd9cba0466e00eea9e9aa', '2026-08-18 14:45:39', 1),
(555, 10, 'View', 'document', '12', NULL, '::1', NULL, 'fa172b89730fe5da4cefb88d2babd476c644b2b2f17fd9cba0466e00eea9e9aa', 'e83840807de8c9a5909262b5189b21cdd340359305449687b27f857c18821eab', '2026-08-18 14:47:13', 1),
(556, 10, 'Download', 'document', '12', NULL, '::1', NULL, 'e83840807de8c9a5909262b5189b21cdd340359305449687b27f857c18821eab', '8b358041838f86b53281a705b7d5a68d52d66a9b660e8b9fe099923fbba272c3', '2026-08-18 14:47:14', 1),
(557, 10, 'Permission', 'document', '12', 'Granted view to user #4', '::1', NULL, '8b358041838f86b53281a705b7d5a68d52d66a9b660e8b9fe099923fbba272c3', '937642b7a6925100b0bd7cb5cc102db14f2729873f38eefd60b1759ad108a100', '2026-08-18 14:48:26', 1),
(558, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '937642b7a6925100b0bd7cb5cc102db14f2729873f38eefd60b1759ad108a100', '241fac44b8a16fb7d4081ff6b1b22cba55cf605f39f3a4b609971200e509fc0a', '2026-08-18 14:49:15', 1),
(559, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '241fac44b8a16fb7d4081ff6b1b22cba55cf605f39f3a4b609971200e509fc0a', '08d12d8b22a62ee53450d073f41e2a6d50423b40cbe38e90b8a1bdd23266dab0', '2026-08-18 14:49:37', 1),
(560, 4, 'Logout', 'user', '4', NULL, '::1', NULL, '08d12d8b22a62ee53450d073f41e2a6d50423b40cbe38e90b8a1bdd23266dab0', 'c6e2fdfd7e9aacb25b7f1abb0a2646db39d006b70d53abbe7a86c29f2973f28b', '2026-08-18 14:50:34', 1),
(561, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, 'c6e2fdfd7e9aacb25b7f1abb0a2646db39d006b70d53abbe7a86c29f2973f28b', 'e7046b23c83b343b7e744b9785512ceeb09abcc1145f19e0a8ea7e562ecc0419', '2026-08-18 14:53:23', 1),
(562, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'e7046b23c83b343b7e744b9785512ceeb09abcc1145f19e0a8ea7e562ecc0419', '8bcd48cb7c2f3a52ccddb432a0631f1ed1c5605f6a7a99978b7ac9e611f9a5fc', '2026-08-18 14:53:58', 1),
(563, 10, 'Integration', 'integration', 'aws_s3', 'Created folder: rbac-cloud-demo', '::1', NULL, '8bcd48cb7c2f3a52ccddb432a0631f1ed1c5605f6a7a99978b7ac9e611f9a5fc', 'ccb792a4722f5dda5d8bb9d1951c7edfc301f13034f7b58f8c89d20ff0a7f987', '2026-08-18 14:55:03', 1),
(564, 10, 'Integration', 'integration', 'local', 'Created folder: rbac-local-demo', '::1', NULL, 'ccb792a4722f5dda5d8bb9d1951c7edfc301f13034f7b58f8c89d20ff0a7f987', '69b5ee25390e8ba061cf7d10a2396b9dfff3a8e8d30ef5feb1cae05d22449313', '2026-08-18 14:56:00', 1),
(565, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '69b5ee25390e8ba061cf7d10a2396b9dfff3a8e8d30ef5feb1cae05d22449313', 'da2600ae71e76773164787149fd14fce0a6f1ec2419b89d5291ee4016f67e11e', '2026-08-18 14:56:53', 1),
(566, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'da2600ae71e76773164787149fd14fce0a6f1ec2419b89d5291ee4016f67e11e', '5ae31c4d8efcb2f4250ef70f667fcd0bf82ea938651469830086825fd0b4e977', '2026-08-18 14:57:26', 1),
(567, 4, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, '5ae31c4d8efcb2f4250ef70f667fcd0bf82ea938651469830086825fd0b4e977', 'a69761684c1eb0d10dbeb8c83eb7e6298f81288405092e50f868ba288414a4b2', '2026-08-18 14:58:21', 1),
(568, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '5ae31c4d8efcb2f4250ef70f667fcd0bf82ea938651469830086825fd0b4e977', 'd2ae8cad2d44329973a2813dda3bb9c402a3ad55d98bfffe5941f8023db0935a', '2026-08-18 14:58:21', 1),
(569, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'd2ae8cad2d44329973a2813dda3bb9c402a3ad55d98bfffe5941f8023db0935a', 'a42b72441ddc53596254af70e3d139d104eff56c6e242edfbd58636803d3e3a8', '2026-08-18 14:58:46', 1),
(570, 4, 'Permission', 'module', 'integrations', 'Denied access to module \"integrations\"', '::1', NULL, 'a42b72441ddc53596254af70e3d139d104eff56c6e242edfbd58636803d3e3a8', '94e39640347354ef6eb2272d034b8d3ca6e15ef7c7119e7feda09473771303db', '2026-08-18 14:58:46', 1),
(571, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '94e39640347354ef6eb2272d034b8d3ca6e15ef7c7119e7feda09473771303db', '8f383085bdc62fb25a0c1b30e7fb5c2733f04f33850ecd183b5dbf9a9de6eae6', '2026-08-18 14:58:46', 1),
(572, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '8f383085bdc62fb25a0c1b30e7fb5c2733f04f33850ecd183b5dbf9a9de6eae6', '048f101d8f3956710eaee432ef1d0a013560183179e6e5e07c1cdbc4485bff42', '2026-08-18 14:58:46', 1),
(573, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '048f101d8f3956710eaee432ef1d0a013560183179e6e5e07c1cdbc4485bff42', 'e1121982ad95bd9a061b8e77bd3f743521b46720aebad4ea965c76e5eba1a559', '2026-08-18 14:58:58', 1),
(574, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '048f101d8f3956710eaee432ef1d0a013560183179e6e5e07c1cdbc4485bff42', 'c4ba961aa966e1b31baf1ab05a911fabe1aeb87ba4baa8cf14f63c7b2df275b1', '2026-08-18 14:58:58', 1),
(575, 4, 'Logout', 'user', '4', NULL, '::1', NULL, 'c4ba961aa966e1b31baf1ab05a911fabe1aeb87ba4baa8cf14f63c7b2df275b1', 'c4b30fb24796d8c3ead43f6c5568265b9ef574fe0eacf1ddf476136c5361aed9', '2026-08-18 14:59:05', 1),
(576, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'c4b30fb24796d8c3ead43f6c5568265b9ef574fe0eacf1ddf476136c5361aed9', '7b77829c1b857ff4f56ae3d6f5d6115d00f34d6d01074d62605b09ade1fbe294', '2026-08-18 14:59:35', 1),
(577, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '7b77829c1b857ff4f56ae3d6f5d6115d00f34d6d01074d62605b09ade1fbe294', '13ba9855e59dc5e5f5375c2d13da9d45598e7f0514a81cd244ed2f0c386dcff8', '2026-08-18 14:59:35', 1),
(578, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '7b77829c1b857ff4f56ae3d6f5d6115d00f34d6d01074d62605b09ade1fbe294', '508fd3cddbd25206d9a61788437651f6a76dfa5307c88b96916cbbe57a93c2b0', '2026-08-18 14:59:35', 1),
(579, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '13ba9855e59dc5e5f5375c2d13da9d45598e7f0514a81cd244ed2f0c386dcff8', 'f2d7531c4ad2584fed264bdf7df88e40597ddcc00323d415264d60d92c9d883a', '2026-08-18 14:59:35', 1),
(580, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '13ba9855e59dc5e5f5375c2d13da9d45598e7f0514a81cd244ed2f0c386dcff8', '73ddaf44687c3638b028eda3024659f4577973304236ccf98edf9672cc9d362c', '2026-08-18 14:59:35', 1),
(581, 1, 'Integration', 'integration', 'aws_s3', 'Created folder: records-officer-upload-demo', '::1', NULL, '73ddaf44687c3638b028eda3024659f4577973304236ccf98edf9672cc9d362c', 'adc1d42e8cf7979f2590f99ddf6e2b8bdc1afab44ee064227dbe4e0a1bf2aa4f', '2026-08-18 15:00:49', 1),
(582, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'adc1d42e8cf7979f2590f99ddf6e2b8bdc1afab44ee064227dbe4e0a1bf2aa4f', '6b0f4016534f9eb8b955874f333d4903235d3584728494a546fece47d2d89400', '2026-08-18 15:19:51', 1),
(583, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '6b0f4016534f9eb8b955874f333d4903235d3584728494a546fece47d2d89400', 'a61ddc0ec237690a02029fa613b027bb8e965f121c5c3559402ed2f417b6cac8', '2026-08-18 15:19:51', 1),
(584, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '6b0f4016534f9eb8b955874f333d4903235d3584728494a546fece47d2d89400', 'e9af85f5f265b757713e6646ae83bf70b9a61975b99281bd38eb1577dab125ca', '2026-08-18 15:19:51', 1),
(585, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '6b0f4016534f9eb8b955874f333d4903235d3584728494a546fece47d2d89400', 'daba42a509c5aa554370a83efec4379ad5fc924a96f483568862be2ff2b9e8ba', '2026-08-18 15:19:51', 1),
(586, 1, 'Permission', 'route', '/api/permissions/matrix/all', 'Denied — role Records Officer not in [System Administrator]', '::1', NULL, 'daba42a509c5aa554370a83efec4379ad5fc924a96f483568862be2ff2b9e8ba', 'dda76b537f26af9067ca8dd2ea2cb0ffbd99513eb4f95197bd762978928396b0', '2026-08-18 15:20:19', 1),
(587, 1, 'Logout', 'user', '1', NULL, '::1', NULL, 'dda76b537f26af9067ca8dd2ea2cb0ffbd99513eb4f95197bd762978928396b0', '0d2baadecbc37a69181e64a3ecaf4998c57c1410d57b0dd01682d13601a1cbff', '2026-08-18 15:20:24', 1),
(588, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '0d2baadecbc37a69181e64a3ecaf4998c57c1410d57b0dd01682d13601a1cbff', '1b894f09b7a417dc9c96581305ed6030a06ebc5853ffbe022030df926413902b', '2026-08-18 15:20:53', 1),
(589, 10, 'Login failed', 'user', '10', 'Bad TOTP code', '::1', NULL, '1b894f09b7a417dc9c96581305ed6030a06ebc5853ffbe022030df926413902b', '0faf93982d34a13aa045dcab8f3c7371e457ee35576119d7ee49151c06d1bb0b', '2026-08-18 15:21:16', 1),
(590, 10, 'Login', 'user', '10', 'Password OK, MFA challenge issued', '::1', NULL, '0faf93982d34a13aa045dcab8f3c7371e457ee35576119d7ee49151c06d1bb0b', 'a68ee34950ce84c2f733c5244ff64d7cea5bed6d844bf4c203dc68e0debbe4b4', '2026-08-18 15:21:52', 1),
(591, 10, 'MFA', 'user', '10', 'MFA satisfied, login complete', '::1', NULL, 'a68ee34950ce84c2f733c5244ff64d7cea5bed6d844bf4c203dc68e0debbe4b4', 'eab7ef343e02540d416b27f9e8c03a05eae201303c36fd50ca9db07003271a82', '2026-08-18 15:22:17', 1),
(592, 10, 'Edit', 'user', '10', 'MFA disabled by administrator', '::1', NULL, 'eab7ef343e02540d416b27f9e8c03a05eae201303c36fd50ca9db07003271a82', '2f088ff6b282cdb48d34e0fa39d84f49feed7d3e1aeb2d7b2f149b95367a2396', '2026-08-18 15:41:21', 1),
(593, 10, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €1.53', '::1', NULL, '2f088ff6b282cdb48d34e0fa39d84f49feed7d3e1aeb2d7b2f149b95367a2396', '009edef15e0f303ddfca089c8d429882ef8be0efbd61f26cf91e232be471a4ee', '2026-08-18 15:45:26', 1),
(594, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '009edef15e0f303ddfca089c8d429882ef8be0efbd61f26cf91e232be471a4ee', '0855455069ca73a30b1c4ca91253cb97dac18f1469d20d35a3785caa935a860f', '2026-08-18 17:11:55', 1),
(595, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '0855455069ca73a30b1c4ca91253cb97dac18f1469d20d35a3785caa935a860f', 'c252de78192d8285b7c879db71e1379d96016da10c23df76a63ea26efa9f764d', '2026-08-18 17:15:26', 1),
(596, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'c252de78192d8285b7c879db71e1379d96016da10c23df76a63ea26efa9f764d', '8563b19868f4d82144eb234b8bbbfda924caf15b24d2b5019cbdcfb4e77c422b', '2026-08-18 17:15:27', 1),
(597, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '8563b19868f4d82144eb234b8bbbfda924caf15b24d2b5019cbdcfb4e77c422b', 'cf65e0799179e02a93b40cecd153611b190483e75a9ca354616feaa625e19895', '2026-08-18 17:15:27', 1),
(598, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '8563b19868f4d82144eb234b8bbbfda924caf15b24d2b5019cbdcfb4e77c422b', '60b630f15ec319404813283c75764213a0e5a60d237077dc671124d34481286c', '2026-08-18 17:15:27', 1),
(599, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '8563b19868f4d82144eb234b8bbbfda924caf15b24d2b5019cbdcfb4e77c422b', '86cd54b51b7f4f4f62edf3edee3a2210fc8ab9bbd080c8ebfa0ead9209c9a7c8', '2026-08-18 17:15:27', 1),
(600, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '86cd54b51b7f4f4f62edf3edee3a2210fc8ab9bbd080c8ebfa0ead9209c9a7c8', 'd6857e42b67355d1f070cb736163f0d9989dbbb1303ecfa63de6ae63ff01b199', '2026-08-19 12:49:21', 1),
(601, 1, 'Capture', 'document', '17', 'CLOUD-VERIFY-001 registered (aws_s3)', '::1', NULL, 'd6857e42b67355d1f070cb736163f0d9989dbbb1303ecfa63de6ae63ff01b199', '9e41690401d7728bccbb9b3b7b4499748dcaab26d2a1706fbac969df32c982bf', '2026-08-19 12:49:22', 1),
(602, 1, 'Download', 'document', '17', NULL, '::1', NULL, '9e41690401d7728bccbb9b3b7b4499748dcaab26d2a1706fbac969df32c982bf', 'c035ec6428b9fa0786b80310fd0d947a15b6a5630ef4b72b6f9c44f0c50b9a49', '2026-08-19 12:51:38', 1),
(603, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, 'c035ec6428b9fa0786b80310fd0d947a15b6a5630ef4b72b6f9c44f0c50b9a49', 'bdcdac3142cece1187ed64083b1b842debe1d8ea0ada0182c813add0015306ee', '2026-08-19 12:51:39', 1),
(604, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'bdcdac3142cece1187ed64083b1b842debe1d8ea0ada0182c813add0015306ee', '063502a5d0c76f1f61da3bd29de8bc22eb590527b33078bbdb7ffec281c5288f', '2026-08-19 12:51:40', 1),
(605, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '063502a5d0c76f1f61da3bd29de8bc22eb590527b33078bbdb7ffec281c5288f', 'fdedcd0d9046d77d1ad9b791826a967b8550f32f379b8f265b717938e0911da5', '2026-08-19 13:11:35', 1),
(606, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'fdedcd0d9046d77d1ad9b791826a967b8550f32f379b8f265b717938e0911da5', '5b0a39288070716c3cadc6dc59557993e343d15f77a0b9963df5c180ab1bea51', '2026-08-19 13:11:35', 1),
(607, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'fdedcd0d9046d77d1ad9b791826a967b8550f32f379b8f265b717938e0911da5', '2097cb8ee788edcc67c4e9c3fd9a7314bd585430bed66093c2534df03e7f7b6d', '2026-08-19 13:11:35', 1),
(608, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'fdedcd0d9046d77d1ad9b791826a967b8550f32f379b8f265b717938e0911da5', '1d82f22a0dc0a51e0439fd544901651fd1a000280adc1e47c263eed2bab62e7a', '2026-08-19 13:11:35', 1),
(609, 1, 'Logout', 'user', '1', NULL, '::1', NULL, '1d82f22a0dc0a51e0439fd544901651fd1a000280adc1e47c263eed2bab62e7a', '78174255120500396cfcef09710fb2f4cbef0c5c565ace393c3e107c49742c8f', '2026-08-19 13:12:20', 1),
(610, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '78174255120500396cfcef09710fb2f4cbef0c5c565ace393c3e107c49742c8f', 'b21503c3494f95941b6445f41e8cb9ffb4e1e7ee16936aeea8b9b712bc31fe39', '2026-08-19 13:12:44', 1),
(611, 10, 'Create', 'folder', '4', 'Imported from S3', '::1', NULL, 'b21503c3494f95941b6445f41e8cb9ffb4e1e7ee16936aeea8b9b712bc31fe39', 'c65fb47f3d09975c6071c1d4dec3c1f179a1b9bcb5a82e7ddbb7d5ee92c0af73', '2026-08-19 13:14:33', 1),
(612, 10, 'Create', 'document', '18', 'IMP-2026-1249 imported from aws_s3:finance/.keep', '::1', NULL, 'c65fb47f3d09975c6071c1d4dec3c1f179a1b9bcb5a82e7ddbb7d5ee92c0af73', '244474cdd6e1a5e50cf620ff3e5a6d88a0aa8dc9a3828d62a3f22fbbcbe915af', '2026-08-19 13:15:21', 1),
(613, 10, 'Integration', 'integration', 'aws_s3', 'Imported 1 file(s) from finance into folder #4', '::1', NULL, '244474cdd6e1a5e50cf620ff3e5a6d88a0aa8dc9a3828d62a3f22fbbcbe915af', 'a1f997040debdfef2f54792422e85c3bfd21a1709e2c9a36216f464cb1207e1a', '2026-08-19 13:15:21', 1),
(614, 10, 'View', 'document', '18', NULL, '::1', NULL, 'a1f997040debdfef2f54792422e85c3bfd21a1709e2c9a36216f464cb1207e1a', 'a5344645e08a62b92714ace6877c630f850ee4df2ab8efe56454039eaa4b8543', '2026-08-19 13:16:25', 1),
(615, 10, 'Download', 'document', '18', NULL, '::1', NULL, 'a5344645e08a62b92714ace6877c630f850ee4df2ab8efe56454039eaa4b8543', 'f11bc15eb6a7f5192be6ed79240811a82afa6a634005690c25f03aa888eb42a3', '2026-08-19 13:16:26', 1),
(616, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, 'f11bc15eb6a7f5192be6ed79240811a82afa6a634005690c25f03aa888eb42a3', '001c6dce7b514ddde2bcd55fcb334fdcef50ec964c080af3df3277cb4bf65e34', '2026-08-19 13:16:48', 1),
(617, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '001c6dce7b514ddde2bcd55fcb334fdcef50ec964c080af3df3277cb4bf65e34', 'f398d465b9c05d4b7499007db8958f611b11227c10c6a5e24c47e0c55db12e82', '2026-08-19 13:17:10', 1),
(618, 1, 'Download', 'document', '18', NULL, '::1', NULL, 'f398d465b9c05d4b7499007db8958f611b11227c10c6a5e24c47e0c55db12e82', '19647667dc33bbc61cbb687b2f4b04bc5e09a52f80d6e2af370a2b2fa3654aa4', '2026-08-19 13:17:11', 1),
(619, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '19647667dc33bbc61cbb687b2f4b04bc5e09a52f80d6e2af370a2b2fa3654aa4', '3cc977f0d4e1c6e9a98bb9d461fc230fe4e77807452f9838fdda5639fd36d929', '2026-08-19 13:17:59', 1),
(620, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '3cc977f0d4e1c6e9a98bb9d461fc230fe4e77807452f9838fdda5639fd36d929', 'c470ac0fb9bccd5abd93bdecca0658d4b165b3bc663ac6df1259e6ba4665a951', '2026-08-19 13:18:23', 1),
(621, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, 'c470ac0fb9bccd5abd93bdecca0658d4b165b3bc663ac6df1259e6ba4665a951', '0c20868250c505e638f9a9613b37b0a2319841a430bc53a7f6cbea90483a9b24', '2026-08-19 13:18:54', 1),
(622, 10, 'Create', 'folder', '5', 'Restricted Import Test', '::1', NULL, '0c20868250c505e638f9a9613b37b0a2319841a430bc53a7f6cbea90483a9b24', '156ea0303a4b9341cb87cd93e59df67d5c3cceaaa0983cc30d798dcd01f54dbf', '2026-08-19 13:18:55', 1),
(623, 10, 'Create', 'document', '19', 'IMP-2026-7943 imported from local:restricted-import-test/note.txt', '::1', NULL, '156ea0303a4b9341cb87cd93e59df67d5c3cceaaa0983cc30d798dcd01f54dbf', '39e0c23ad54e755a56b1c8ffe9469593a6ab6ecc9d5d1660524acf64372ab32b', '2026-08-19 13:18:55', 1),
(624, 10, 'Permission', 'folder', '5', 'Default access restricted on import (1 grant(s))', '::1', NULL, '39e0c23ad54e755a56b1c8ffe9469593a6ab6ecc9d5d1660524acf64372ab32b', '166224351d2f495f6bff25fc888ba7644a1fd0265d906590897eed5e7d268f79', '2026-08-19 13:18:55', 1),
(625, 10, 'Integration', 'integration', 'local', 'Imported 1 file(s) from restricted-import-test into folder #5', '::1', NULL, '166224351d2f495f6bff25fc888ba7644a1fd0265d906590897eed5e7d268f79', '80a7ab570d8b37cff18c5bb80a49f4e9d1ce9a55f08125754128e07f1b9aa84d', '2026-08-19 13:18:55', 1);
INSERT INTO `audit_log` (`id`, `user_id`, `action`, `record_type`, `record_id`, `detail`, `ip_address`, `user_agent`, `prev_hash`, `entry_hash`, `created_at`, `company_id`) VALUES
(626, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '80a7ab570d8b37cff18c5bb80a49f4e9d1ce9a55f08125754128e07f1b9aa84d', '3e940d50a01987d3a44297b33ca3d2171ef8bcf18d1e76da16215aaf40c4e6dd', '2026-08-19 13:19:14', 1),
(627, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '3e940d50a01987d3a44297b33ca3d2171ef8bcf18d1e76da16215aaf40c4e6dd', 'e2d6848b720ce96df24f796ad2b0c7eef287b0e7f18c95a1cd3adade38cd4276', '2026-08-19 13:19:14', 1),
(628, 1, 'View', 'document', '19', NULL, '::1', NULL, 'e2d6848b720ce96df24f796ad2b0c7eef287b0e7f18c95a1cd3adade38cd4276', 'fb10e67e5126db16f8e92c19142388e497c3fede4393f1aff92dfa358d085791', '2026-08-19 13:19:14', 1),
(629, 1, 'Download', 'document', '19', NULL, '::1', NULL, 'fb10e67e5126db16f8e92c19142388e497c3fede4393f1aff92dfa358d085791', '7ba51149b6c0e8ebbe4a1d476cdc10405648351d9170fb396679b53bb04b66c9', '2026-08-19 13:19:14', 1),
(630, 10, 'Create', 'document', '20', 'MS-2026-2096 imported from aws_s3:James/.keep', '::1', NULL, '7ba51149b6c0e8ebbe4a1d476cdc10405648351d9170fb396679b53bb04b66c9', '0109d2ceb15de9071bdb65479b1664db5b4c99b5f9daa9e454d1064462398a3b', '2026-08-19 15:14:04', 1),
(631, 10, 'Permission', 'folder', '1', 'Default access restricted on import (1 grant(s))', '::1', NULL, '0109d2ceb15de9071bdb65479b1664db5b4c99b5f9daa9e454d1064462398a3b', '562c20364aeaf2425ccac69f866a88ae552be8b74a0a1f539e6d2768d6d9cc62', '2026-08-19 15:14:04', 1),
(632, 10, 'Integration', 'integration', 'aws_s3', 'Imported 1 file(s) from James into folder #1', '::1', NULL, '562c20364aeaf2425ccac69f866a88ae552be8b74a0a1f539e6d2768d6d9cc62', '961f15e433e21119129f9492e635d69ae3e878c6f15b25889ff566f633241ab9', '2026-08-19 15:14:04', 1),
(633, 10, 'Create', 'folder', '6', 'James', '::1', NULL, '961f15e433e21119129f9492e635d69ae3e878c6f15b25889ff566f633241ab9', 'ca463e8db0f462ca4f1871ee180a4a9f2210cf795d29453e3e22af29c9d1f669', '2026-08-19 15:15:24', 1),
(634, 10, 'Integration', 'integration', 'aws_s3', 'Imported 0 file(s) from James into folder #6', '::1', NULL, 'ca463e8db0f462ca4f1871ee180a4a9f2210cf795d29453e3e22af29c9d1f669', '4f7ed8b5169fb64ed5c8f40db753ad34c5bdf56b83e5943ec7a71d8e310ab0da', '2026-08-19 15:17:56', 1),
(635, 10, 'Integration', 'integration', 'aws_s3', 'Created folder: bug-repro-test', '::1', NULL, '4f7ed8b5169fb64ed5c8f40db753ad34c5bdf56b83e5943ec7a71d8e310ab0da', '9ac54aa0e7a8e650fe94164d336bc7a8f3491275009d7eb4c3437ad4e42b46dd', '2026-08-19 15:20:26', 1),
(636, 10, 'Create', 'folder', '7', 'Bug Repro Destination', '::1', NULL, '9ac54aa0e7a8e650fe94164d336bc7a8f3491275009d7eb4c3437ad4e42b46dd', 'c21794dbe61a5e2b5b81e30b64013b7bde1dfdfe3e57d7c7d280e6658e5b2e97', '2026-08-19 15:21:12', 1),
(637, 10, 'Create', 'folder', '8', 'Fix Verify A', '::1', NULL, 'c21794dbe61a5e2b5b81e30b64013b7bde1dfdfe3e57d7c7d280e6658e5b2e97', 'b21d6e45c16528e76de6a364bb8b0d08b56a77ca61266639f42bb5e0daa8c4b9', '2026-08-19 15:35:59', 1),
(638, 10, 'Create', 'folder', '9', 'Fix Verify B', '::1', NULL, 'b21d6e45c16528e76de6a364bb8b0d08b56a77ca61266639f42bb5e0daa8c4b9', '6a235e402b743d1a870358b4cca8b6d1ad0df070eafd19e52a072679b62408d1', '2026-08-19 15:36:22', 1),
(639, 10, 'Create', 'folder', '10', 'Fix Verify C', '::1', NULL, '6a235e402b743d1a870358b4cca8b6d1ad0df070eafd19e52a072679b62408d1', '8cacb3b04819520cc91bc0741a1660a72dd6b46c1a2cdc6dfaa0a7550b987962', '2026-08-19 15:36:57', 1),
(640, 10, 'Create', 'folder', '11', 'July-end-26', '::1', NULL, '8cacb3b04819520cc91bc0741a1660a72dd6b46c1a2cdc6dfaa0a7550b987962', '66cfcb76175efd2fce0271b70986961786ed1964425b815ca20cda3013bd5ccf', '2026-08-19 19:57:53', 1),
(641, 10, 'Permission', 'folder', '11', 'Default access restricted on import (1 grant(s))', '::1', NULL, '66cfcb76175efd2fce0271b70986961786ed1964425b815ca20cda3013bd5ccf', '181bbea64131295e8913abc9a4f63abf94883f01360725c103f9277a0733f258', '2026-08-19 19:58:27', 1),
(642, 10, 'Integration', 'integration', 'aws_s3', 'Imported 0 file(s) from smart-upload-cloud-test into folder #11', '::1', NULL, '181bbea64131295e8913abc9a4f63abf94883f01360725c103f9277a0733f258', '973b2f7fbe6824e478ac9ae859bed894b918d2c2f54a875fc052ec7aa0d6df08', '2026-08-19 19:58:27', 1),
(643, 10, 'View', 'document', '16', NULL, '::1', NULL, '973b2f7fbe6824e478ac9ae859bed894b918d2c2f54a875fc052ec7aa0d6df08', '43ef91c9e5984d36efb0efd8bf49f6737d9011062743e6a5df4d3edb3dd499be', '2026-08-19 21:06:19', 1),
(644, 10, 'Download', 'document', '16', NULL, '::1', NULL, '43ef91c9e5984d36efb0efd8bf49f6737d9011062743e6a5df4d3edb3dd499be', 'beb3f34de1940b7ac49b5f471e553eb6dc5b87eda84f31980eb63653411c3c89', '2026-08-19 21:06:22', 1),
(645, 10, 'Capture', 'document', '21', 'CS-2026-0386 registered (aws_s3)', '::1', NULL, 'beb3f34de1940b7ac49b5f471e553eb6dc5b87eda84f31980eb63653411c3c89', 'aac91b77c181fc2d8689f294dc8c908fa8b8d151ff0ac1836f07354be16efc71', '2026-08-19 21:09:25', 1),
(646, 10, 'Capture', 'capture_batch', '10', 'manual_upload: 1/1 captured', '::1', NULL, 'aac91b77c181fc2d8689f294dc8c908fa8b8d151ff0ac1836f07354be16efc71', 'c26b1b2ff9fd035f9ee562abf75cf9d5a61176951d92e8ebdfeb51266b11b2b8', '2026-08-19 21:09:25', 1),
(647, 10, 'View', 'document', '21', NULL, '::1', NULL, 'c26b1b2ff9fd035f9ee562abf75cf9d5a61176951d92e8ebdfeb51266b11b2b8', 'aa3d779203f78a34847ef58fc98ed18cc1813247011771c2cd6686a6211f195c', '2026-08-19 21:09:38', 1),
(648, 10, 'Download', 'document', '21', NULL, '::1', NULL, 'aa3d779203f78a34847ef58fc98ed18cc1813247011771c2cd6686a6211f195c', 'edf9aab8c81a573ac6364f1882fd9b440cd8ee1d48848917a9695d9000c0b2ff', '2026-08-19 21:10:17', 1),
(649, 10, 'View', 'document', '21', NULL, '::1', NULL, 'edf9aab8c81a573ac6364f1882fd9b440cd8ee1d48848917a9695d9000c0b2ff', '7ea87ef9d6ae6aa92b795f7005bfdc67c4f0c88508ee56f8ff207374fd31a26f', '2026-08-19 21:22:29', 1),
(650, 10, 'Download', 'document', '21', NULL, '::1', NULL, '7ea87ef9d6ae6aa92b795f7005bfdc67c4f0c88508ee56f8ff207374fd31a26f', '517d7206e0e53dc1676f5e7fccaf097f47c46f6260ec63ba63c7fff78b3f4ffc', '2026-08-19 21:22:31', 1),
(651, 10, 'Create', 'user', '11', 'thabiso.nyamane@gmail.com (Approving Manager)', '::1', NULL, '517d7206e0e53dc1676f5e7fccaf097f47c46f6260ec63ba63c7fff78b3f4ffc', 'd45b10acc06b48e255e4e5d28f712ff55de71e76961f5099c2516caff27e3701', '2026-08-19 21:32:53', 1),
(652, 10, 'Edit', 'user', '11', 'Department changed to 3', '::1', NULL, 'd45b10acc06b48e255e4e5d28f712ff55de71e76961f5099c2516caff27e3701', 'ad8ae1783c1e64eb48b31170389c1b1ca8d91ce8687324e7bce60afbb06723b9', '2026-08-19 21:33:03', 1),
(653, 10, 'Logout', 'user', '10', NULL, '::1', NULL, 'ad8ae1783c1e64eb48b31170389c1b1ca8d91ce8687324e7bce60afbb06723b9', 'cc198971ba32ee43e53e16a18f6d25161dc29e8d0f0f9ad0efe9df063dd4ce6b', '2026-08-19 21:33:30', 1),
(654, 11, 'Login', 'user', '11', 'Login successful', '::1', NULL, 'cc198971ba32ee43e53e16a18f6d25161dc29e8d0f0f9ad0efe9df063dd4ce6b', 'd33145d6df223f71e65c7c970aa794acb757c70c196b18204d40efdf7e65bea3', '2026-08-19 21:33:55', 1),
(655, 11, 'View', 'document', '21', NULL, '::1', NULL, 'd33145d6df223f71e65c7c970aa794acb757c70c196b18204d40efdf7e65bea3', '5470cbf9d147323f55195b2c93041a2a22052f77c010d34b3c1cb045cd223a01', '2026-08-19 21:34:20', 1),
(656, 11, 'Download', 'document', '21', NULL, '::1', NULL, '5470cbf9d147323f55195b2c93041a2a22052f77c010d34b3c1cb045cd223a01', '46443a6c5aa3dd1edbdd0ad2f5605beb8faaa83682eaf4617658dbe3ba763c3b', '2026-08-19 21:34:21', 1),
(657, 11, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, '46443a6c5aa3dd1edbdd0ad2f5605beb8faaa83682eaf4617658dbe3ba763c3b', '822ff006885543d2961b4c408a6c6dbddc3f12575c024c10aedeb6d1bfa8e8e9', '2026-08-19 21:34:26', 1),
(658, 11, 'Logout', 'user', '11', NULL, '::1', NULL, '822ff006885543d2961b4c408a6c6dbddc3f12575c024c10aedeb6d1bfa8e8e9', '312931e5b9b77ba4cff3f60df46369152929726b4ca5efcb80d93849b00afd8c', '2026-08-19 21:35:39', 1),
(659, 1, 'Login failed', 'user', '1', 'Bad password', '::1', NULL, '312931e5b9b77ba4cff3f60df46369152929726b4ca5efcb80d93849b00afd8c', 'ec17f539eaa24b1ecf381c4b0821bbe9d2f42ced4052864101ee0563154068aa', '2026-08-19 21:37:02', 1),
(660, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'ec17f539eaa24b1ecf381c4b0821bbe9d2f42ced4052864101ee0563154068aa', 'a615abe9ae22d874600d06edb5ccaa372d80ddf25fb1d2a1cfb4bcf8da32dfb3', '2026-08-19 21:38:26', 1),
(661, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'a615abe9ae22d874600d06edb5ccaa372d80ddf25fb1d2a1cfb4bcf8da32dfb3', '02ae5bc51a9a42700e3cbfaeae509698c4d2133f5127a1b5f1a37613cdb9f0aa', '2026-08-19 21:38:27', 1),
(662, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'a615abe9ae22d874600d06edb5ccaa372d80ddf25fb1d2a1cfb4bcf8da32dfb3', '5718fdbae4bb180c60e3de6c51d5383a81b7f4eca7210562da22d3ee8702fda1', '2026-08-19 21:38:27', 1),
(663, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'a615abe9ae22d874600d06edb5ccaa372d80ddf25fb1d2a1cfb4bcf8da32dfb3', '1992e4f9b67ff561ef546ff841b0f9d48047ba6ba6fb760520dded340cdbcb9c', '2026-08-19 21:38:27', 1),
(664, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'a615abe9ae22d874600d06edb5ccaa372d80ddf25fb1d2a1cfb4bcf8da32dfb3', 'a80fb9caa4332fabec5c2e507f34f850aadafb682c352146b15cc15d5708010e', '2026-08-19 21:38:27', 1),
(665, 1, 'Logout', 'user', '1', NULL, '::1', NULL, 'a80fb9caa4332fabec5c2e507f34f850aadafb682c352146b15cc15d5708010e', 'c9738065821b87ec3035f741031d945232d3a63349872670b77e8551b0eb27de', '2026-08-19 21:47:40', 1),
(666, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'c9738065821b87ec3035f741031d945232d3a63349872670b77e8551b0eb27de', '3d914f557be489e604a4c8a24a714c2bc527ea1409d71edfaf4c80fd26f97d5b', '2026-08-19 21:48:38', 1),
(667, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '3d914f557be489e604a4c8a24a714c2bc527ea1409d71edfaf4c80fd26f97d5b', 'dc6791a8f90773317ad943f3897bfbe9d2192647f6d908fe60fc7541b27b2986', '2026-08-19 21:50:33', 1),
(668, 2, 'Create', 'role', '7', 'Test Auditor Role', '::1', NULL, 'dc6791a8f90773317ad943f3897bfbe9d2192647f6d908fe60fc7541b27b2986', '82191426a35ef3471c37fff860cc802719b30dcc14afb0f2c2dbb89428d424b7', '2026-08-19 22:18:09', 1),
(669, 2, 'Permission', 'role_module', '7:repository', NULL, '::1', NULL, '82191426a35ef3471c37fff860cc802719b30dcc14afb0f2c2dbb89428d424b7', 'bf44c18ddc33b6e1532f7ede724b884663c397583baaad60be7b99c5560d8870', '2026-08-19 22:19:21', 1),
(670, 2, 'Delete', 'role', '7', 'Test Auditor Role', '::1', NULL, 'bf44c18ddc33b6e1532f7ede724b884663c397583baaad60be7b99c5560d8870', '740b04e561957a0fb4bb199839d8a9db4cf63312e6de759f030dad7b268f3b46', '2026-08-19 22:21:25', 1),
(671, 2, 'Integration', 'integration', 'local', 'Set as active storage provider', '::1', NULL, '740b04e561957a0fb4bb199839d8a9db4cf63312e6de759f030dad7b268f3b46', '6680156f16ad9990449ab86766400b9f1766edcf4095ce88cba3432f04b6fa02', '2026-08-19 22:35:23', 1),
(672, 2, 'Capture', 'document', '22', 'PC-2026-1690 registered (local)', '::1', NULL, '6680156f16ad9990449ab86766400b9f1766edcf4095ce88cba3432f04b6fa02', '26bcd3bf22646309870b4eaa691fc86dcf615aa75eb06b946602e60fe48297bd', '2026-08-19 22:37:21', 1),
(673, 2, 'View', 'document', '22', NULL, '::1', NULL, '26bcd3bf22646309870b4eaa691fc86dcf615aa75eb06b946602e60fe48297bd', '291cb1806771783adaa33fa89cdeebea219ff24f758db218bd17343a723fb238', '2026-08-19 22:38:15', 1),
(674, 2, 'Download', 'document', '22', NULL, '::1', NULL, '291cb1806771783adaa33fa89cdeebea219ff24f758db218bd17343a723fb238', 'd4f87301342493f4bd0146052e1acec6a11a7fd9bf8f4fa2ea39b98814ffe2ce', '2026-08-19 22:38:15', 1),
(675, 2, 'View', 'document', '21', NULL, '::1', NULL, 'd4f87301342493f4bd0146052e1acec6a11a7fd9bf8f4fa2ea39b98814ffe2ce', '6c1c611fc5f645484a81a44a92722335a043bff664137a18b3712a724bd92389', '2026-08-19 22:38:33', 1),
(676, 2, 'Download', 'document', '21', NULL, '::1', NULL, '6c1c611fc5f645484a81a44a92722335a043bff664137a18b3712a724bd92389', '3707ed2c6d3d4bdc1b81e8812df7dd160c0a9bad7529b77e23cfcf63837eddb5', '2026-08-19 22:38:35', 1),
(677, 2, 'Backup', 'backup', '6', 'system-backups/pspf_edms-2026-08-19T20-39-49-755Z.sql.enc (251694 bytes, local)', '::1', NULL, '3707ed2c6d3d4bdc1b81e8812df7dd160c0a9bad7529b77e23cfcf63837eddb5', 'acbe63e9128dfb4f71b7debc9199ec880296a06efec37b2afca76a6633f2ee56', '2026-08-19 22:39:50', 1),
(678, 2, 'Integration', 'integration', 'watched_folder', 'Test connection: Watching C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\watched-intake', '::1', NULL, 'acbe63e9128dfb4f71b7debc9199ec880296a06efec37b2afca76a6633f2ee56', '3551b09f48662f87cb3371b64070a893383d5f8750d135adfcd229d7527d17d1', '2026-08-19 22:41:19', 1),
(679, 7, 'Capture', 'document', '23', 'CS-2026-3386 registered (local)', NULL, NULL, '3551b09f48662f87cb3371b64070a893383d5f8750d135adfcd229d7527d17d1', '954d23bbfa83ca06bc659853576514dcfb28dfacd36f24e76deb513211a99403', '2026-08-19 22:45:08', 1),
(680, 7, 'Capture', 'capture_batch', '11', 'watched_folder: 1/1 captured', NULL, NULL, '954d23bbfa83ca06bc659853576514dcfb28dfacd36f24e76deb513211a99403', '69f7bd217642116ee984c312798a563d83ac880ffe9e3f990732c67bc53d12e5', '2026-08-19 22:45:08', 1),
(681, 2, 'View', 'document', '23', NULL, '::1', NULL, '69f7bd217642116ee984c312798a563d83ac880ffe9e3f990732c67bc53d12e5', '054b43dd1d61bfc67939de8cf13024e2d2f01cedc5f2205f863f37dac2560280', '2026-08-19 22:45:28', 1),
(682, 2, 'Download', 'document', '23', NULL, '::1', NULL, '054b43dd1d61bfc67939de8cf13024e2d2f01cedc5f2205f863f37dac2560280', 'dcfa02f15faf1c4336911b7e894c1656fa357ba9605d9fac70cd6ef27c2f5e3f', '2026-08-19 22:45:28', 1),
(683, 2, 'Edit', 'workflow', '3', NULL, '::1', NULL, 'dcfa02f15faf1c4336911b7e894c1656fa357ba9605d9fac70cd6ef27c2f5e3f', '5675f7872274fe77ae4271d39e1beea42e98c0296d7314365bb99792f0370f30', '2026-08-19 23:40:42', 1),
(684, 2, 'Edit', 'document', '23', 'Workflow \"4\" started', '::1', NULL, '5675f7872274fe77ae4271d39e1beea42e98c0296d7314365bb99792f0370f30', 'e2cc6f2508a2e909a7767097af0f250e433174eaad4c75113b7ae54b33b53b9e', '2026-08-19 23:45:11', 1),
(685, 2, 'Integration', 'integration', 'aws_s3', 'Set as active storage provider', '::1', NULL, 'e2cc6f2508a2e909a7767097af0f250e433174eaad4c75113b7ae54b33b53b9e', '298257437b4a43ed78df70005434296b004c9d6cb19ba2b8f8e3b74a6e1ac6e8', '2026-08-20 00:04:12', 1),
(686, 2, 'Integration', 'integration', 'email_intake', 'Test connection: No IMAP host configured', '::1', NULL, '298257437b4a43ed78df70005434296b004c9d6cb19ba2b8f8e3b74a6e1ac6e8', 'b3b25e9f68891a25e19e9880de1b7e7fcd02e5da95e560701f1e588a89881a21', '2026-08-20 00:05:44', 1),
(687, 2, 'Integration', 'integration', 'ftp', 'Test connection: No FTP host configured', '::1', NULL, 'b3b25e9f68891a25e19e9880de1b7e7fcd02e5da95e560701f1e588a89881a21', '49edd0814fcb3864cdbc0b4bbe481261c8d9aa50b2f2fd96f2cc7372c5f5f83a', '2026-08-20 00:05:53', 1),
(688, 2, 'Integration', 'integration', 'sms', 'Test connection: Connected — account balance €1.53', '::1', NULL, '49edd0814fcb3864cdbc0b4bbe481261c8d9aa50b2f2fd96f2cc7372c5f5f83a', 'ebc9e6643c769b6b10d12630c43285e59599b0db83444ce520fc9316c776e4af', '2026-08-20 00:06:31', 1),
(689, 2, 'View', 'document', '23', NULL, '::1', NULL, 'ebc9e6643c769b6b10d12630c43285e59599b0db83444ce520fc9316c776e4af', '3fe9f823380c5634513e304a3d4c6d38e1bbff6df3260b5176a76488693f60fc', '2026-08-20 00:33:01', 1),
(690, 2, 'Download', 'document', '23', NULL, '::1', NULL, '3fe9f823380c5634513e304a3d4c6d38e1bbff6df3260b5176a76488693f60fc', 'ac9bdaec13a36437f05110e349e88953caf490e534eb4400f67cbffbf6bc82d1', '2026-08-20 00:33:02', 1),
(691, 2, 'View', 'document', '2', NULL, '::1', NULL, 'ac9bdaec13a36437f05110e349e88953caf490e534eb4400f67cbffbf6bc82d1', 'f61a3526eab1ccb61b5af592e2bbd9c3bc23c0db7c997d15cb033ace936d68c9', '2026-08-20 00:41:07', 1),
(692, 2, 'Create', 'role', '8', 'Role Test', '::1', NULL, 'f61a3526eab1ccb61b5af592e2bbd9c3bc23c0db7c997d15cb033ace936d68c9', 'e283c365d01f3cc4eb744a2863e8efb5b2ef5092cfb9a0cd542a7940dde0604f', '2026-08-20 00:43:28', 1),
(693, 2, 'Delete', 'role', '8', 'Role Test', '::1', NULL, 'e283c365d01f3cc4eb744a2863e8efb5b2ef5092cfb9a0cd542a7940dde0604f', 'c3575d717947da992a7d62187c19249c703d3c9af328488e27a32aa5212e18d8', '2026-08-20 00:43:39', 1),
(694, 2, 'View', 'document', '2', NULL, '::1', NULL, 'c3575d717947da992a7d62187c19249c703d3c9af328488e27a32aa5212e18d8', '77b9a6cd43b15860dd0015ee2c12d76cbde78a9077097bdb3473c631fc0c9a97', '2026-08-20 00:46:15', 1),
(695, 2, 'Permission', 'document', '2', 'Granted view to user #2', '::1', NULL, '77b9a6cd43b15860dd0015ee2c12d76cbde78a9077097bdb3473c631fc0c9a97', '7cc8a5b3c5c1e89421e1305d27d7c300010d3da59663c1f4381de2de9707b7b5', '2026-08-20 00:47:41', 1),
(696, 2, 'View', 'document', '2', NULL, '::1', NULL, '7cc8a5b3c5c1e89421e1305d27d7c300010d3da59663c1f4381de2de9707b7b5', '21a87d1c4c61f055f375856c517a6fba58783e785d7971bb22496fb8f88709a2', '2026-08-20 00:47:52', 1),
(697, 2, 'View', 'document', '2', NULL, '::1', NULL, '21a87d1c4c61f055f375856c517a6fba58783e785d7971bb22496fb8f88709a2', '6e13fc87f148134e51dbc3620228a9984f4e025818ec4dab0d4d582fa25ce90b', '2026-08-20 00:48:27', 1),
(698, 2, 'Permission', 'document', '2', 'Revoked view from user #2', '::1', NULL, '6e13fc87f148134e51dbc3620228a9984f4e025818ec4dab0d4d582fa25ce90b', '62ae3e1f06971a79e5c04ad2c9a2897120e9cf47e614c8d45024adc0814d8b5a', '2026-08-20 00:48:40', 1),
(699, 2, 'Permission', 'document', '2', 'Granted full_control to user #2', '::1', NULL, '62ae3e1f06971a79e5c04ad2c9a2897120e9cf47e614c8d45024adc0814d8b5a', 'b9a4406d9698e9e5e8a3dde5d249ddc94db45319d57ff359a38999ab51e4c469', '2026-08-20 00:48:52', 1),
(700, 2, 'View', 'document', '2', NULL, '::1', NULL, 'b9a4406d9698e9e5e8a3dde5d249ddc94db45319d57ff359a38999ab51e4c469', 'ba04a6dd42cbea7c1bf0a6f2b83d796f25c1b0127f313c9de497173559831893', '2026-08-20 00:48:57', 1),
(701, 2, 'View', 'document', '2', NULL, '::1', NULL, 'ba04a6dd42cbea7c1bf0a6f2b83d796f25c1b0127f313c9de497173559831893', '7ec61d78ea0e1d94d1c50022f472a69944a05b772d1a18d997c95b7370a3b268', '2026-08-20 00:49:35', 1),
(702, 2, 'View', 'document', '2', NULL, '::1', NULL, '7ec61d78ea0e1d94d1c50022f472a69944a05b772d1a18d997c95b7370a3b268', '3083850d151da68a22fa9cc8eb6a0746dba1b27ce3b3a656f7f21d579ea69c1a', '2026-08-20 00:49:55', 1),
(703, 2, 'Edit', 'user', '4', 'Password reset by administrator', '::1', NULL, '3083850d151da68a22fa9cc8eb6a0746dba1b27ce3b3a656f7f21d579ea69c1a', 'bf82b1e262933928186e0892fa514a41185537ecd412d8a9013238e569d03d4b', '2026-08-20 00:50:38', 1),
(704, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'bf82b1e262933928186e0892fa514a41185537ecd412d8a9013238e569d03d4b', '39db7215fb546e49e02e4eded64c833ba473a25f7c6c843706d298e4afadff54', '2026-08-20 00:50:58', 1),
(705, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '39db7215fb546e49e02e4eded64c833ba473a25f7c6c843706d298e4afadff54', '559de7f8d77ccad2a06cbea9e0e242720e1aef1a4bdc7cba0d8595d2d2eb876b', '2026-08-20 00:51:20', 1),
(706, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '559de7f8d77ccad2a06cbea9e0e242720e1aef1a4bdc7cba0d8595d2d2eb876b', 'a854190d9b219daafbf022ebabc64ba357e463b1ce39c09711b3620cc60d0830', '2026-08-20 00:52:16', 1),
(707, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'a854190d9b219daafbf022ebabc64ba357e463b1ce39c09711b3620cc60d0830', '2c455461eb7edbd821b82ff077f8d690bb7ece5d1391478b78e3db25e9e92e15', '2026-08-20 00:52:20', 1),
(708, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, '2c455461eb7edbd821b82ff077f8d690bb7ece5d1391478b78e3db25e9e92e15', 'df61756d37324ca3e7b10fc560b1dd6d6128273d62d714ec9f41281cff97f297', '2026-08-20 00:52:20', 1),
(709, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'df61756d37324ca3e7b10fc560b1dd6d6128273d62d714ec9f41281cff97f297', '09d643c405c5e0d691ee25a14532b51871ea48ef31e5e142479686d39b27f5a5', '2026-08-20 00:52:24', 1),
(710, 4, 'Permission', 'module', 'capture', 'Denied access to module \"capture\"', '::1', NULL, 'df61756d37324ca3e7b10fc560b1dd6d6128273d62d714ec9f41281cff97f297', '09d643c405c5e0d691ee25a14532b51871ea48ef31e5e142479686d39b27f5a5', '2026-08-20 00:52:24', 1),
(711, 4, 'View', 'document', '21', NULL, '::1', NULL, '09d643c405c5e0d691ee25a14532b51871ea48ef31e5e142479686d39b27f5a5', 'bb210aae19a4f2585622dcfb5cac2cb50d18cbb1622b3b261822ec7cd0c3babe', '2026-08-20 00:52:38', 1),
(712, 4, 'Download', 'document', '21', NULL, '::1', NULL, 'bb210aae19a4f2585622dcfb5cac2cb50d18cbb1622b3b261822ec7cd0c3babe', 'b50934a8e7dd0b7200682778828824407be1428a6cf5b5c182709be83e33cc7f', '2026-08-20 00:52:40', 1),
(713, 4, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, 'b50934a8e7dd0b7200682778828824407be1428a6cf5b5c182709be83e33cc7f', '0ea5620a6ac1c83eb490236fc4cb33892e965b60b1406439c4ea45f8a64e1f30', '2026-08-20 00:52:44', 1),
(714, 4, 'View', 'document', '21', NULL, '::1', NULL, '0ea5620a6ac1c83eb490236fc4cb33892e965b60b1406439c4ea45f8a64e1f30', '73b1b09a13dbb54f60d2e6466928736869a8a5242590ca46bb911cb781fba651', '2026-08-20 00:53:04', 1),
(715, 4, 'Download', 'document', '21', NULL, '::1', NULL, '73b1b09a13dbb54f60d2e6466928736869a8a5242590ca46bb911cb781fba651', 'e8cdabec03992ed2f9d8517ca3862d94416466dd195be65e00a988f9bba6ded1', '2026-08-20 00:53:05', 1),
(716, 4, 'Permission', 'module', 'workflow', 'Denied access to module \"workflow\"', '::1', NULL, 'e8cdabec03992ed2f9d8517ca3862d94416466dd195be65e00a988f9bba6ded1', 'cdb2f8c7fb8966dba505ab1133e8f5fb649c79043042ae9eaa6b869b5988bd90', '2026-08-20 00:53:21', 1),
(717, 4, 'Logout', 'user', '4', NULL, '::1', NULL, 'cdb2f8c7fb8966dba505ab1133e8f5fb649c79043042ae9eaa6b869b5988bd90', '40e4dfc384194c3b49409ed10aa7916584f14ebed1c54b34094c5abcdc547d22', '2026-08-20 00:54:45', 1),
(718, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '40e4dfc384194c3b49409ed10aa7916584f14ebed1c54b34094c5abcdc547d22', '430a264bb3dafe0159880da44971bb05192a9de82200286cfd5df391de06734f', '2026-08-20 00:55:00', 1),
(719, 10, 'View', 'document', '21', NULL, '::1', NULL, '430a264bb3dafe0159880da44971bb05192a9de82200286cfd5df391de06734f', '108dde754fff4700b39db9446f30b223bca67cc0aaa0e05ea0f0083ff4ac843d', '2026-08-20 00:55:42', 1),
(720, 10, 'Download', 'document', '21', NULL, '::1', NULL, '108dde754fff4700b39db9446f30b223bca67cc0aaa0e05ea0f0083ff4ac843d', '6859464ea213b4981116ae777dfa196f5021c98f3ae5c2e58dc36517e7dee76e', '2026-08-20 00:55:44', 1),
(721, 10, 'Logout', 'user', '10', NULL, '::1', NULL, '6859464ea213b4981116ae777dfa196f5021c98f3ae5c2e58dc36517e7dee76e', 'e4394838d89c17aacf495ed1ee47cc70f39a10199f777dcffdc8d8d156361950', '2026-08-20 00:58:00', 1),
(722, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, 'e4394838d89c17aacf495ed1ee47cc70f39a10199f777dcffdc8d8d156361950', '316e0345ea64a6d03baf2410f5fc3c47c43aeff30beab77612b0db6a6bed6b2a', '2026-08-20 00:58:25', 1),
(723, 4, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '316e0345ea64a6d03baf2410f5fc3c47c43aeff30beab77612b0db6a6bed6b2a', '7e4ebffd2d437890f8059af0df102c6873365c4a3f2472a8f238867f82492eee', '2026-08-20 00:59:16', 1),
(724, 4, 'Logout', 'user', '4', NULL, '::1', NULL, '7e4ebffd2d437890f8059af0df102c6873365c4a3f2472a8f238867f82492eee', '8821093d46d467c3f6e39f112da0b3a35ba3caa4b48fa3a1bb1f30e80962b2af', '2026-08-20 00:59:36', 1),
(725, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '8821093d46d467c3f6e39f112da0b3a35ba3caa4b48fa3a1bb1f30e80962b2af', '1a41008e7209d198f01e08d5d34dcf202336451b1979b29edb066da05f8f948e', '2026-08-20 00:59:58', 1),
(726, 10, 'Permission', 'folder', '6', 'Granted full_control to user #4', '::1', NULL, '1a41008e7209d198f01e08d5d34dcf202336451b1979b29edb066da05f8f948e', '849d54ea920bf14bda5eca75ce1a40a99c73de61d0eed021b49ede8fab1c2317', '2026-08-20 01:01:43', 1),
(727, 10, 'Permission', 'folder', '6', 'Revoked full_control from user #4', '::1', NULL, '849d54ea920bf14bda5eca75ce1a40a99c73de61d0eed021b49ede8fab1c2317', '25ae70301d5a19fac3add1f621d6d5d0667a5ede4ece9a5d8a01cbf432e89e32', '2026-08-20 01:01:56', 1),
(728, 10, 'View', 'document', '22', NULL, '::1', NULL, '25ae70301d5a19fac3add1f621d6d5d0667a5ede4ece9a5d8a01cbf432e89e32', '579598b3a311a86a24b4e58a735ac0fffe8794b5ebfff338e6506d68ea748246', '2026-08-20 01:04:05', 1),
(729, 10, 'Download', 'document', '22', NULL, '::1', NULL, '579598b3a311a86a24b4e58a735ac0fffe8794b5ebfff338e6506d68ea748246', '9fabd454b1f67989312678afb5eec5426c5aa5e3dc5eb3259d0931475af146e3', '2026-08-20 01:04:05', 1),
(730, 10, 'View', 'document', '22', NULL, '::1', NULL, '9fabd454b1f67989312678afb5eec5426c5aa5e3dc5eb3259d0931475af146e3', '0f3e28f3608991f04b8863a9dcf497112cff1925a1077db290795c03a952f47d', '2026-08-20 01:04:30', 1),
(731, 10, 'Download', 'document', '22', NULL, '::1', NULL, '0f3e28f3608991f04b8863a9dcf497112cff1925a1077db290795c03a952f47d', 'f7c4ee8a392aef0665eab28efbd1e526d14fc912fb8cc370c94893ef8cb7240a', '2026-08-20 01:04:30', 1),
(732, 10, 'View', 'document', '20', NULL, '::1', NULL, 'f7c4ee8a392aef0665eab28efbd1e526d14fc912fb8cc370c94893ef8cb7240a', '403030f764db33bd6f0aab80b83c11376bf7a41e181494ed1c8ca21481e31f5f', '2026-08-20 01:10:58', 1),
(733, 10, 'View', 'document', '23', NULL, '::1', NULL, '403030f764db33bd6f0aab80b83c11376bf7a41e181494ed1c8ca21481e31f5f', 'a106db43c2a615b8a8f21159148ff8e5772a635bd5b5ca3c4cfc218db18d30e2', '2026-08-20 01:11:22', 1),
(734, 10, 'Download', 'document', '23', NULL, '::1', NULL, 'a106db43c2a615b8a8f21159148ff8e5772a635bd5b5ca3c4cfc218db18d30e2', '21d8092905e48ce16e4bc773b29eb42b8778d810f01be01eb91d9c9fdf4db467', '2026-08-20 01:11:23', 1),
(735, 10, 'View', 'document', '21', NULL, '::1', NULL, '21d8092905e48ce16e4bc773b29eb42b8778d810f01be01eb91d9c9fdf4db467', '8f6318a6bf9403937a4a3af1d6e488e24ce28ca33dea02b8b4a3ef2f4e9d7bee', '2026-08-20 01:11:37', 1),
(736, 10, 'Download', 'document', '21', NULL, '::1', NULL, '8f6318a6bf9403937a4a3af1d6e488e24ce28ca33dea02b8b4a3ef2f4e9d7bee', 'b57ff135a6e83b2ffc745fbc71704e882c9df23edfdce23ddf65b981819ecded', '2026-08-20 01:11:39', 1),
(737, 10, 'View', 'document', '23', NULL, '::1', NULL, 'b57ff135a6e83b2ffc745fbc71704e882c9df23edfdce23ddf65b981819ecded', '8ef8aa0cb0033549e7fe6fcfe05d202dfbfc953a19438895ef93e4c1e14521c4', '2026-08-20 01:11:53', 1),
(738, 10, 'Download', 'document', '23', NULL, '::1', NULL, '8ef8aa0cb0033549e7fe6fcfe05d202dfbfc953a19438895ef93e4c1e14521c4', 'ca5da84667d05717d78f7a651bd9fe40940c36191d1b9a4a51d3abd3833d2a65', '2026-08-20 01:11:53', 1),
(739, 10, 'View', 'document', '2', NULL, '::1', NULL, 'ca5da84667d05717d78f7a651bd9fe40940c36191d1b9a4a51d3abd3833d2a65', 'e37c36684b3f0f00a35f724e36acf0814c310b8661173dc33ff0d13a2512e218', '2026-08-20 01:12:22', 1),
(740, 10, 'View', 'document', '14', NULL, '::1', NULL, 'e37c36684b3f0f00a35f724e36acf0814c310b8661173dc33ff0d13a2512e218', '8ecf3487a71bbcf7b667e8ef44dc3e69b98de711b7f22436651f58292eb22431', '2026-08-20 01:12:54', 1),
(741, 10, 'Download', 'document', '14', NULL, '::1', NULL, '8ecf3487a71bbcf7b667e8ef44dc3e69b98de711b7f22436651f58292eb22431', 'cc6a1b64eae4f08e9911623ed6669fb1d2c9d33d90e7583203b0f1cbca2d4a81', '2026-08-20 01:12:55', 1),
(742, 10, 'View', 'document', '8', NULL, '::1', NULL, 'cc6a1b64eae4f08e9911623ed6669fb1d2c9d33d90e7583203b0f1cbca2d4a81', 'c1e798c1ea71a3b906da8971acd1ba546b06ee385cba9036a34bf19a7322127e', '2026-08-20 01:13:15', 1),
(743, 10, 'Download', 'document', '8', NULL, '::1', NULL, 'c1e798c1ea71a3b906da8971acd1ba546b06ee385cba9036a34bf19a7322127e', 'e8c4eb08c80deeca64785dbee5030d94c322c44c4845ed0c8aeb3ff88d4b04db', '2026-08-20 01:13:15', 1),
(744, 10, 'View', 'document', '6', NULL, '::1', NULL, 'e8c4eb08c80deeca64785dbee5030d94c322c44c4845ed0c8aeb3ff88d4b04db', 'a54da34d4fe17b0c0565515a5ce6f47398bc375c9287181ea3bcc39cac9a0546', '2026-08-20 01:13:38', 1),
(745, 10, 'Download', 'document', '6', NULL, '::1', NULL, 'a54da34d4fe17b0c0565515a5ce6f47398bc375c9287181ea3bcc39cac9a0546', '82ef862e154d00c07b1b3f59c160b1b927774fb4ce191c6f521043500350632a', '2026-08-20 01:13:38', 1),
(746, 10, 'View', 'document', '4', NULL, '::1', NULL, '82ef862e154d00c07b1b3f59c160b1b927774fb4ce191c6f521043500350632a', '84243cf18517812b724baff53108d0ec9aab43d6e6843c0773e5553a042814b6', '2026-08-20 01:13:54', 1),
(747, 10, 'View', 'document', '23', NULL, '::1', NULL, '84243cf18517812b724baff53108d0ec9aab43d6e6843c0773e5553a042814b6', 'b86a24de856f08844d10333e9c75232cc23c8770df5ddeca3759385657b6212e', '2026-08-20 01:15:09', 1),
(748, 10, 'Download', 'document', '23', NULL, '::1', NULL, 'b86a24de856f08844d10333e9c75232cc23c8770df5ddeca3759385657b6212e', 'c54d8e3bc59a966f2eaa729fed62e038b2254bf2fbc6f75bfbd793fe6947af5a', '2026-08-20 01:15:09', 1),
(749, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, 'c54d8e3bc59a966f2eaa729fed62e038b2254bf2fbc6f75bfbd793fe6947af5a', 'f7fd3609e0fbda8ef1d6fe4d549c855447234d9db1a26259e840a39121f6b932', '2026-08-20 11:11:35', 1),
(750, 10, 'View', 'document', '23', NULL, '::1', NULL, 'f7fd3609e0fbda8ef1d6fe4d549c855447234d9db1a26259e840a39121f6b932', '7e3cd47265fe13f10484cf398e48d9964f3c450dd15e6e3b58e4664da8e0ceca', '2026-08-20 11:12:48', 1),
(751, 10, 'View', 'document', '22', NULL, '::1', NULL, '7e3cd47265fe13f10484cf398e48d9964f3c450dd15e6e3b58e4664da8e0ceca', '645e4c0d5b7099e155b890cdff396cbab475c693a4824d3c9f09fd488e15ec80', '2026-08-20 11:13:18', 1),
(752, 10, 'Download', 'document', '22', NULL, '::1', NULL, '645e4c0d5b7099e155b890cdff396cbab475c693a4824d3c9f09fd488e15ec80', '0e8e6a94fa087959e674d6b813541b8364245ecb00c3419881872c648840d48b', '2026-08-20 11:13:18', 1),
(753, 4, 'Login', 'user', '4', 'Login successful', '::1', NULL, '0e8e6a94fa087959e674d6b813541b8364245ecb00c3419881872c648840d48b', '25797f7fa47e65da99f174ff65262edc657023b951ea654d9d6cd4562e629ef5', '2026-08-20 11:20:23', 1),
(754, 10, 'View', 'document', '21', NULL, '::1', NULL, '25797f7fa47e65da99f174ff65262edc657023b951ea654d9d6cd4562e629ef5', '519d6e44aa37ccafac96c7e1d6aeea882ba4f7e24efc48ba8288140cc58aa696', '2026-08-20 11:45:47', 1),
(755, 10, 'Download', 'document', '21', NULL, '::1', NULL, '519d6e44aa37ccafac96c7e1d6aeea882ba4f7e24efc48ba8288140cc58aa696', '19239f65bb4d466b411cf4a080e15eddc9e5cfd3e56298a101a17db2a23e6ee5', '2026-08-20 11:45:50', 1),
(756, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '19239f65bb4d466b411cf4a080e15eddc9e5cfd3e56298a101a17db2a23e6ee5', 'aa78617d92aed2cdab208a6ee91feed41f35df5ab398a3f32da671c3a7e7e4c0', '2026-08-20 11:46:49', 1),
(757, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'aa78617d92aed2cdab208a6ee91feed41f35df5ab398a3f32da671c3a7e7e4c0', '81a4becd13baf0b201997f879f7c4e2ba8db3ce687219c99d4bb088696ab724c', '2026-08-20 11:46:50', 1),
(758, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '81a4becd13baf0b201997f879f7c4e2ba8db3ce687219c99d4bb088696ab724c', 'ae1c793ea641a17d1db3c785e12b0bd1f742f273ff3796895a757cace0c0411e', '2026-08-20 11:46:51', 1),
(759, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'ae1c793ea641a17d1db3c785e12b0bd1f742f273ff3796895a757cace0c0411e', 'd56daacf292efa043b00050207bf07cd82735397bd04d277f0acb8c716c710bb', '2026-08-20 11:46:51', 1),
(760, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'd56daacf292efa043b00050207bf07cd82735397bd04d277f0acb8c716c710bb', 'dce270fd5db570679e5662cf483c97cdb431c3796a80a5e52ce47fc5eec8f989', '2026-08-20 11:46:52', 1),
(761, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, 'dce270fd5db570679e5662cf483c97cdb431c3796a80a5e52ce47fc5eec8f989', '2b35c49e356af8079ebda8b639defff44f5781c0835c0969c1c4365d528eb24e', '2026-08-20 11:46:52', 1),
(762, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '2b35c49e356af8079ebda8b639defff44f5781c0835c0969c1c4365d528eb24e', '2ee1b9ea3a4748c79a6d9ef998100eaa1e0e7b50a81c8d714d77f25597ed4658', '2026-08-20 11:46:53', 1),
(763, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '2ee1b9ea3a4748c79a6d9ef998100eaa1e0e7b50a81c8d714d77f25597ed4658', 'db27b050786a889f940547ce1e353f2634e07e252087eb6cea4cde1e07680f47', '2026-08-20 11:46:54', 1),
(764, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, 'db27b050786a889f940547ce1e353f2634e07e252087eb6cea4cde1e07680f47', '6219213ddd0217f9e37e168c37318cf8d4025e5d270db02027d3e0d7d7fcae24', '2026-08-20 12:00:14', 1),
(765, 2, 'MFA', 'user', '2', 'MFA satisfied, login complete', '::1', NULL, '6219213ddd0217f9e37e168c37318cf8d4025e5d270db02027d3e0d7d7fcae24', '68a71cb74ab673db6da4b8fdeb449366b6341ef1aa8ccf7043a945235443784e', '2026-08-20 12:02:53', 1),
(766, 2, 'Logout', 'user', '2', NULL, '::1', NULL, '68a71cb74ab673db6da4b8fdeb449366b6341ef1aa8ccf7043a945235443784e', '6697c1bf2393a021ba5410c3f65d323b4163b984f53cb07f585aa135c03cb6f8', '2026-08-20 12:19:12', 1),
(767, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '6697c1bf2393a021ba5410c3f65d323b4163b984f53cb07f585aa135c03cb6f8', 'ea69e4e6e83fbc06132b4f969a8d8b2eb686c111e05ccf790e12388409f4b3a9', '2026-08-20 12:21:01', 1),
(768, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'ea69e4e6e83fbc06132b4f969a8d8b2eb686c111e05ccf790e12388409f4b3a9', '18d3548e0e3f88f710cbda85b576d240ba1f588ce31ee5ad108cc09d8f89146b', '2026-08-20 12:21:18', 1),
(769, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'ea69e4e6e83fbc06132b4f969a8d8b2eb686c111e05ccf790e12388409f4b3a9', '8b05b63a21c6969a5a7058dd12c513a2ee4db8f24c9fadc9c34db7699efa12c0', '2026-08-20 12:21:18', 1),
(770, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'ea69e4e6e83fbc06132b4f969a8d8b2eb686c111e05ccf790e12388409f4b3a9', 'f9565187fa1ab16c32504ce77a0f734aea004b1dd11ad2110937e79be8a5a731', '2026-08-20 12:21:18', 1),
(771, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'ea69e4e6e83fbc06132b4f969a8d8b2eb686c111e05ccf790e12388409f4b3a9', 'c5c5f609b5a420437e6086267ad5b2f8df3d105461387cc2bbfb94af297c917e', '2026-08-20 12:21:18', 1),
(772, 1, 'Edit', 'document', '21', NULL, '::1', NULL, 'c5c5f609b5a420437e6086267ad5b2f8df3d105461387cc2bbfb94af297c917e', '9d8d574ed45b7d67c1cc3bd76e0cc7d94025506aefb758c7c0662d5a3578781f', '2026-08-20 12:23:55', 1),
(773, 1, 'Permission', 'module', 'departments', 'Denied access to module \"departments\"', '::1', NULL, '9d8d574ed45b7d67c1cc3bd76e0cc7d94025506aefb758c7c0662d5a3578781f', '5cd890551bacfead7e1d0d38402e86e2431a344f34e99942d76ceecc7d383821', '2026-08-20 12:26:13', 1),
(774, 1, 'Delete', 'document', '22', 'PC-2026-1690 archived', '::1', NULL, '5cd890551bacfead7e1d0d38402e86e2431a344f34e99942d76ceecc7d383821', '7f65cf42c6b8fb3e7d661b623588bc01af8b3c52ed223b953e2c052b3d1ea3a1', '2026-08-20 12:28:13', 1),
(775, 1, 'Permission', 'module', 'departments', 'Denied access to module \"departments\"', '::1', NULL, '7f65cf42c6b8fb3e7d661b623588bc01af8b3c52ed223b953e2c052b3d1ea3a1', '4c08be4704e3bf1dbd66ba5dd063c15cd7162b052c444e853bc5ce1c31970c3f', '2026-08-20 12:32:26', 1),
(776, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '4c08be4704e3bf1dbd66ba5dd063c15cd7162b052c444e853bc5ce1c31970c3f', '8a024aae23219ee1796fb3f7fedd5b45a926c79a54bc660d2b1522c4a0414a23', '2026-08-20 12:40:51', 1),
(777, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '4c08be4704e3bf1dbd66ba5dd063c15cd7162b052c444e853bc5ce1c31970c3f', 'fdbd39ce5a57958c3a187c1636a8f63291b8191e7fd979f5e729361f37151010', '2026-08-20 12:40:51', 1),
(778, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '4c08be4704e3bf1dbd66ba5dd063c15cd7162b052c444e853bc5ce1c31970c3f', 'a32d267dfa074e0cd8850064ec7bdd36d528b67424f255c7cb233d4862f91c9b', '2026-08-20 12:40:51', 1),
(779, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '8a024aae23219ee1796fb3f7fedd5b45a926c79a54bc660d2b1522c4a0414a23', '002790f02937555ebc1cf5e63ba15acaf0e5de50593dbb46e25aca87b1c82943', '2026-08-20 12:40:51', 1),
(780, 1, 'Permission', 'module', 'departments', 'Denied access to module \"departments\"', '::1', NULL, '002790f02937555ebc1cf5e63ba15acaf0e5de50593dbb46e25aca87b1c82943', 'a01cb0ddbab081b9bcdd29afb826d672d7b78d7012676404f9e0dc969ffa57ea', '2026-08-20 12:41:17', 1),
(781, 1, 'View', 'document', '12', NULL, '::1', NULL, 'a01cb0ddbab081b9bcdd29afb826d672d7b78d7012676404f9e0dc969ffa57ea', '46e0770a4fb9cdd02121a97e5ae4c3e34510767f496d7b677cdaab3f72105d13', '2026-08-20 12:41:54', 1),
(782, 1, 'Download', 'document', '12', NULL, '::1', NULL, '46e0770a4fb9cdd02121a97e5ae4c3e34510767f496d7b677cdaab3f72105d13', '06fd6eb4f8252c1d9c710cc1422f38dfe64d7fa2c5379850494b6d699fc8f54e', '2026-08-20 12:41:55', 1),
(783, 1, 'Delete', 'document', '12', 'CS-2026-4113 archived', '::1', NULL, '06fd6eb4f8252c1d9c710cc1422f38dfe64d7fa2c5379850494b6d699fc8f54e', 'c726752d056a3c20b09d094f26d47d0dfe2ffd91c64f749b515b0418f886c809', '2026-08-20 12:46:14', 1),
(784, 1, 'Edit', 'document', '12', 'CS-2026-4113 restored from recycle bin', '::1', NULL, 'c726752d056a3c20b09d094f26d47d0dfe2ffd91c64f749b515b0418f886c809', 'f50b1e8623d7d56c4bc8956ad061cef4b6b2d3820cd345c4b732425fd8db2afd', '2026-08-20 12:48:02', 1),
(785, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'f50b1e8623d7d56c4bc8956ad061cef4b6b2d3820cd345c4b732425fd8db2afd', 'be2411eb6fbada07bda16b0954f332c04d70ff39be5f241a983ee70d04c00f6c', '2026-08-20 14:32:25', 1),
(786, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'be2411eb6fbada07bda16b0954f332c04d70ff39be5f241a983ee70d04c00f6c', '412dff0192f36d543dc2cfbb6d9bb3dfb822c316ae4d6142e6ccb7899a3d1175', '2026-08-20 14:32:25', 1),
(787, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'be2411eb6fbada07bda16b0954f332c04d70ff39be5f241a983ee70d04c00f6c', '105fc872ff84f9d801516fd743ed0a835abfeb8d360ac9e02d98522e2fd45216', '2026-08-20 14:32:25', 1),
(788, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, 'be2411eb6fbada07bda16b0954f332c04d70ff39be5f241a983ee70d04c00f6c', '42e67bc9ad19283a5d343a7fd5170443e6d8b0f769ce342c8dcc4b6b9bc473bd', '2026-08-20 14:32:25', 1),
(789, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '42e67bc9ad19283a5d343a7fd5170443e6d8b0f769ce342c8dcc4b6b9bc473bd', 'df8aec39fedd4caedd9e2821c8304c5908f9570972f07b08c9af00bed2ee89e9', '2026-08-20 14:35:05', 1),
(790, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, 'df8aec39fedd4caedd9e2821c8304c5908f9570972f07b08c9af00bed2ee89e9', '330f749f13f4fc33dde4fd6db14d326b90b207a4b154c52a99dfc08277ecf725', '2026-08-20 14:38:02', 1),
(791, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '330f749f13f4fc33dde4fd6db14d326b90b207a4b154c52a99dfc08277ecf725', '985f74cabcdc4c1264951841505194061ec2e75be1507b98bd9a3997e30fcdec', '2026-08-20 14:40:00', 1),
(792, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '985f74cabcdc4c1264951841505194061ec2e75be1507b98bd9a3997e30fcdec', '7fb0c1395c58210a7ea478a2f38a6f9ee7fb7e471bae05155fb9522db2289722', '2026-08-20 14:40:54', 1),
(793, 1, 'Permission', 'module', 'permissions', 'Denied access to module \"permissions\"', '::1', NULL, '7fb0c1395c58210a7ea478a2f38a6f9ee7fb7e471bae05155fb9522db2289722', 'cfe023815ef56b79b54e1c420fafc90a64701d024017a1808f977277f470e95f', '2026-08-20 14:41:56', 1),
(794, 12, 'Login', 'user', '12', 'Password OK, MFA challenge issued', '::1', NULL, 'cfe023815ef56b79b54e1c420fafc90a64701d024017a1808f977277f470e95f', 'e12fb1f6a710b999541f1a44a70f4ea5a2df496756c3f5525e4aa50db0d6deee', '2026-08-20 16:58:09', 2),
(795, 12, 'Login', 'user', '12', 'Login successful', '::1', NULL, 'e12fb1f6a710b999541f1a44a70f4ea5a2df496756c3f5525e4aa50db0d6deee', '0623532785436471cda2b77abc5850e2c3c38e389925f4c1cdd590238943dbcb', '2026-08-20 16:59:31', 2),
(796, 12, 'Login', 'user', '12', 'Login successful', '::1', NULL, '0623532785436471cda2b77abc5850e2c3c38e389925f4c1cdd590238943dbcb', '49aded65afb6b09c9334a65863e24e83c964528c9bd163a3c9a5019a856f97f4', '2026-08-20 17:10:09', 2),
(797, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '49aded65afb6b09c9334a65863e24e83c964528c9bd163a3c9a5019a856f97f4', 'eb78527b0ba513ec7ee1460fd182f77d197c933241ea1a17db448fcaccfa818b', '2026-08-20 17:12:17', 1),
(798, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, 'eb78527b0ba513ec7ee1460fd182f77d197c933241ea1a17db448fcaccfa818b', '85919ef934fda7fd91403ca4e2ff2de80c94d0e378a2f48192e99699762ca976', '2026-08-20 17:22:43', 1),
(799, 12, 'Login failed', 'user', '12', 'License check failed: not_found', '::1', NULL, '85919ef934fda7fd91403ca4e2ff2de80c94d0e378a2f48192e99699762ca976', 'ba495c8ae55e37637a6a4f9c55623a0b3451106d224df507b718691877a95683', '2026-08-20 17:24:03', 2),
(800, 12, 'Login', 'user', '12', 'Login successful', '::1', NULL, 'ba495c8ae55e37637a6a4f9c55623a0b3451106d224df507b718691877a95683', '75a0948e5e3014b9e186b8cdfcff8af4f4be82708de88df21b92a39a82876469', '2026-08-20 17:24:34', 2),
(801, 12, 'Login failed', 'user', '12', 'Organization is suspended', '::1', NULL, '75a0948e5e3014b9e186b8cdfcff8af4f4be82708de88df21b92a39a82876469', '2c16d2a4c57bd20b8233b1970f78a4b02cc46ba14a4fd2e2a8bda4f077156046', '2026-08-20 17:24:35', 2),
(802, 2, 'Login', 'user', '2', 'Login successful', '::1', NULL, '2c16d2a4c57bd20b8233b1970f78a4b02cc46ba14a4fd2e2a8bda4f077156046', '79fdf41cf63f742b1c5d105a1bbf23bc6c27b0e60f1979684cda51f1baa6bc7b', '2026-08-20 17:24:49', 1),
(803, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, '79fdf41cf63f742b1c5d105a1bbf23bc6c27b0e60f1979684cda51f1baa6bc7b', '0ebc022f0ef20cf44d9ecb603060ab0a244ceb8ecf7b98c788ce394c716de315', '2026-08-20 17:26:48', 1),
(804, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '0ebc022f0ef20cf44d9ecb603060ab0a244ceb8ecf7b98c788ce394c716de315', '16cb99463b02f15e8ecc429187724e3b98ebe543943dce214267b63aee1889e6', '2026-08-20 18:01:25', NULL),
(805, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '0ebc022f0ef20cf44d9ecb603060ab0a244ceb8ecf7b98c788ce394c716de315', '1a93de1c72042f3bd21649f795c7dea88a68d90fa3320475e3123c39c72224cf', '2026-08-20 18:01:25', NULL),
(806, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '0ebc022f0ef20cf44d9ecb603060ab0a244ceb8ecf7b98c788ce394c716de315', 'b4139b54ae3044c65f20e66e0882bbded07825f717205727ef7c2028f7283ff8', '2026-08-20 18:01:26', NULL),
(807, 1, 'Permission', 'module', 'reports', 'Denied access to module \"reports\"', '::1', NULL, '0ebc022f0ef20cf44d9ecb603060ab0a244ceb8ecf7b98c788ce394c716de315', 'd267bebf63dc4902f7e51a26f3818da6b592115424b73485e909cd34685bea81', '2026-08-20 18:01:26', NULL),
(808, 2, 'Logout', 'user', '2', NULL, '::1', NULL, 'd267bebf63dc4902f7e51a26f3818da6b592115424b73485e909cd34685bea81', '3f9495e6d3fe3310d0b5c7e5ce5e21adfb77de85f0217a7064b3cd1fd23ea315', '2026-08-20 18:41:57', NULL),
(809, 13, 'Login', 'user', '13', 'Password OK, MFA challenge issued', '::1', NULL, '3f9495e6d3fe3310d0b5c7e5ce5e21adfb77de85f0217a7064b3cd1fd23ea315', '69f7a05cea8fc5e2bbf61748427b4afe0f48be29cd465eae30f3b0831a5acbad', '2026-08-20 18:49:05', 3),
(810, 2, 'Login', 'user', '2', 'Password OK, MFA challenge issued', '::1', NULL, '69f7a05cea8fc5e2bbf61748427b4afe0f48be29cd465eae30f3b0831a5acbad', '2ae2e06c944c34a6ca0bb54338f6b843b03133f0999db3584c6e304e7a6a1bb7', '2026-08-20 19:16:46', 1),
(811, 9, 'Login failed', 'user', '9', 'Bad password', '::1', NULL, '2ae2e06c944c34a6ca0bb54338f6b843b03133f0999db3584c6e304e7a6a1bb7', 'f9b7fcb720fc598f289ab0b37fc37f78adc438a800bbc2b5d58f5e81e1c1e2d4', '2026-08-20 19:17:34', 1),
(812, 9, 'Login', 'user', '9', 'Password OK, MFA challenge issued', '::1', NULL, 'f9b7fcb720fc598f289ab0b37fc37f78adc438a800bbc2b5d58f5e81e1c1e2d4', '892cc0b74d9c328b6885e5d242cd6346a1929fd1b1bc6eed5cab519f47b1fb54', '2026-08-20 19:18:04', 1),
(813, 13, 'Login failed', 'user', '13', 'Bad password', '::1', NULL, '892cc0b74d9c328b6885e5d242cd6346a1929fd1b1bc6eed5cab519f47b1fb54', 'a5e6ce4db0d04c19452af8f228cfe07933d565d68ebb072a9966b85b53f7b5d5', '2026-08-20 19:18:09', 3),
(814, 13, 'Login failed', 'user', '13', 'Bad password', '::1', NULL, 'a5e6ce4db0d04c19452af8f228cfe07933d565d68ebb072a9966b85b53f7b5d5', 'f0e406408b91b76083b055473f4267a710c939823bed28118d9bed7d86416cdb', '2026-08-20 19:18:17', 3),
(815, 13, 'Login', 'user', '13', 'Password OK, MFA challenge issued', '::1', NULL, 'f0e406408b91b76083b055473f4267a710c939823bed28118d9bed7d86416cdb', 'a1d91ab7f0c33e710c090cc68ea66fc7fbffe68161c858e4c9553941a9ca7a41', '2026-08-20 19:18:34', 3),
(816, 1, 'Login', 'user', '1', 'Login successful', '::1', NULL, 'a1d91ab7f0c33e710c090cc68ea66fc7fbffe68161c858e4c9553941a9ca7a41', 'd12090c62df0137bd29731cad1de1a7702aad6eaf757bd76dabfa0356e1e9474', '2026-08-20 19:18:49', 1),
(817, 1, 'Create', 'folder', '12', 'Smoke Test Folder', '::1', NULL, 'd12090c62df0137bd29731cad1de1a7702aad6eaf757bd76dabfa0356e1e9474', '4b0067163b06aaf2636b48e702e6bce891d2dc4acbd077fb70764df3d0e0d39c', '2026-08-20 19:18:49', NULL),
(818, 1, 'Permission', 'route', '/api/document-types', 'Denied — role Records Officer not in [Records Manager, System Administrator]', '::1', NULL, '4b0067163b06aaf2636b48e702e6bce891d2dc4acbd077fb70764df3d0e0d39c', '09cd2abf4eb3d18a9ee2884dce31ff0745aef7403f5532fef389ae9b76f8ca52', '2026-08-20 19:18:49', NULL),
(819, 10, 'Login failed', 'user', '10', 'Bad password', '::1', NULL, '09cd2abf4eb3d18a9ee2884dce31ff0745aef7403f5532fef389ae9b76f8ca52', '0e83611658ea1c6a5baab259af351f29b2de627c0e848a938e0720bc390b4567', '2026-08-20 19:19:13', 1),
(820, 13, 'MFA', 'user', '13', 'MFA satisfied, login complete', '::1', NULL, '0e83611658ea1c6a5baab259af351f29b2de627c0e848a938e0720bc390b4567', '069117a6ed74fe8834413f8a825cc0e0ffacbcc1f138561d950b8d06612eb695', '2026-08-20 19:19:13', 3),
(821, 10, 'Login', 'user', '10', 'Login successful', '::1', NULL, '069117a6ed74fe8834413f8a825cc0e0ffacbcc1f138561d950b8d06612eb695', 'e935a9c461def9e14ebe78ebf3837d3202be7e4d838ff653383e35fc0a809e61', '2026-08-20 19:19:33', 1),
(822, 10, 'Create', 'document_type', '8', 'Smoke Test Type', '::1', NULL, 'e935a9c461def9e14ebe78ebf3837d3202be7e4d838ff653383e35fc0a809e61', 'b50a12cd4874769d75ee28cd09b0548ba71c2499da6ad7a8ae14bd47755efe79', '2026-08-20 19:19:50', NULL),
(823, 10, 'Create', 'retention_class', '6', 'Smoke Test Retention', '::1', NULL, 'b50a12cd4874769d75ee28cd09b0548ba71c2499da6ad7a8ae14bd47755efe79', '27660c6dfeff12bbf6e8e38d853a4d674c29caa1e2f24fdc069209e32758a0e1', '2026-08-20 19:19:51', NULL),
(824, 10, 'Create', 'workflow', '5', 'Smoke Test Workflow', '::1', NULL, '27660c6dfeff12bbf6e8e38d853a4d674c29caa1e2f24fdc069209e32758a0e1', '1aeb1961c554286afe6c63673b0da845a7e1f4a83dba53aaf93ccc8b247499e7', '2026-08-20 19:19:51', NULL),
(825, 10, 'Backup', 'backup', '7', 'system-backups/pspf_edms-2026-08-20T17-19-51-370Z.sql.enc (299919 bytes, aws_s3)', '::1', NULL, '1aeb1961c554286afe6c63673b0da845a7e1f4a83dba53aaf93ccc8b247499e7', 'c51cce4995678c7622bd5f41888f107c545738f307939053c3035d7013f23fdb', '2026-08-20 19:19:55', NULL),
(826, 10, 'Capture', 'document', '24', 'SMK-2026-0001 registered (aws_s3)', '::1', NULL, 'c51cce4995678c7622bd5f41888f107c545738f307939053c3035d7013f23fdb', 'd917bf267fb942666d0427a2a2a5a3041bdd26f5b83aa7875f2198b8a39dbe59', '2026-08-20 19:20:17', NULL),
(827, 13, 'View', 'document', '24', NULL, '::1', NULL, 'd917bf267fb942666d0427a2a2a5a3041bdd26f5b83aa7875f2198b8a39dbe59', 'fdaa6fd618be6e0d162beb83179c4fe639f736aa01d0f51f2fc7f8ab92b88c3c', '2026-08-20 19:22:14', NULL),
(828, 13, 'Download', 'document', '24', NULL, '::1', NULL, 'fdaa6fd618be6e0d162beb83179c4fe639f736aa01d0f51f2fc7f8ab92b88c3c', '386aee52b05d5202d086159098a997b23a097290515ca814eda4d58b3f0c34e9', '2026-08-20 19:22:15', NULL),
(829, 13, 'View', 'document', '24', NULL, '::1', NULL, '386aee52b05d5202d086159098a997b23a097290515ca814eda4d58b3f0c34e9', '55ce995a92011483d339ab68c194b816e04f6a29c4d9e26f93fbd8f22cb5e9d6', '2026-08-20 19:22:33', NULL),
(830, 13, 'Download', 'document', '24', NULL, '::1', NULL, '55ce995a92011483d339ab68c194b816e04f6a29c4d9e26f93fbd8f22cb5e9d6', '25d3c4575950274cae9978c5e02eddec8393b3555d6b0228c436a37c90ac665e', '2026-08-20 19:22:34', NULL),
(831, 13, 'Edit', 'document', '24', NULL, '::1', NULL, '25d3c4575950274cae9978c5e02eddec8393b3555d6b0228c436a37c90ac665e', 'c0f6aee3d54bff5b430d542bfa9f4a15ed5682167a6074f7cbdaa3a61af392ff', '2026-08-20 19:22:41', NULL),
(832, 13, 'View', 'document', '23', NULL, '::1', NULL, 'c0f6aee3d54bff5b430d542bfa9f4a15ed5682167a6074f7cbdaa3a61af392ff', '2f5cebc1f5b167768de6c3b5ada220bae44e9f44d1b06b5970fc355eb65266a0', '2026-08-20 19:23:15', NULL),
(833, 13, 'Download', 'document', '23', NULL, '::1', NULL, '2f5cebc1f5b167768de6c3b5ada220bae44e9f44d1b06b5970fc355eb65266a0', '6642d62d8ac9a5e003384066c4086287df14ebe3f2614f040fa338e1c40c4c06', '2026-08-20 19:23:16', NULL),
(834, 13, 'View', 'document', '21', NULL, '::1', NULL, '6642d62d8ac9a5e003384066c4086287df14ebe3f2614f040fa338e1c40c4c06', 'e5411609432fc513a8899ca5bb50579e1223d3c826cd6442e5c5906d54cd4113', '2026-08-20 19:23:50', NULL),
(835, 13, 'Download', 'document', '21', NULL, '::1', NULL, 'e5411609432fc513a8899ca5bb50579e1223d3c826cd6442e5c5906d54cd4113', '7b9f6c1e3ef8d4c58c1adac428155635fcf8f385bdf106d4f06c6185764e5854', '2026-08-20 19:23:51', NULL),
(836, 13, 'View', 'document', '22', NULL, '::1', NULL, '7b9f6c1e3ef8d4c58c1adac428155635fcf8f385bdf106d4f06c6185764e5854', 'c64cf5b5124010da363cf2eac92c29356cd3a063ff802733e38a2ff63628d6af', '2026-08-20 19:24:11', NULL);
INSERT INTO `audit_log` (`id`, `user_id`, `action`, `record_type`, `record_id`, `detail`, `ip_address`, `user_agent`, `prev_hash`, `entry_hash`, `created_at`, `company_id`) VALUES
(837, 13, 'Download', 'document', '22', NULL, '::1', NULL, 'c64cf5b5124010da363cf2eac92c29356cd3a063ff802733e38a2ff63628d6af', 'fd716796f4c49dce612d15b8601142c749906ea4605959c699688da9e56b019c', '2026-08-20 19:24:11', NULL),
(838, 13, 'View', 'document', '4', NULL, '::1', NULL, 'fd716796f4c49dce612d15b8601142c749906ea4605959c699688da9e56b019c', 'a3dd3f27e26733589cad28c9f9626b79aa9f8a591f2b1a48ef2324d11cc2b45d', '2026-08-20 19:28:22', NULL),
(839, 13, 'Delete', 'document', '3', 'CS-2026-0003 archived', '::1', NULL, 'a3dd3f27e26733589cad28c9f9626b79aa9f8a591f2b1a48ef2324d11cc2b45d', '7708488638eca3ae53e1706eef564b11b6481ad6ba5f85edf8fa972358387237', '2026-08-20 19:28:47', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `backups`
--

CREATE TABLE `backups` (
  `id` int(10) UNSIGNED NOT NULL,
  `file_key` varchar(255) NOT NULL,
  `size_bytes` bigint(20) UNSIGNED DEFAULT NULL,
  `storage_provider` varchar(30) NOT NULL,
  `status` enum('running','completed','failed') NOT NULL DEFAULT 'running',
  `error_message` varchar(500) DEFAULT NULL,
  `wrapped_dek` varbinary(255) DEFAULT NULL,
  `dek_iv` varbinary(32) DEFAULT NULL,
  `dek_auth_tag` varbinary(32) DEFAULT NULL,
  `file_iv` varbinary(32) DEFAULT NULL,
  `file_auth_tag` varbinary(32) DEFAULT NULL,
  `checksum_sha256` char(64) DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `backups`
--

INSERT INTO `backups` (`id`, `file_key`, `size_bytes`, `storage_provider`, `status`, `error_message`, `wrapped_dek`, `dek_iv`, `dek_auth_tag`, `file_iv`, `file_auth_tag`, `checksum_sha256`, `created_by`, `created_at`, `completed_at`, `company_id`) VALUES
(1, 'system-backups/pspf_edms-2026-08-16T22-52-02-436Z.sql.enc', 306597, 'aws_s3', 'completed', NULL, 0x043d56497f38f668e78e175298188aca57b7238efbe1451c0fb6593dda583529, 0x54eb8c19270f3607affa4fc6, 0x7475690e3bd1d9142102e0837b9e06cd, 0xeeb40337c8a23be61e74f65d, 0x67f6752308f056776561b7cd36306165, '3c387962cc27a27c844b7441b7fa70d1178b11fded5396006aae18409d685d89', 2, '2026-08-17 00:52:02', '2026-08-17 00:52:05', 1),
(2, 'system-backups/pspf_edms-2026-08-16T22-52-42-563Z.sql.enc', NULL, 'pending', 'running', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 2, '2026-08-17 00:52:42', NULL, 1),
(3, 'system-backups/pspf_edms-2026-08-16T22-56-55-621Z.sql.enc', 222290, 'aws_s3', 'completed', NULL, 0x5a7bf7b808053b37d503e7a93a4c5d758ffe1791e90b1256e58408f0b21e8cd9, 0x4b33f99b33c54aafb34aebbe, 0xf3437bba157cbc0ed221054086fa00e5, 0x877c272c4a1c4f1cc5398fa9, 0xb8a689acdf4755b8d07fbd1dc451dbb8, 'ac546a47cae382b6aea4c59bed940eae142b07923188a447a5bf8e7d4066fbf6', 2, '2026-08-17 00:56:55', '2026-08-17 00:56:58', 1),
(4, 'system-backups/pspf_edms-2026-08-16T22-57-31-628Z.sql.enc', 222500, 'aws_s3', 'completed', NULL, 0xeadb9dd37cccbdc31c6ca30fa5de64d771c954e56939af6617915ca1d6512ebe, 0xff293104f15dd994ae452606, 0xe7552262aa82db40727a9ee963a7f8e0, 0x87e54f3d0a1c9aed73ee5251, 0xba6a3aaf1d37d8ce5f43ace1dd8ac553, '4e9eef2adfffacee61abba9dcf00b6214bc0232c77b9a1ae155982f77b2ff785', 2, '2026-08-17 00:57:31', '2026-08-17 00:57:34', 1),
(5, 'system-backups/pspf_edms-2026-08-17T15-10-25-744Z.sql.enc', 235658, 'aws_s3', 'completed', NULL, 0x5156cdbe668340cf13fb580c8af7b91bea7bbbb0dceae95bb59817c672277c2f, 0x77ab5e12caa1f9697ebd3caa, 0xba01268af17a80bc88fb84f105451c0c, 0xe0357a1e58d14c3ab152d7cd, 0x49bba4588053a830081d3244f44f370f, '9e9f9b0108af68015697f643257718b961f9ebf900cdd7c5dc52743ff4142631', 10, '2026-08-17 17:10:25', '2026-08-17 17:10:29', 1),
(6, 'system-backups/pspf_edms-2026-08-19T20-39-49-755Z.sql.enc', 251694, 'local', 'completed', NULL, 0xef1d106e35bfcc077306c0d32c792cea5a29b2cdffdca12aa69f35171ec35736, 0xcd8cd1a8eaa11c7834cdbdf9, 0xb51a6780318afd511326cb095ae5b48e, 0x52d7dab87a75a4e8eb276c90, 0xf11e62967888457c0de3ca83b536a646, '19dd7c392cb9abd3de6f1b5d9d068d49c77ce5ab553579433e5c3d5e671167c3', 2, '2026-08-19 22:39:49', '2026-08-19 22:39:50', 1),
(7, 'system-backups/pspf_edms-2026-08-20T17-19-51-370Z.sql.enc', 299919, 'aws_s3', 'completed', NULL, 0x8590e76c4e0d6f7efc1027a9786c731433dcd73bee22b6e3a370e5b08de9467e, 0xe38275bb374e4680f542e5f1, 0x01d2be64e0213b678aaa540fd7a95036, 0xe7163f953a4d6ee0aac9792f, 0x854db1ad2480bfeaa73cb6a753154e5a, '261b31781b31a7dba59f9b98832b0c90790b8bf717daeae3820d4966f915c9ce', 10, '2026-08-20 19:19:51', '2026-08-20 19:19:55', 1);

-- --------------------------------------------------------

--
-- Table structure for table `capture_batches`
--

CREATE TABLE `capture_batches` (
  `id` int(10) UNSIGNED NOT NULL,
  `batch_no` varchar(40) NOT NULL,
  `source` enum('network_scanner','watched_folder','email_intake','device_upload','manual_upload','ftp') NOT NULL,
  `status` enum('running','completed','completed_with_errors','failed') NOT NULL DEFAULT 'completed',
  `pages` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `documents` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `success_rate` decimal(5,2) NOT NULL DEFAULT 0.00,
  `started_at` datetime DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `capture_batches`
--

INSERT INTO `capture_batches` (`id`, `batch_no`, `source`, `status`, `pages`, `documents`, `success_rate`, `started_at`, `completed_at`, `created_by`, `created_at`, `company_id`) VALUES
(1, 'BATCH-TEST-001', 'network_scanner', 'completed', 42, 10, 97.50, NULL, NULL, 2, '2026-08-16 14:20:49', 1),
(2, 'BAT-666', 'device_upload', 'completed', 1, 3, 100.00, NULL, NULL, 1, '2026-08-16 15:25:42', 1),
(3, 'BATCH-1786914256626', 'watched_folder', 'completed_with_errors', 1, 1, 100.00, '2026-08-16 23:04:16', '2026-08-16 23:04:17', 7, '2026-08-16 23:04:16', 1),
(4, 'BATCH-1786914392528', 'watched_folder', 'completed', 1, 1, 100.00, '2026-08-16 23:06:32', '2026-08-16 23:06:33', 7, '2026-08-16 23:06:32', 1),
(5, 'BATCH-1786914435417', 'manual_upload', 'completed', 2, 2, 100.00, '2026-08-16 23:07:15', '2026-08-16 23:07:16', 1, '2026-08-16 23:07:15', 1),
(6, 'BATCH-1786957319087', 'watched_folder', 'completed', 1, 1, 100.00, '2026-08-17 11:01:59', '2026-08-17 11:02:00', 7, '2026-08-17 11:01:59', 1),
(7, 'BATCH-1786957939275', 'watched_folder', 'failed', 1, 0, 0.00, '2026-08-17 11:12:19', '2026-08-17 11:12:19', 7, '2026-08-17 11:12:19', 1),
(8, 'BATCH-1786958299405', 'watched_folder', 'completed', 1, 1, 100.00, '2026-08-17 11:18:19', '2026-08-17 11:18:20', 7, '2026-08-17 11:18:19', 1),
(9, 'BATCH-1786958579495', 'watched_folder', 'completed', 1, 1, 100.00, '2026-08-17 11:22:59', '2026-08-17 11:23:00', 7, '2026-08-17 11:22:59', 1),
(10, 'BATCH-1787166563207', 'manual_upload', 'completed', 1, 1, 100.00, '2026-08-19 21:09:23', '2026-08-19 21:09:25', 10, '2026-08-19 21:09:23', 1),
(11, 'BATCH-1787172308196', 'watched_folder', 'completed', 1, 1, 100.00, '2026-08-19 22:45:08', '2026-08-19 22:45:08', 7, '2026-08-19 22:45:08', 1);

-- --------------------------------------------------------

--
-- Table structure for table `capture_batch_items`
--

CREATE TABLE `capture_batch_items` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `batch_id` int(10) UNSIGNED NOT NULL,
  `source_file_name` varchar(255) NOT NULL,
  `status` enum('succeeded','failed','duplicate') NOT NULL,
  `document_id` int(10) UNSIGNED DEFAULT NULL,
  `error_message` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `capture_batch_items`
--

INSERT INTO `capture_batch_items` (`id`, `batch_id`, `source_file_name`, `status`, `document_id`, `error_message`, `created_at`, `company_id`) VALUES
(1, 3, 'scanned-invoice-0042.txt', 'succeeded', 10, NULL, '2026-08-16 23:04:17', 1),
(2, 4, 'scanned-report-0099.txt', 'succeeded', 11, NULL, '2026-08-16 23:06:33', 1),
(3, 5, 'batch1.txt', 'succeeded', 12, NULL, '2026-08-16 23:07:16', 1),
(4, 5, 'batch2.txt', 'succeeded', 13, NULL, '2026-08-16 23:07:16', 1),
(5, 6, 'payout_voucher_demo1.txt', 'succeeded', 14, NULL, '2026-08-17 11:02:00', 1),
(6, 7, 'payout_voucher_demo1_dupe.txt', 'duplicate', 14, 'Duplicate of PV-2026-7673 (payout_voucher_demo1.txt)', '2026-08-17 11:12:19', 1),
(7, 8, 'payout_voucher_rejectme.txt', 'succeeded', 15, NULL, '2026-08-17 11:18:20', 1),
(8, 9, 'payout_voucher_escalateme.txt', 'succeeded', 16, NULL, '2026-08-17 11:23:00', 1),
(9, 10, 'Lucious-Lyon-payroll-2026-08-01-to-2026-08-19 (1).pdf', 'succeeded', 21, NULL, '2026-08-19 21:09:25', 1),
(10, 11, 'Rider_Employment_Agreement.docx', 'succeeded', 23, NULL, '2026-08-19 22:45:08', 1);

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(10) UNSIGNED NOT NULL,
  `company_code` varchar(20) NOT NULL,
  `name` varchar(190) NOT NULL,
  `registration_no` varchar(80) DEFAULT NULL,
  `tax_id` varchar(80) DEFAULT NULL,
  `contact_name` varchar(150) DEFAULT NULL,
  `contact_email` varchar(190) DEFAULT NULL,
  `contact_phone` varchar(30) DEFAULT NULL,
  `logo_provider` varchar(30) DEFAULT NULL,
  `logo_object_key` varchar(500) DEFAULT NULL,
  `logo_content_type` varchar(120) DEFAULT NULL,
  `favicon_provider` varchar(30) DEFAULT NULL,
  `favicon_object_key` varchar(500) DEFAULT NULL,
  `favicon_content_type` varchar(120) DEFAULT NULL,
  `theme_primary_color` char(7) DEFAULT NULL,
  `theme_secondary_color` char(7) DEFAULT NULL,
  `theme_accent_color` char(7) DEFAULT NULL,
  `custom_domain` varchar(190) DEFAULT NULL,
  `enabled_modules_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`enabled_modules_json`)),
  `storage_quota_bytes` bigint(20) UNSIGNED DEFAULT NULL,
  `max_users` int(10) UNSIGNED DEFAULT NULL,
  `status` enum('active','suspended','deleted') NOT NULL DEFAULT 'active',
  `last_login_at` datetime DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `companies`
--

INSERT INTO `companies` (`id`, `company_code`, `name`, `registration_no`, `tax_id`, `contact_name`, `contact_email`, `contact_phone`, `logo_provider`, `logo_object_key`, `logo_content_type`, `favicon_provider`, `favicon_object_key`, `favicon_content_type`, `theme_primary_color`, `theme_secondary_color`, `theme_accent_color`, `custom_domain`, `enabled_modules_json`, `storage_quota_bytes`, `max_users`, `status`, `last_login_at`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 'PSPF', 'Public Service Pensions Fund', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'active', '2026-08-20 19:19:33', 1, '2026-08-20 16:52:02', '2026-08-20 19:19:33'),
(2, 'ACME', 'Acme Corp', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '#112233', '#445566', '#FFD700', NULL, NULL, NULL, NULL, 'active', '2026-08-20 17:24:34', 1, '2026-08-20 16:54:12', '2026-08-20 17:27:24'),
(3, 'VELDX', 'Veldex Logistics', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'active', '2026-08-20 19:19:13', 1, '2026-08-20 18:00:21', '2026-08-20 19:19:13');

-- --------------------------------------------------------

--
-- Table structure for table `company_branding_history`
--

CREATE TABLE `company_branding_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL,
  `changed_field` enum('logo','favicon','theme_primary_color','theme_secondary_color','theme_accent_color','custom_domain') NOT NULL,
  `old_value` varchar(500) DEFAULT NULL,
  `new_value` varchar(500) DEFAULT NULL,
  `changed_by` int(10) UNSIGNED NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `company_branding_history`
--

INSERT INTO `company_branding_history` (`id`, `company_id`, `changed_field`, `old_value`, `new_value`, `changed_by`, `changed_at`) VALUES
(1, 2, 'theme_primary_color', NULL, '#112233', 1, '2026-08-20 17:27:24'),
(2, 2, 'theme_secondary_color', NULL, '#445566', 1, '2026-08-20 17:27:24'),
(3, 2, 'theme_accent_color', NULL, '#FFD700', 1, '2026-08-20 17:27:24');

-- --------------------------------------------------------

--
-- Table structure for table `departments`
--

CREATE TABLE `departments` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `departments`
--

INSERT INTO `departments` (`id`, `name`, `description`, `is_active`, `created_at`, `company_id`) VALUES
(1, 'Benefits', 'Pension claims and benefit processing', 1, '2026-08-15 22:00:27', 1),
(2, 'Finance', 'Contributions, payouts and treasury', 1, '2026-08-15 22:00:27', 1),
(3, 'Records Management', 'Registry, retention and disposal', 1, '2026-08-15 22:00:27', 1),
(4, 'ICT', 'Systems and integrations', 1, '2026-08-15 22:00:27', 1),
(5, 'Human Resources', 'Staff administration', 1, '2026-08-15 22:00:27', 1),
(7, 'Benefits', 'Pension claims and benefit processing', 1, '2026-08-20 16:54:12', 2),
(8, 'Finance', 'Contributions, payouts and treasury', 1, '2026-08-20 16:54:12', 2),
(9, 'Records Management', 'Registry, retention and disposal', 1, '2026-08-20 16:54:12', 2),
(10, 'ICT', 'Systems and integrations', 1, '2026-08-20 16:54:12', 2),
(11, 'Human Resources', 'Staff administration', 1, '2026-08-20 16:54:12', 2),
(12, 'Benefits', 'Pension claims and benefit processing', 1, '2026-08-20 18:00:21', 3),
(13, 'Finance', 'Contributions, payouts and treasury', 1, '2026-08-20 18:00:21', 3),
(14, 'Records Management', 'Registry, retention and disposal', 1, '2026-08-20 18:00:21', 3),
(15, 'ICT', 'Systems and integrations', 1, '2026-08-20 18:00:21', 3),
(16, 'Human Resources', 'Staff administration', 1, '2026-08-20 18:00:21', 3);

-- --------------------------------------------------------

--
-- Table structure for table `documents`
--

CREATE TABLE `documents` (
  `id` int(10) UNSIGNED NOT NULL,
  `record_no` varchar(40) NOT NULL,
  `title` varchar(255) NOT NULL,
  `document_type_id` int(10) UNSIGNED NOT NULL,
  `folder_id` int(10) UNSIGNED NOT NULL,
  `department_id` int(10) UNSIGNED DEFAULT NULL,
  `member_number` varchar(40) DEFAULT NULL,
  `member_name` varchar(150) DEFAULT NULL,
  `classification` enum('public','internal','restricted','confidential') NOT NULL DEFAULT 'internal',
  `status` enum('draft','pending_approval','approved','rejected','declared_final','archived','disposed') NOT NULL DEFAULT 'draft',
  `retention_class_id` int(10) UNSIGNED DEFAULT NULL,
  `retention_start_at` datetime DEFAULT NULL,
  `retention_due_at` datetime DEFAULT NULL,
  `current_version_id` int(10) UNSIGNED DEFAULT NULL,
  `owner_id` int(10) UNSIGNED NOT NULL,
  `created_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `documents`
--

INSERT INTO `documents` (`id`, `record_no`, `title`, `document_type_id`, `folder_id`, `department_id`, `member_number`, `member_name`, `classification`, `status`, `retention_class_id`, `retention_start_at`, `retention_due_at`, `current_version_id`, `owner_id`, `created_by`, `created_at`, `updated_at`, `company_id`) VALUES
(1, 'PC-2026-0001', 'Pension Claim - T. Dlamini', 1, 1, 1, '41-882-6117', 'Themba Dlamini', 'internal', 'disposed', 1, '2026-08-16 03:21:57', '2026-08-16 03:22:23', 1, 1, 1, '2026-08-15 23:22:02', '2026-08-20 16:52:05', 1),
(2, 'PY-2026-0002', 'Payout Authorisation - Batch 214', 4, 1, 1, NULL, NULL, 'confidential', 'approved', NULL, NULL, NULL, 2, 1, 1, '2026-08-15 23:22:26', '2026-08-20 16:52:05', 1),
(3, 'CS-2026-0003', 'RFP Document - EDMS Procurement', 3, 1, NULL, NULL, NULL, 'internal', 'archived', NULL, NULL, NULL, 3, 1, 1, '2026-08-16 00:47:04', '2026-08-20 19:28:47', 1),
(4, 'CS-2026-1651', 'Silalele Correctional Merged', 3, 1, NULL, 'Silalele', NULL, 'internal', 'disposed', NULL, NULL, NULL, 6, 1, 1, '2026-08-16 02:34:55', '2026-08-20 16:52:05', 1),
(5, 'PC-2026-8336', 'IMG 20260504 0001', 1, 1, NULL, '23234', NULL, 'internal', 'draft', NULL, NULL, NULL, 7, 2, 2, '2026-08-16 21:14:41', '2026-08-20 16:52:05', 1),
(6, 'CS-2026-TESTPREFIX1', 'Smart Upload Test Doc', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 8, 1, 1, '2026-08-16 21:47:25', '2026-08-20 16:52:05', 1),
(7, 'CS-2026-NOOVERRIDE1', 'No Override Test', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 9, 1, 1, '2026-08-16 21:48:23', '2026-08-20 16:52:05', 1),
(8, 'MS-2026-3424', 'Rider Employment Agreement', 5, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 10, 2, 2, '2026-08-16 22:05:40', '2026-08-20 16:52:05', 1),
(9, 'CS-2026-CLOUDFOLDER1', 'Cloud Folder Upload Test', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 11, 1, 1, '2026-08-16 22:10:45', '2026-08-20 16:52:05', 1),
(10, 'CS-2026-4162', 'scanned-invoice-0042.txt', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 12, 7, 7, '2026-08-16 23:04:17', '2026-08-20 16:52:05', 1),
(11, 'CS-2026-9682', 'scanned-report-0099.txt', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 13, 7, 7, '2026-08-16 23:06:33', '2026-08-20 16:52:05', 1),
(12, 'CS-2026-4113', 'batch1.txt', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 14, 1, 1, '2026-08-16 23:07:16', '2026-08-20 16:52:05', 1),
(13, 'CS-2026-1767', 'batch2.txt', 3, 1, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 15, 1, 1, '2026-08-16 23:07:16', '2026-08-20 16:52:05', 1),
(14, 'PV-2026-7673', 'payout_voucher_demo1.txt', 4, 1, NULL, NULL, NULL, 'internal', 'approved', NULL, NULL, NULL, 16, 7, 7, '2026-08-17 11:01:59', '2026-08-20 16:52:05', 1),
(15, 'PV-2026-0334', 'payout_voucher_rejectme.txt', 4, 1, NULL, NULL, NULL, 'internal', 'rejected', NULL, NULL, NULL, 17, 7, 7, '2026-08-17 11:18:20', '2026-08-20 16:52:05', 1),
(16, 'PV-2026-2568', 'payout_voucher_escalateme.txt', 4, 1, NULL, NULL, NULL, 'internal', 'pending_approval', NULL, NULL, NULL, 18, 7, 7, '2026-08-17 11:23:00', '2026-08-20 16:52:05', 1),
(20, 'MS-2026-2096', '.keep', 5, 1, 4, NULL, NULL, 'confidential', 'draft', 1, NULL, NULL, 22, 10, 10, '2026-08-19 15:14:04', '2026-08-20 16:52:05', 1),
(21, 'CS-2026-0386', 'Lucious-Lyon-payroll-2026-08-01-to-2026-08-19 (1).pdf', 3, 6, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 23, 10, 10, '2026-08-19 21:09:25', '2026-08-20 16:52:05', 1),
(22, 'PC-2026-1690', 'operation error', 1, 6, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 24, 2, 2, '2026-08-19 22:37:20', '2026-08-20 16:52:05', 1),
(23, 'CS-2026-3386', 'Rider_Employment_Agreement.docx', 3, 1, NULL, NULL, NULL, 'internal', 'pending_approval', NULL, NULL, NULL, 25, 7, 7, '2026-08-19 22:45:08', '2026-08-20 16:52:05', 1),
(24, 'SMK-2026-0001', 'Smoke Test Document', 8, 11, NULL, NULL, NULL, 'internal', 'draft', NULL, NULL, NULL, 26, 10, 10, '2026-08-20 19:20:17', '2026-08-20 19:22:41', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_acl`
--

CREATE TABLE `document_acl` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `target_type` enum('folder','document') NOT NULL,
  `target_id` int(10) UNSIGNED NOT NULL,
  `principal_type` enum('user','group') NOT NULL,
  `principal_id` int(10) UNSIGNED NOT NULL,
  `permission_level` enum('view','comment','edit','approve','full_control') NOT NULL,
  `granted_by` int(10) UNSIGNED NOT NULL,
  `granted_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_acl`
--

INSERT INTO `document_acl` (`id`, `target_type`, `target_id`, `principal_type`, `principal_id`, `permission_level`, `granted_by`, `granted_at`, `company_id`) VALUES
(7, 'folder', 1, 'user', 1, 'full_control', 10, '2026-08-18 14:36:15', 1),
(10, 'folder', 1, 'user', 1, 'comment', 10, '2026-08-19 15:14:04', 1),
(11, 'folder', 11, 'group', 1, 'view', 10, '2026-08-19 19:58:27', 1),
(13, 'document', 2, 'user', 2, 'full_control', 2, '2026-08-20 00:48:52', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_custom_fields`
--

CREATE TABLE `document_custom_fields` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `field_label` varchar(100) NOT NULL,
  `field_value` varchar(500) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_custom_fields`
--

INSERT INTO `document_custom_fields` (`id`, `document_id`, `field_label`, `field_value`, `created_at`, `company_id`) VALUES
(1, 6, 'Contract Ref', 'PC-2026-441', '2026-08-16 21:47:25', 1),
(2, 6, 'Renewal Date', '2027-03-01', '2026-08-16 21:47:25', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_encryption_keys`
--

CREATE TABLE `document_encryption_keys` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `document_version_id` int(10) UNSIGNED NOT NULL,
  `key_encryption_key_id` int(10) UNSIGNED NOT NULL,
  `algorithm` varchar(40) NOT NULL DEFAULT 'aes-256-gcm',
  `wrapped_dek` varbinary(512) NOT NULL,
  `dek_iv` varbinary(32) NOT NULL,
  `dek_auth_tag` varbinary(32) NOT NULL,
  `file_iv` varbinary(32) NOT NULL,
  `file_auth_tag` varbinary(32) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_encryption_keys`
--

INSERT INTO `document_encryption_keys` (`id`, `document_version_id`, `key_encryption_key_id`, `algorithm`, `wrapped_dek`, `dek_iv`, `dek_auth_tag`, `file_iv`, `file_auth_tag`, `created_at`, `company_id`) VALUES
(1, 1, 1, 'aes-256-gcm', 0x8b867deda527828f60b53430785df135eaa9413407d541cb728e2bb4a230a008, 0x09e1cd33a329aa9d0a99b4b9, 0xc74a7c2777c9368c113560fc67295a94, 0xb30fca3ab69d5455a3de03d6, 0xfbf0bd117bf2ff015e666d1776166648, '2026-08-15 23:22:02', 1),
(2, 2, 1, 'aes-256-gcm', 0xb8652efc2edb632d9284e255651eb342d7426dff86c7d052fa2627073dc84299, 0xcc6bbc0d09a44c6578e8699c, 0x3d3c5da7ef69993c01660a2e5cfe2fad, 0x0eefa6278c25052e7e3d9bb8, 0x0624b0a4c108402348588a41988189c0, '2026-08-15 23:22:26', 1),
(3, 3, 1, 'aes-256-gcm', 0x70a9c9e5cffae3448f006d580655fa7cf44c0df685ddc7d7558c63e7213dc245, 0x029d953a257a9d210e0a8885, 0x757f438fbbe3665ddb1bee6887aa16f5, 0x53030d34245bb14c1cf478c5, 0x80b5341f6f8e3f55f1544d937a487998, '2026-08-16 00:47:04', 1),
(4, 4, 1, 'aes-256-gcm', 0xb770166b946e3abf2d41240f19a3bb49f69e5180b1d537d367ee96229d50b82a, 0x633e5e32c4f0c20dc52ecc8d, 0x61d3dd4930228083d4a6f882a6f96de8, 0x1b914c6430b98876bada6cd1, 0x2972af418a6a62e6d89412456bc2bb81, '2026-08-16 02:23:14', 1),
(5, 5, 1, 'aes-256-gcm', 0x2282dac895a4ad74d0bb2507e01d346351e84e9531564bd31c1b902a329dc542, 0x0d62147628fe1d8629b06d1d, 0x96c6f0ae3ca95c6799f103f862ed1de3, 0x89b2436034783cdaa2e7fdba, 0xae7e6e30e431958f10d79946c252f25e, '2026-08-16 02:25:33', 1),
(6, 6, 1, 'aes-256-gcm', 0xf4822f7a801edbb0bb64a036f0d0fc425678b780932080339d74f3638f7f90c9, 0x8c775e25db1fada520ba477a, 0x0c913294427159afa5abd80e8f2bd2bf, 0x99eeed5673eae043378ee84f, 0x72aa9184f22defb0f902b17a0d2dd88f, '2026-08-16 02:34:55', 1),
(7, 7, 1, 'aes-256-gcm', 0x328bfb0eca70e8ab7a4f0b00d894758994bc2c5eb3eb15f224fe46d65ea85ef3, 0x8b23bc52399e87b5812e473e, 0x650384c60af5049a5ef871ba1bceb151, 0xeef6cb3b9e025e669fcddb48, 0x4e8e358f540cca0b9056280870503647, '2026-08-16 21:14:41', 1),
(8, 8, 1, 'aes-256-gcm', 0x39cd0541cd60ebfa54dbe69a0b9f787d56b92c4bd65a2f5eb9177a205ef3b604, 0x43a38a9b3e154d0df1b59e71, 0x367f840295324f66299df62334ff40bb, 0xde7c602597c0a543c69dd003, 0x8627675516bb110000217815875d7b0f, '2026-08-16 21:47:25', 1),
(9, 9, 1, 'aes-256-gcm', 0xedeaf9a2cd38977e08b1f7f262f4c9bbd62b6919e4e8f851c10344d5d6cd9a4f, 0x885f7f027d7b2628bb4e188a, 0xd6993c06f809414c1e283a4dabfd1565, 0x09903f9fc77ef5ac36b461d5, 0x36048a0e99f38967bd291331e81dfcf9, '2026-08-16 21:48:23', 1),
(10, 10, 1, 'aes-256-gcm', 0x2a7846cc7ecb96681cbb5dbd59bd4d9c11f40984c1920025e1bfc692bb6be2bb, 0x0be031c6d5a719aae4f1334c, 0x87b622b3da64f5f153d5523e6f53f2d1, 0xa4484d0bc56a031882139761, 0x29887742d510bec66627bdb23a0b853b, '2026-08-16 22:05:40', 1),
(11, 11, 1, 'aes-256-gcm', 0xa469c5fcce81be011641f85bbfb39bf065abef53a08749e55b9a64df8f2d239e, 0x5eae575141050948bfb6bc81, 0x97016f80e08e216d3add1a5560f20616, 0x5d491102bcc011ac2506324b, 0xad115e67d290cdf33fbbfcd30611a5aa, '2026-08-16 22:10:45', 1),
(12, 12, 1, 'aes-256-gcm', 0xcd00ac5a406c1771969c951a2871a1b18fca491544225c091354fb8c82a06678, 0x7687c127e4088376e37279a5, 0x7eb8a9a4c39f57ddae86f38e032cf4ad, 0xd81db4eaee93a7c08caeda31, 0x033988176719d183d7f605e0a7457492, '2026-08-16 23:04:17', 1),
(13, 13, 1, 'aes-256-gcm', 0x8a9a3fe32804a245911af47c465b3a19c32495a4d08bfa45f6b01f35929a21cd, 0xd269c48ba6882c8c8001768d, 0xd95b14ecb3ec90fe2d4dabea6ae80a76, 0xc2b5f3e2967b073ef8eb2680, 0x57a50906d39a88df08fc4883c6b665fe, '2026-08-16 23:06:33', 1),
(14, 14, 1, 'aes-256-gcm', 0x41780d1e07333e3eadd3fc47690976d3f0ffb1eabb0c0a4ee78eb7237f86f2d2, 0xe40ff1de0a902096c5c15030, 0x6a67df772df161ba802ac8d8a0060db4, 0x2a8496d044c5fed1b089db88, 0x098efe030bb5af1429d44df58f59156a, '2026-08-16 23:07:16', 1),
(15, 15, 1, 'aes-256-gcm', 0xc1ef45bd9c42b214f1ef498601dabe72a34fd258df006011abee56ed0869659d, 0xccd9bc8ee7fc9874c39bb150, 0x4300cc5d4295f5ab12823854a817a889, 0x6a9668162fef63213f4a4bb4, 0x527414cfdccccf83092dd0d3104ad635, '2026-08-16 23:07:16', 1),
(16, 16, 1, 'aes-256-gcm', 0xc6062ad077d86f374961d17f1d3c7a25049f63187dad59c3a7a7f485e946afe5, 0x78424ad10512fd93ca38821e, 0xad2c64576e1732837fff1237fc1a43df, 0xc46a77e7d21ab3398489380f, 0x709b7dc36d16fd64985d71079111741f, '2026-08-17 11:02:00', 1),
(17, 17, 1, 'aes-256-gcm', 0xd9918c84c3629dee9fc694677621a684658bcf517a104ecd1f91688dbfdd6145, 0x05b3353db374f262eb89ac1c, 0x9aec1086b8bb087b86c3e32d09421e5f, 0xc14fb249e9c948a547ac778e, 0x2ef325b75a181f5bd0ba3600cd96131f, '2026-08-17 11:18:20', 1),
(18, 18, 1, 'aes-256-gcm', 0x8cfc438be2057c2c805063eb3b9cce4428cce08447924e1bb1e25e0aef12c496, 0x038c91301da294dbab317db6, 0x5aadfdcfdbf20171398b31e0f916d53e, 0xedfa18338c193685dedc29c2, 0xcfe2cc5c0a2d39684d36decc9b8b8815, '2026-08-17 11:23:00', 1),
(20, 23, 1, 'aes-256-gcm', 0x865ca1011664e0016f314862610fcf1360c062502f771f1b30d73f86c4eb92ea, 0x0a68d459bc12aea4bdb05910, 0x2c5ff6a28f56255479195c9a5dc0f81d, 0xfa89c96b98046515f38bcccf, 0x5d7e97587785ee415a47f1c772d9352b, '2026-08-19 21:09:25', 1),
(21, 24, 1, 'aes-256-gcm', 0x4758952adfb4b7cbeea2b2637f1cedf8525772fab8cf14580f4ac21133065491, 0xc60cd686f531f3579a50c1c0, 0xe7507e6edce9b429be8384f36b6376b6, 0x181ac62af1b15621d3248b7b, 0x349b126232967b13547fc8e7b97923e9, '2026-08-19 22:37:20', 1),
(22, 25, 1, 'aes-256-gcm', 0x8a88330c09f38ff47f312f25623ce35703cace2b88d4fe52ec38278a5fe35d13, 0xedfdb68e2df3f327d8d38953, 0x1a6a540700df7cf6ba082c8f223ae2d9, 0x3729eddd2b76d0fc44caa02b, 0xae62925567aa9e3d418c50fea1ffd5e7, '2026-08-19 22:45:08', 1),
(23, 26, 1, 'aes-256-gcm', 0xb8b2a2164a7ea12f22910e4a66a439fb381647c9a4876332e3062a39af3a3100, 0x4758609fe388b30fc6d2504e, 0x78002be96fb557bd748a848947aded64, 0xf04857650a51ea486a95e134, 0x92deae4d84dc6cc109ee491a0de4db3f, '2026-08-20 19:20:17', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_storage_objects`
--

CREATE TABLE `document_storage_objects` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `provider` enum('aws_s3','azure_blob','gcp_storage','local') NOT NULL,
  `bucket_or_container` varchar(190) NOT NULL,
  `object_key` varchar(500) NOT NULL,
  `region` varchar(60) DEFAULT NULL,
  `content_type` varchar(120) NOT NULL DEFAULT 'application/octet-stream',
  `size_bytes` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `is_encrypted` tinyint(1) NOT NULL DEFAULT 1,
  `checksum_sha256` char(64) NOT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_storage_objects`
--

INSERT INTO `document_storage_objects` (`id`, `provider`, `bucket_or_container`, `object_key`, `region`, `content_type`, `size_bytes`, `is_encrypted`, `checksum_sha256`, `uploaded_at`, `company_id`) VALUES
(1, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/PC-2026-0001/v1/1786828922749-test-claim.txt.enc', NULL, 'text/plain', 81, 1, 'f3d61695fc62687d5575c08d1319620f823bec317e325d5001b94306965cba8d', '2026-08-15 23:22:02', 1),
(2, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/PY-2026-0002/v1/1786828946303-test-claim.txt.enc', NULL, 'text/plain', 81, 1, 'f3d61695fc62687d5575c08d1319620f823bec317e325d5001b94306965cba8d', '2026-08-15 23:22:26', 1),
(3, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/CS-2026-0003/v1/1786834024353-1778837365.pdf.enc', NULL, 'application/pdf', 587678, 1, '84b8e9c98b16de24ba234ddc0fc26f4d22d78c69d678a23ea7195843c6991463', '2026-08-16 00:47:04', 1),
(4, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/PC-2026-0001/v11/1786839794121-version2_test.txt.enc', NULL, 'text/plain', 201, 1, '9d81d48b4ef02b1fdb1195ce61a2b5f91581d63e85157427a13a02a1b23e6f64', '2026-08-16 02:23:14', 1),
(5, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/PC-2026-0001/v3/1786839933447-version3_test.txt.enc', NULL, 'text/plain', 75, 1, 'c41f2573d290e6c3f51e6765d48e4ceb26681bdfa543c7afb4403ac526e46ec4', '2026-08-16 02:25:33', 1),
(6, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/CS-2026-1651/v1/1786840495169-Silalele_Correctional_Merged.pdf.enc', NULL, 'application/pdf', 495934, 1, 'df15ca36dec634eae47a76c362f3d05670d09eb4347563c5f0b68ef9b62583e2', '2026-08-16 02:34:55', 1),
(7, 'aws_s3', 'demo-1719910682', 'documents/PC-2026-8336/v1/1786907674324-IMG_20260504_0001.pdf.enc', 'eu-north-1', 'application/pdf', 788119, 1, '01d7a3f6ad7253f4425916153901e13ca9e2bdff78d181a5d339ad5a3395850e', '2026-08-16 21:14:41', 1),
(8, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'smart-upload-test/documents/CS-2026-TESTPREFIX1/v1/1786909645966-test-upload.txt.enc', NULL, 'text/plain', 38, 1, '0950da315ed1fddda73dd18a8cc1f5839b0e99387d42e8c7a6884776d4178582', '2026-08-16 21:47:25', 1),
(9, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-NOOVERRIDE1/v1/1786909702419-test-upload.txt.enc', 'eu-north-1', 'text/plain', 38, 1, '0950da315ed1fddda73dd18a8cc1f5839b0e99387d42e8c7a6884776d4178582', '2026-08-16 21:48:23', 1),
(10, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/MS-2026-3424/v1/1786910740974-Rider_Employment_Agreement_.pdf.enc', NULL, 'application/pdf', 74215, 1, 'f15e38f7b8a98b3ab316b1f148f9b03e91d2de3fadfeb6b39f1eb1680903e357', '2026-08-16 22:05:40', 1),
(11, 'aws_s3', 'demo-1719910682', 'smart-upload-cloud-test/documents/CS-2026-CLOUDFOLDER1/v1/1786911044661-test-upload.txt.enc', 'eu-north-1', 'text/plain', 38, 1, '0950da315ed1fddda73dd18a8cc1f5839b0e99387d42e8c7a6884776d4178582', '2026-08-16 22:10:45', 1),
(12, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-4162/v1/1786914256656-scanned-invoice-0042.txt.enc', 'eu-north-1', 'text/plain', 48, 1, 'd1c1ca619205d246b19f5cd096fd8e50e9432718123d0d81ec7e4e77148e9e1c', '2026-08-16 23:04:17', 1),
(13, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-9682/v1/1786914392546-scanned-report-0099.txt.enc', 'eu-north-1', 'text/plain', 46, 1, '4ca5a7c4656e7d26df1d864cec8ecec864b560088c78b94f9e2f522a1276f9a1', '2026-08-16 23:06:33', 1),
(14, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-4113/v1/1786914435425-batch1.txt.enc', 'eu-north-1', 'text/plain', 26, 1, '7e7797276c60b79d6d9defecfc0ec0bf5403a249ce7224423f76c946df286496', '2026-08-16 23:07:16', 1),
(15, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-1767/v1/1786914436320-batch2.txt.enc', 'eu-north-1', 'text/plain', 50, 1, 'ac2a98b084af1527e82fd65a969bfe6bd8aa69654cb1dd4d70ceb8aef39e620f', '2026-08-16 23:07:16', 1),
(16, 'aws_s3', 'demo-1719910682', 'documents/PV-2026-7673/v1/1786957319132-payout_voucher_demo1.txt.enc', 'eu-north-1', 'text/plain', 115, 1, '061b0d239bda80d92df774f3efde247edd2474a0617ca1b700e4c8808a7ec294', '2026-08-17 11:01:59', 1),
(17, 'aws_s3', 'demo-1719910682', 'documents/PV-2026-0334/v1/1786958299463-payout_voucher_rejectme.txt.enc', 'eu-north-1', 'text/plain', 57, 1, '2b7344611c91cee8aa4caefdec1212196c67a088024abc6550792190f6b54c32', '2026-08-17 11:18:20', 1),
(18, 'aws_s3', 'demo-1719910682', 'documents/PV-2026-2568/v1/1786958579550-payout_voucher_escalateme.txt.enc', 'eu-north-1', 'text/plain', 58, 1, '8bb8beefb252817a5908d94aca80b51c9d742a9d8ad14f393d42bc46fce319ba', '2026-08-17 11:23:00', 1),
(19, 'aws_s3', 'demo-1719910682', 'rbac-cloud-verify/documents/CLOUD-VERIFY-001/v1/1787136561822-cloud_test_doc.txt.enc', 'eu-north-1', 'text/plain', 79, 1, 'b7853950fd63689ff3d40f72fc5233aac53c6ad1e5a9426111b15bc5c0cc3291', '2026-08-19 12:49:22', 1),
(20, 'aws_s3', 'aws_s3', 'finance/.keep', NULL, 'application/octet-stream', 0, 0, 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', '2026-08-19 13:15:21', 1),
(21, 'local', 'local', 'restricted-import-test/note.txt', NULL, 'text/plain', 30, 0, '84bc47bc17601448657c57b3b85a886398aa97317ddf13f9c234fcb06192e1fb', '2026-08-19 13:18:55', 1),
(22, 'aws_s3', 'aws_s3', 'James/.keep', NULL, 'application/octet-stream', 0, 0, 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', '2026-08-19 15:14:04', 1),
(23, 'aws_s3', 'demo-1719910682', 'documents/CS-2026-0386/v1/1787166563546-Lucious-Lyon-payroll-2026-08-01-to-2026-08-19 (1).pdf.enc', 'eu-north-1', 'application/pdf', 3041, 1, '8bb527c8136c470246f12ce565357802a7a9ff5bfa453cd09399bf237b960f3b', '2026-08-19 21:09:25', 1),
(24, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'james/documents/PC-2026-1690/v1/1787171840962-operation_error.png.enc', NULL, 'image/png', 79184, 1, '077c72c05680765ad89e68f9477e625c1b3ebabd3667dc163d039c68acf8fd35', '2026-08-19 22:37:20', 1),
(25, 'local', 'C:\\Users\\celim\\projects\\PSPF_EDMS\\pspf-edms\\backend\\storage', 'documents/CS-2026-3386/v1/1787172308301-Rider_Employment_Agreement.docx.enc', NULL, 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 11203, 1, '706b181fce285fd329e1a1a4b5b5503b473b9dc9106ca6600edf5fd06adbf8db', '2026-08-19 22:45:08', 1),
(26, 'aws_s3', 'demo-1719910682', 'documents/SMK-2026-0001/v1/1787246415743-smoketest.txt.enc', 'eu-north-1', 'text/plain', 19, 1, 'd6a1ce22f25d578514a9ef6196b14dc4b7d3d9b47de116174d3eb5597a6ce33e', '2026-08-20 19:20:17', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_types`
--

CREATE TABLE `document_types` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `code` varchar(20) NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_types`
--

INSERT INTO `document_types` (`id`, `name`, `code`, `company_id`) VALUES
(1, 'Claim — Retirement', 'PC', 1),
(2, 'Claim — Ill Health', 'IH', 1),
(3, 'Contribution Statement', 'CS', 1),
(4, 'Payout Voucher', 'PV', 1),
(5, 'Member Statement', 'MS', 1),
(7, 'Imported / Unclassified', 'IMP', 1),
(8, 'Smoke Test Type', 'SMK', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_versions`
--

CREATE TABLE `document_versions` (
  `id` int(10) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `version_no` int(10) UNSIGNED NOT NULL,
  `file_name` varchar(255) NOT NULL,
  `mime_type` varchar(120) NOT NULL,
  `size_bytes` bigint(20) UNSIGNED NOT NULL,
  `storage_object_id` bigint(20) UNSIGNED NOT NULL,
  `ocr_text` mediumtext DEFAULT NULL,
  `is_current` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_versions`
--

INSERT INTO `document_versions` (`id`, `document_id`, `version_no`, `file_name`, `mime_type`, `size_bytes`, `storage_object_id`, `ocr_text`, `is_current`, `created_by`, `created_at`, `company_id`) VALUES
(1, 1, 1, 'test-claim.txt', 'text/plain', 81, 1, NULL, 1, 1, '2026-08-15 23:22:02', 1),
(2, 2, 1, 'test-claim.txt', 'text/plain', 81, 2, NULL, 1, 1, '2026-08-15 23:22:26', 1);
INSERT INTO `document_versions` (`id`, `document_id`, `version_no`, `file_name`, `mime_type`, `size_bytes`, `storage_object_id`, `ocr_text`, `is_current`, `created_by`, `created_at`, `company_id`) VALUES
(3, 3, 1, '1778837365.pdf', 'application/pdf', 587678, 3, 'The Kingdom of Eswatini\nRequest for Proposal (RFP) Document\nfor\nProcurement of Consultancy Services\nProcurement Method: Open Tender\nSubject of Procurement: Supply, Implementation and Support of\nElectronic Document Management\nSystem\nProcurement Reference Number: PSPF/RFP/03/2026\nDate of Issue: 15 May 2026\nParticipation: International\n\n-- 1 of 98 --\n\nStandard Tender Document for Consultancy Services\nPREFACE\nThis Tender Document has been prepared by the Eswatini Public Procurement\nRegulatory Agency to be used for the procurement of Consultancy Services.\nThe document is customized to be consistent with the Public Procurement Act No. 07 of\n2011, the Public Procurement Regulations, 2020, other of the Laws of Eswatini, and\ninternational best practices”.\nThis Request for Proposals (RFP) shall be used to procure Consultancy Services above\nE500, 000.\nThe sale of this tender document to potential consultant(s) is discouraged.\nThose wishing to submit comments or questions on this Tender Document or to obtain\nadditional information are encouraged to contact:\nThe Chief Executive Officer\nEswatini Public Procurement Regulatory Agency\nRHUS Office Park, P.O. Box 9665\nKarl Grant Street, Mbabane\nESWATINI\nhttps://esppra.co.sz\ninfo@esppra.co.sz\n\n-- 2 of 98 --\n\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nStandard Request for Proposals Document\nTable of Contents\nSection 1. Instructions to Consultants 4\nSection 2. Proposal Data Sheet 32\nSection 3. Evaluation Methodology and Criteria 36\nSection 4. Proposal Forms 43\nSection 5. Eligible Countries\n78\nSection 6. Statement of Requirements 79\nSection 7. General Conditions of Contract 87\nSection 8. Special Conditions of Contract 88\nSection 9. Contract Forms 91\n\n-- 3 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nStandard Invitation to Consultants\nRequest for Proposals – Supply, Implementation and Support of an\nElectronic Document management System (EDMS)\n1. The Public Service Pensions Fund (PSPF) has allocated funds to be used for the\nacquisition of an Electronic Document Management System\n2. The Entity invites your sealed proposals for the provision of the above services.\n3. Bidding will be conducted in accordance with the Government of Eswatini’s Public\nProcurement Act and Regulations 2020 and the procedures described in Part 1:\nProposal Procedures.\n4This letter of invitation has been addressed to local and internation software and\nconsultancy firms:\n5. You may obtain further information from PSPF about the tendering documents at\nthe address given below at 7(a) from 8:30 AM – 4:30PM. A non-refundable tender\nfee of E1000.00 is payable prior to submission of the tender. A vendor should pay\nusing the below details and further attach the proof of payment to their tender\ndocuments:\nAccount name: Public Service Pension Fund Branch Name: Mbabane\nAccount No. 62007684625 Branch code: 280164\nAccount Type: Business Cheque Account Swift Code: FIRNSZMX\n6. Tenders must be delivered by email to the address below at 7(d) at or before\n12:00PM, WEDNESDAY, 10 JUNE 2026. Late Tenders shall be rejected. Tenders\nwill be opened in the presence of the Tenderers’ representatives who choose to\nattend at the address below at 7(e) at 1205PM, WEDNESDAY, 10 JUNE 2026.\n\n-- 4 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n7. There shall be a pre – proposal meeting.\n8. Address and contact details.\n(a) Information about the tender shall\nbe accessed from:\nprocurement@pspf.co.sz/\n(+268)24119000\n(b) Documents will be issued from: tenders@pspf.co.sz /\nwww.esppra.co.sz\n(c) Non-compulsory pre-tender\nmeeting\nN/A\n(d) Tenders must be delivered to: tenders@pspf.co.sz\n(e) Address of Tender opening link: TENDER OPENING LINK\nMeeting ID: 395 295 457 816 247\nPasscode: yJ7pg7yz\n9. Please inform us, upon receipt\n(a) whether you will submit a proposal alone or in association.\n10. The planned procurement schedule (subject to changes) is as follows:\nActivity Date\na. Issue of invitation to tender\nletter\n18 May 2026\nb. Pre-proposal conferencing None\nc. Proposal closing date 10 JUNE 2026\nd. Evaluation process 2026\ne. Notification and publication of\nNotice of Intention to Award\n20 July 2026\nf. Contract Award 6 August 2026\nName: Samuel Shongwe\nPosition of Authorised Official: ETB Chairperson\n\n-- 5 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nPART 1 – Proposal Procedures\nSection 1: Instructions to Consultants\nTable of Clauses\nA. General 6\n1. Scope of Proposal 6\n2. Source of Funds 6\n3. Corrupt Practices 7\n4. Eligible Consultants 8\n5. Conflict of Interest 9\nB. Request for Proposals Document 11\n6. Contents of Request for Proposals Document 11\n7. Clarification of Request for Proposals Document 12\n8. Amendment of Request for Proposals Document 12\nC. Preparation of Proposals 12\n9. Cost of Proposals 12\n10. Language of Proposal and Communications 13\n11. Preparation of Proposals 13\n12. Joint Ventures, Associations and Sub-contracting 13\n13. Professional Staff 14\n14. Technical Proposal 14\n15. Financial Proposal 15\n16. Proposal Prices 16\n17. Currencies of Proposal 17\n18. Documents Establishing the Eligibility of the Consultant 17\n19. Documents Establishing the Qualifications of the Consultant 18\n20. Period of Validity of Proposals 18\n21. Tender Security 18\n22. Format and Signing of Proposal 19\nD. Submission and Opening of Proposals 19\n23. Sealing and Marking of Proposals 19\n24. Deadline for Submission of Proposals 20\n25. Late Proposals 21\n\n-- 6 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n26. Withdrawal and Replacement of Proposals 21\n27. Proposal Opening 22\nE. Evaluation of Proposals 23\n28. Confidentiality 23\n29. Clarification of Proposals 23\n30. Compliance and Responsiveness of Proposals 24\n31. Nonconformities, Errors, and Omissions 24\n32. Preliminary Examination of Proposals – Eligibility and Administrative\nCompliance 26\n33. Detailed Evaluation 26\n34. Opening of Financial Proposals 27\n35. Conversion to Single Currency 27\n36. Margin of Preference 27\n37. Financial Comparison of Proposals 28\n38. Determination of Best Evaluated Proposal 28\n39. Post-qualification of the Consultant 28\n40. Negotiations 29\nF. Award of Contract 29\n41. Award Procedure 29\n42. Procuring Entity’s Right to Accept or Reject Any or All Proposals 29\n43. Signing and effectiveness of the Contract 30\n44. Debriefing 30\n45. Procurement Related Complaints and Administrative Review 30\n46. Abnormal Low and Abnormally High Prices 30\n\n-- 7 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 1. Instructions to Consultants\nA. General\n1. Scope of Proposal\n1.1 The Procuring Entity indicated in the Proposal Data Sheet (PDS), invites\nproposals for the provision of the Services specified in Section 6, Statement of\nRequirements (SOR) or Terms of Reference (TOR) to commence on the date\nindicated in the SOR/TOR.\n1.2 Procurement will be undertaken in compliance with the Public Procurement Act,\nand its Regulations of 2020.\n1.3 The Instructions to Consultants (ITC) should be read in conjunction with the\nPDS. The subject and procurement reference number are provided in the PDS.\n1.4 Throughout this Request for Proposals Document:\n(a) the term “in writing” means communicated in written form with proof of\nreceipt;\n(b) if the context so requires, singular means plural and vice versa;\n(c) “day” means calendar day unless specified as working day.\n2. Source of Funds\n2.1 The Procuring Entity has an approved budget from [Government funds, grants,\ndonor funds, etc] towards the cost of the procurement described in the PDS. The\nProcuring Entity intends to use these funds to place a contract for which this\nRequest for Proposals Document is issued.\n2.2 Payments will be made directly by the Procuring Entity and will be subject in all\nrespects to the terms and conditions of the resulting contract placed by the\nProcuring Entity.\n\n-- 8 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n3. Corrupt Practices\n3.1 It is the policy of the Government of The Kingdom of Eswatini through ESPPRA\nto require that Procuring Entities, as well as Consultants, observe the highest\nstandards of ethics during procurement and the execution of contracts.\n(a) In pursuit of this policy, the Government of Eswatini; defines, for the purposes\nof this provision, the terms set forth below as follows:\n(i) “corrupt practice” means the offering, giving, receiving, or soliciting,\ndirectly or indirectly, of anything of value, to influence the action of\na public official in the procurement process or in contract execution;\n(ii) “fraudulent practice” is any act or omission, including a\nmisrepresentation, that knowingly or recklessly misleads, or\nattempts to mislead, a party to obtain a financial or other benefit or\nto avoid an obligation;\n(iii) “collusive practice” is an arrangement between two or more parties\ndesigned to achieve an improper purpose, including to influence\nimproperly the actions of another party;\n(iv) “coercive practice” is impairing or harming, or threatening to impair\nor harm, directly or indirectly, any party or the property of the party\nto influence improperly the actions of a party;\n(b) The procuring entity will reject a recommendation for award if it\ndetermines that the Consultant recommended for award has engaged in\ncorrupt or fraudulent practices in competing for the Contract;\n(c) The Agency will suspend a Consultant from engaging in any public\nprocurement proceeding for a stated period of time, if it at any time\ndetermines that the Consultant has engaged in corrupt or fraudulent\npractices in competing for, or in executing, a Government contract.\n\n-- 9 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n3.2 Furthermore, Consultants shall be aware of the provision stated in Sub Clause\n15.1(g)-(h) and Sub Clause 2.2 of the General Conditions of Contract.\n3.3 In pursuit of the policy defined in Sub-Clause 3.1, the Procuring Entity may\nterminate a contract if it at any time determines that corrupt, fraudulent,\ncollusive or coercive practices were engaged in by representatives of the\nProcuring Entity or of a Consultant during the procurement or the execution of\nthat contract.\n3.4 In pursuit of the policy defined in Sub-clause 3.1, . the Code of Ethical Conduct for\nConsultants and Providers as provided in the bidding forms shall be signed by\nthe Consultant and submitted together with the other bidding forms. The\nGovernment of Eswatini may suspend a Consultant from engaging in any public\nprocurement or process for a period determined by the Eswatini Public\nProcurement Regulatory Agency (herein referred to as the Agency), where the\nConsultant is suspended from the procurement processes of an international\nagency of which Eswatini is a member.\n3.5 Any communications between a Consultant and the Procuring Entity related to\nmatters of alleged fraud or corruption must be made in writing and addressed\nto the Controlling Officer of the Procuring Entity.\n4. Eligible Consultants\n4.1 A Consultant, and all parties constituting the Consultant, shall meet the\nfollowing criteria to be eligible to participate in public procurement:\n(a) the Consultant has the legal capacity to enter into a contract;\n(b) the Consultant is not:\n(i) insolvent;\n(ii) in receivership;\n(iii) bankrupt; or\n(iv) being wound up\n(c) the Consultant’s business activities have not been suspended\n(d) the Consultant is not the subject of legal proceedings for any of the\ncircumstances in (b); and\n\n-- 10 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n(e) the Consultant has fulfilled his or her obligations to pay taxes and social\nsecurity contributions.\n4.2 A Consultant may be a natural person, private entity, government-owned\nentity, subject to ITC Sub-Clause 4.6 or any combination of them with a formal\nintent to enter into an agreement or under an existing agreement in the form of\na joint venture, consortium, or association. In the case of a joint venture,\nconsortium, or association, unless otherwise specified in the PDS, all parties\nshall be jointly and severally liable. In the case of a consortium or association,\nthe formal intent shall be by way of Memorandum of Understanding which shall\nbe registered with the Registrar of documents if signed in Eswatini or if signed\noutside Eswatini, shall be notarized.\n4.3 A Consultant, and all parties constituting the Consultant including sub-\ncontractors and key professional staff, shall have the nationality of an eligible\ncountry, in accordance with Section 5, Eligible Countries. A Consultant shall be\ndeemed to have the nationality of a country if the Consultant is a citizen or is\nconstituted, or incorporated, and operates in conformity with the provisions of\nthe laws of that country. This criterion shall also apply to the determination of\nthe nationality of proposed subcontractors for any part of the Contract including\nrelated works or supplies.\n4.4 A Consultant shall not have a conflict of interest, as defined in ITC Clause 5. All\nConsultants found to be in conflict of interest shall be disqualified.\n4.5 A firm that is under a suspension by the Agency in accordance with ITC Clause\n3.1 (c) or 3.4, at the date of the deadline for proposal submission or thereafter\nbefore contract signature, shall be disqualified.\n4.6 Government-owned enterprises shall be eligible only if they can establish that\nthey are legally and financially autonomous and operate under commercial law.\n4.7 Consultants shall provide such evidence of their continued eligibility\nsatisfactory to the Procuring Entity, as the Procuring Entity shall reasonably\nrequest.\n5. Conflict of Interest\n\n-- 11 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n5.1 The Eswatini Public Procurement Regulatory Framework requires that\nConsultants provide professional, objective, and impartial advice and at all\ntimes hold the Procuring Entity’s interests paramount, without any\nconsideration for future work, and strictly avoid conflicts with other\nassignments or their own corporate interests. Consultants shall not be hired for\nany assignment that would be in conflict with their prior or current obligations\nto other Procuring Entities, or that may place them in a position of not being\nable to carry out the assignment in the best interests of the Procuring Entity.\n5.2 A Consultant may be considered to have a conflict of interest with one or more\nparties in this procurement process, if they:\n(a) have controlling shareholders in common; or\n(b) receive or have received any direct or indirect subsidy from any of them;\nor\n(c) have the same legal representative for purposes of this proposal; or\n(d) have a relationship with each other, directly or through common third\nparties, that puts them in a position to have access to information about\nor influence on the proposal of another Consultant, or influence the\ndecisions of the Procuring Entity regarding this procurement process; or\n(e) submit more than one proposal in this procurement process. However,\nthis does not limit the participation of subcontractors in more than one\nproposal, or as Consultants and subcontractors simultaneously; or\n(f) have been engaged, or any of their affiliates have been engaged, by the\nProcuring Entity to provide supplies or works for the same project: or\n(g) may be in conflict with another of their, or their affiliates’ assignments by\nperforming this assignment.\n5.3 Consultants hired to provide consultancy services for the preparation or\nimplementation of a project, and any of their affiliates, shall be disqualified from\nsubsequently providing supplies, works or services related to the initial\nassignment (other than a continuation of the Consultant’s earlier consulting\nservices) for the same project.\n5.4 Consultants may be hired for downstream work, when continuity is essential,\nin which case this possibility shall be indicated in the PDS and the factors used\nfor the selection of the consultant will take the likelihood of continuation into\naccount. It will be the exclusive decision of the Procuring Entity whether or not\n\n-- 12 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nto have the downstream assignment carried out, and if it is carried out, which\nconsultant will be hired for the purpose.\n5.5 Any previous or ongoing participation in relation to the assignment by the\nConsultant, its professional staff, or its affiliates or associates under a contract\nwith the Procuring Entity or the Government of Eswatini may result in rejection\nof the proposal. Consultants should clarify their situation in that respect with\nthe Procuring Entity before preparing the proposal.\nB. Request for Proposals Document\n6. Contents of Request for Proposals Document\n6.1 This Request for Proposals Document consists of Parts 1, 2, and 3, which\ninclude all the Sections indicated below, and should be read in conjunction with\nany addenda issued in accordance with ITC Clause 8.\nPART 1 Procurement Procedures\n▪ Section 1. Instructions to Consultants (ITC)\n▪ Section 2. Proposal Data Sheet (PDS)\n▪ Section 3. Evaluation Methodology and Criteria\n▪ Section 4. Proposal Forms\n▪ Section 5. Eligible Countries\nPART 2 Statement of Requirements\n▪ Section 6. Statement of Requirements\nPART 3 Contract\n▪ Section 7. General Conditions of Contract (GCC) for the Procurement of\nConsultancy Services\n▪ Section 8. Special Conditions of Contract (SCC)\n▪ Section 9. Contract Forms\n6.2 Proposals from Consultants who did not obtain the Request for Proposals\nDocument directly from the Procuring Entity will be rejected during evaluation\n\n-- 13 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[Where pre-qualification has been done and RFP sent directly to pre-qualified\nconsultants].\n6.3 The Consultant is expected to examine all instructions, forms, terms, and\nrequirements in the Request for Proposals Document. Failure to furnish all\ninformation or documentation required by the Request for Proposals Document\nmay result in the rejection of the proposal.\n7. Clarification of Request for Proposals Document\nA prospective Consultant requiring any clarification of the Request for\nProposals Document shall contact the Procuring Entity in writing at the\nProcuring Entity’s address indicated in the PDS. The Procuring Entity will\nrespond in writing to any request for clarification, provided that such request is\nreceived no later than the date indicated in the PDS. The Procuring Entity shall\nforward copies of its response to all Consultants who have acquired the\nRequest for Proposals Document directly from it, including a description of the\ninquiry but without identifying its source. Should the Procuring Entity deem it\nnecessary to amend the Request for Proposals Document as a result of a\nclarification, it shall do so following the procedure under ITC Clause 8 and Sub-\nClause 24.2.\n8. Amendment of Request for Proposals Document\n8.1 Prior to the deadline for submission of proposals, the Procuring Entity may\namend the Request for Proposals Document by issuing addenda.\n8.2 Any addendum issued shall be part of the Request for Proposals Document and\nshall be communicated in writing to all who have obtained the Request for\nProposals Document directly from the Procuring Entity.\n8.3 To give prospective Consultants reasonable time in which to take an addendum\ninto account in preparing their proposals, the Procuring Entity may, at its\ndiscretion, extend the deadline for the submission of proposals, pursuant to ITC\nSub-Clause 24.2.\nC. Preparation of Proposals\n9. Cost of Proposals\n\n-- 14 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nThe Consultant shall bear all costs associated with the preparation and\nsubmission of its proposal, including any negotiations with or visits to the\nProcuring Entity, and the Procuring Entity shall not be responsible or liable for\nthose costs, regardless of the conduct or outcome of the procurement process.\n10. Language of Proposal and Communications\n10.1 The medium of communication shall be in writing.\n10.2 The proposal, as well as all correspondence and documents relating to the\nproposal exchanged by the Consultant and the Procuring Entity, shall be written\nin English unless otherwise specified in the PDS.\n10.3 Supporting documents and printed literature that are part of the proposal may\nbe in another language provided they are accompanied by an accurate\ntranslation of the relevant passages in the language specified in ITC Sub-Clause\n10.2, in which case, for purposes of interpretation of the proposal, such\ntranslation shall govern.\n11. Preparation of Proposals\n11.1 Consultants are required to prepare and submit separate technical and financial\nproposals. The proposal submission method shall be a one stage two-envelope\nmethod, unless otherwise specified in the PDS. The one stage two-envelope\nsubmission method requires a consultant to submit a single envelope\ncontaining two separately sealed envelopes, labelled technical and financial\nproposals which are opened on different dates at separate proposal openings.\n11.2 A pre-proposal meeting will be held where necessary and shall be indicated in\nthe PDS. Attendance at the pre-proposal meeting is optional.\n12. Joint Ventures, Associations and Sub-contracting\n12.1 If a Consultant considers that it does not have all the expertise for the\nassignment, it may obtain a full range of expertise by associating with individual\nconsultant(s) or other Consultants or entities in a joint venture or by sub-\ncontracting as appropriate, unless otherwise specified in the PDS.\n12.2 Consultants must obtain the approval of the Procuring Entity to enter into a\njoint venture with Consultants not invited for this assignment or other short-\nlisted Consultants.\n\n-- 15 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n12.3 International Consultants for large contracts are encouraged to seek the\nparticipation of national Consultants by entering into a joint venture with, or\nsubcontracting part of the assignment to national Consultants.\n13. Professional Staff\n13.1 For assignments on a staff-time basis, the estimated number of professional\nstaff-months or budget is given in the PDS. The proposal shall, however, be\nbased on the number of professional staff-months estimated by the\nConsultant.\n13.2 It is desirable that the majority of the key professional staff proposed are\npermanent employees of the Consultant or have an extended and stable working\nrelationship with the Consultant.\n13.3 Proposed professional staff must, as a minimum, have the experience indicated\nin the Statement of Requirements/Terms of Reference, preferably working\nunder conditions similar to those prevailing in Eswatini.\n13.4 The consultant and the professional staff shall confirm their availability for the\nassignment using the Forms included in section 4.\n13.5 Alternative professional staff shall not be proposed, and only one curriculum\nvitae (CV) may be submitted for each position.\n13.6 As the determination of the Best Evaluated Proposal will be based, among other\nfactors, on an evaluation of proposed key professional staff, the Procuring\nEntity expects to award a contract on the basis of the experts and specialists\nnamed in the proposal.\n13.7 The Procuring Entity will not consider substitutions unless both parties agree\nthat undue delay in the procurement process makes such substitution\nunavoidable or that such changes are critical to meet the objectives of the\nassignment. If this is not the case and if it is established that key staff were\noffered in the proposal without confirming their availability, the proposal may\nbe rejected.\n14. Technical Proposal\n14.1 The technical proposal shall provide the following information using the\nstandard forms contained in Section 4, Proposal Forms:\n(a) The declarations included in the Technical Proposal Submission Sheet\n(Section 4.1.1);\n\n-- 16 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n(b) An outline of recent experience on assignments of a similar nature\n(Section 4.1.3). For each assignment, the outline should indicate, inter\nalia, the profiles of the staff proposed, the duration of the assignment, the\ncontract amount and the Consultant’s involvement;\n(c) Any comments or suggestions on the Terms of Reference (Section 4.1.4);\n(d) A description of the methodology for performing the assignment (Section\n4.1.5);\n(e) The list of the proposed staff team by specialism, the proposed\nassignment of tasks for each staff team member and their timing (Section\n4.1.6);\n(f) CVs of the proposed professional staff, signed by both the staff member\nand the authorised representative submitting the proposal (Section 4.1.7).\nKey information should include the number of years working for the\nConsultant and the degree of responsibility held in various assignments;\nConfirmation of availability of staff (Section 4.1.8)\n(g) Estimates of the total staff input (professional and support staff time)\nneeded to carry out the assignment, supported by bar chart diagrams\nshowing the time proposed for each professional staff team member\n(Section 4.1.9);\n(h) A description of the Work or Activity Schedule for performing the\nassignment (Section 4.1.10)\n(i) A Tender Security or Tender Securing Declaration, as required by the ITC\nClause 21 (Section 4.1.11 and 4.1.12);\n(j) Written confirmation authorising the signatory of the proposal to commit\nthe Consultant, in accordance with ITC Sub-Clause 22.2;\n(k) Documentary evidence in accordance with ITC Clause 18 establishing the\nConsultant’s eligibility;\n(l) Documentary evidence in accordance with ITC Clause 19 establishing the\nConsultant’s qualifications to perform the contract if its proposal is\naccepted;\n(m) Any additional information requested in the PDS.\n14.2 The technical proposal shall not include any financial information.\n15. Financial Proposal\n\n-- 17 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n15.1 The financial proposal shall list all costs associated with the assignment, using\nthe following standard forms contained in Section 4, Proposal Forms:\n(a) Financial Proposal Submission Sheet (Section 4.2.1);\n(b) Summary of Proposal Price Breakdown of Lump Sum (Section 4.2.2);\n(c) Breakdown of Fees (Section 4.2.3);\n(d) Breakdown of Reimbursables (Section 4.2.4) for staff (foreign and\nnational in the field and at headquarters); such as subsistence (per diem,\nhousing), transportation (international and local for mobilisation and\ndemobilisation;\n(e) Breakdown of Miscellaneous Expenses (Section 4.2.5), printing of\ndocuments, etc.;\n(f) Any additional information requested in the PDS.\n15.2 The total proposal price shall be broken down into the following cost\ncomponents using the appropriate forms:\n(a) Fees\n(b) Reimbursable expenditure\n(c) Miscellaneous expenses\n15.3 Where indicated in the PDS, the total proposal price shall be broken down into\nthe separate activities indicated in Section 6, Statement of Requirements with\nthe cost elements in ITC Sub Clause 15.2 expressed for each activity.\n15.4 The financial proposal should clearly estimate, as a separate amount, the local\ntaxes (including social security), duties, fees, levies, and other charges imposed\nunder the applicable law, on the Consultant and their personnel (other than\nnationals of or permanent residents in Eswatini), unless the PDS specifies\notherwise.\n15.5 The completed financial proposal forms will be used to compile the Breakdown\nof Contract Price in any resulting Agreement as adjusted if necessary, during\nevaluation or negotiation. The Breakdown of Contract Price will determine\nprices for any additional Services or costs.\n15.6 Where commissions and gratuities have or shall be paid by the Consultant in\nrelation to the assignment these shall be listed in the Financial Proposal\nSubmission Sheet.\n16. Proposal Prices\n\n-- 18 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n16.1 Prices quoted by the Consultant shall be fixed during the Consultant’s\nperformance of the Contract and not subject to variation on any account, unless\notherwise specified in the PDS. A proposal submitted with an adjustable price\nquotation shall be treated as non-responsive and shall be rejected, pursuant to\nITC Clause 30. However, if in accordance with the PDS, prices quoted by the\nConsultant shall be subject to adjustment during the performance of the\nContract, a proposal submitted with a fixed price quotation shall not be rejected,\nbut the price adjustment shall be treated as zero.\n17. Currencies of Proposal\n17.1 Unless otherwise specified in the PDS, proposal prices shall be quoted in the\nfollowing currencies:\n(a) for Services originating in Eswatini, the proposal prices shall be quoted in\nEswatini currency (Lilangeni), unless otherwise specified in the PDS; and\n(b) for Services originating from outside Eswatini, the proposal prices shall be\nquoted in the currency of the expense or in the currency of the\nConsultant’s country.\n17.2 If a Consultant wishes to be paid in a currency or a combination of currencies\ndifferent from the one in which it was requested to express its quotation, it shall\nas part of its offer:\n(a) indicate its requirement to be paid in other currencies, including the\namount in each currency or the percentage of the quoted price\ncorresponding to each currency;\n(b) justify, to the Procuring Entity’s satisfaction, the requirement to be paid\nin the currencies requested; and\n(c) utilise the rate of exchange specified by the Procuring Entity to express its\noffer in the currency required by the Procuring Entity. The source, date,\nand type of exchange rate to be used is indicated in ITC Clause 35.\n18. Documents Establishing the Eligibility of the Consultant\n18.1 To establish their eligibility in accordance with ITC Clause 4, Consultants shall\ncomplete the eligibility declarations in the Technical Proposal Submission\nSheet, included in Section 4, Proposal Forms and submit the documents\nrequired in Section 3, Evaluation Methodology and Criteria.\n\n-- 19 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n19. Documents Establishing the Qualifications of the Consultant\n19.1 To establish its qualifications to perform the Contract, the Consultant shall\nsubmit any evidence specified in Section 3, Evaluation Methodology and\nCriteria.\n20. Period of Validity of Proposals\n20.1 Proposals shall remain valid until the date specified in the PDS. A proposal valid\nfor a shorter period shall be rejected by the Procuring Entity as non-compliant.\n20.2 During this period, the Consultant is expected to keep available the professional\nstaff proposed for the assignment. The Procuring Entity will make its best\neffort to complete the procurement process within this period.\n20.3 In exceptional circumstances, prior to the expiration of the proposal validity period,\nthe Procuring Entity may request Consultants to extend the period of validity of\ntheir proposals. The request and the responses shall be made in writing. If a Tender\nSecurity or Tender Securing Declaration is requested in accordance with ITC Clause\n21, it shall also be extended for a corresponding period. A Consultant may refuse\nthe request without being liable for forfeiture of its Tender Security or execution of\nits Tender Securing Declaration. A Consultant granting the request shall not be\nrequired or permitted to modify its proposal.\n21. Tender Security\n21.1 The Consultant shall furnish as part of its proposal a Tender Security or Tender\nSecuring Declaration, in original form and in the case of a Tender Security, in the\namount and currency specified in the PDS.\n21.2 The Tender Security or Tender Securing Declaration shall be submitted using\nthe Form included in Section 4, Proposal Forms. The Tender Securing\nDeclaration shall be valid until the date specified in the PDS.\n21.3 Any proposal not accompanied by a Tender Security or substantially responsive\nTender Securing Declaration, if one is required in accordance with ITC Clause 21,\nshall be rejected by the Procuring Entity as non-compliant.\n21.4 The Tender Security of all consultants shall be returned within the period\nstipulated in Regulation 52(17) of the Public Procurement Regulations of 2020.\n\n-- 20 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n21.5 If a Consultant withdraws its proposal during the period of proposal\nvalidity specified by the Consultant on the Proposal Submission Sheet, except\nas provided in ITC Sub-Clause 20.3; or\n(a) The Tender Security may be forfeited, or Tender Securing Declaration\nexecuted if the successful Consultant fails to:\n(i) sign the Contract in accordance with ITC Clause 43;\n(ii) furnish any Performance Security required in accordance with ITC\nClause 45; or\n(iii) accept the correction of its proposal price pursuant to ITC Sub-\nClause 31.5\n.\n22. Format and Signing of Proposal\n22.1 The Consultant shall prepare one original of each of the documents comprising\nthe technical and the financial proposal as described in ITC Clauses 14 and 15\nand clearly mark both “ORIGINAL”. In addition, the Consultant shall submit\ncopies of both the technical and financial proposals, in the number specified in\nthe PDS and clearly mark each of them “COPY”. In the event of any discrepancy\nbetween the original and the copies, the original shall prevail.\n22.2 The original and all copies of the proposal shall be typed or written in indelible ink\nand shall be signed by a person duly authorised to sign on behalf of the Consultant\nThe name and position held by each person signing the authorisation must be\ntyped or printed below the signature. All pages of the proposal, except for\nunamended printed literature, shall be signed or initialled by the person signing the\nproposal.\n22.3 Any interlineations, erasures, or overwriting shall be valid only if they are signed\nor initialled by the person signing the proposal.\nD. Submission and Opening of Proposals\n23. Sealing and Marking of Proposals\n23.1 The original and all copies of the technical proposal shall be placed in a sealed\nenvelope clearly marked “Technical Proposal,” and the original and all copies of\nthe financial proposal in a separate sealed envelope clearly marked “Financial\n\n-- 21 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nProposal”. The envelopes shall be securely sealed in such a manner that\nopening and resealing cannot be achieved undetected.\n23.2 The envelopes containing the technical and financial proposals shall:\n(a) bear the name and address of the Consultant;\n(b) be addressed to the Procuring Entity in accordance with ITC Clause 24.1;\nand\n(c) bear the Procurement Reference Number of this procurement process.\n23.3 The financial proposal shall also bear a warning “Do Not Open with the technical\nproposal”.\n23.4 The two envelopes shall be placed in an outer envelope which shall be securely\nsealed in such a manner that opening and resealing cannot be achieved\nundetected.\n23.5 The outer envelope shall:\n(a) bear the name and address of the Consultant;\n(b) be addressed to the Procuring Entity in accordance with ITC Sub-Clause\n24.1;\n(c) bear the Procurement Reference number of this procurement process;\nand\n(d) bear a warning not to open before the time and date for proposal opening,\nin accordance with ITC Sub-Clause 24.1.\n23.6 If all envelopes are not sealed and marked as required, the Procuring Entity will\nassume no responsibility for the misplacement or premature opening of the\nproposal.\n24. Deadline for Submission of Proposals\n24.1 Proposals must be received by the Procuring Entity at the address and no later\nthan the date and time indicated in the PDS.\n24.2 The Procuring Entity may, at its discretion, extend the deadline for the\nsubmission of proposals by amending the Request for Proposals Document in\naccordance with ITC Clause 8, in which case all rights and obligations of the\nProcuring Entity and Consultants previously subject to the deadline shall\nthereafter be subject to the deadline as extended.\n\n-- 22 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n25. Late Proposals\n25.1 The Procuring Entity shall not consider any proposal that arrives after the\ndeadline for submission of proposals, in accordance with ITC Clause 24. Any\nproposal received by the Procuring Entity after the deadline for submission of\nproposals shall be declared late, rejected, and returned unopened to the\nConsultant.\n26. Withdrawal and Replacement of Proposals\n26.1 A Consultant may withdraw or replace its proposal after it has been submitted\nat any time before the deadline for submission of proposals by sending a\nwritten notice, duly signed by an authorised representative, which shall include\na copy of the authorisation in accordance with ITC Sub-Clause 22.2. Any\ncorresponding replacement of the proposal must accompany the respective\nwritten notice. All notices must be:\n(a) submitted in accordance with ITC Clauses 22 and 23 (except that\nwithdrawals notices do not require copies), and in addition, the respective\nenvelopes shall be clearly marked “WITHDRAWAL” or “REPLACEMENT”;\nand\n(b) received by the Procuring Entity prior to the deadline prescribed for\nsubmission of proposals, in accordance with ITC Clause 24.\n26.2 Proposals requested to be withdrawn in accordance with ITC Sub-Clause 26.1\nshall be returned unopened to the Consultant.\n26.3 No proposal may be withdrawn or replaced in the interval between the deadline\nfor submission of proposals and the expiration of the period of proposal validity\nspecified by the Consultant on the Proposal Submission Sheet or any extension\nthereof.\n26.4 Proposals may only be modified by withdrawal of the original proposal and\nsubmission of a replacement proposal in accordance with ITC Sub-Clause 26.1.\nModifications submitted in any other way shall not be taken into account in the\nevaluation of proposals.\n\n-- 23 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n27. Proposal Opening\n27.1 The Procuring Entity shall conduct the proposal opening in the presence of\nConsultants` designated representatives who choose to attend, at the address,\ndate and time specified in the PDS.\n27.2 First, envelopes marked “WITHDRAWAL” shall be opened and read out and the\nenvelope with the corresponding proposal shall not be opened but returned to\nthe Consultant. No proposal withdrawal shall be permitted unless the\ncorresponding withdrawal notice contains a valid authorisation to request the\nwithdrawal and is read out at the proposal opening.\n27.3 All other outer envelopes including those marked “REPLACEMENT” shall be\nopened and the technical proposals within them opened. Replacement\nproposals shall be recorded as such on the record of the proposal opening. The\ncorresponding proposal that is being replaced shall be returned unopened to\nthe consultant.\n27.4 All technical proposals shall be opened one at a time, reading out: the name of\nthe Consultant; the presence of a Tender Security or Tender Securing\nDeclaration, if required; and any other details as the Procuring Entity may\nconsider appropriate. No proposal shall be rejected at the proposal opening.\n27.5 Only envelopes that are opened and read out at the proposal opening shall be\nconsidered further.\n27.6 The financial proposals shall remain sealed until the time and date notified for\nthe opening of the financial proposals. Evaluators of technical proposals shall\nhave no access to the financial proposals until the detailed evaluation is\nconcluded and the result established.\n27.7 The Procuring Entity shall prepare a record of the proposal opening that shall\ninclude, as a minimum: the name of the Consultant, the presence or absence of\na Proposal Securing Declaration where required and any other information that\nis required to be stated at the public opening as indicated in the request for\nproposals. The Consultants’ representatives who are present shall be\nrequested to sign the record. The omission of a Consultant’s signature on the\nrecord shall not invalidate the contents and effect of the record.\n\n-- 24 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nE. Evaluation of Proposals\n28. Confidentiality\n28.1 Information relating to the examination, evaluation, comparison, and post-\nqualification of proposals, and recommendation of contract award, shall not be\ndisclosed to Consultants or any other persons not officially concerned with such\nprocess until information detailing the Best Evaluated Consultant is\ncommunicated to all Consultants.\n28.2 Any effort by a Consultant to influence the Procuring Entity in the examination,\nevaluation, comparison, and post-qualification of the proposals or contract\naward decisions may result in the rejection of its proposal.\n28.3 Notwithstanding ITC Clause 28.2, from the time of proposal opening to the time\nof Contract award, if any Consultant wishes to contact the Procuring Entity on\nany matter related to the procurement process, it should do so in writing.\n29. Clarification of Proposals\n29.1 To assist in the examination, evaluation, comparison and post-qualification of\nthe proposals, the Procuring Entity may, at its discretion, ask any Consultant for\na clarification of its proposal. Any clarification submitted by a Consultant that\nis not in response to a request by the Procuring Entity shall not be considered.\nThe Procuring Entity’s request for clarification and the response shall be in\nwriting. No change in the price or substance of the proposal shall be sought,\n\n-- 25 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\noffered, or permitted, except to confirm the correction of arithmetic errors\ndiscovered by the Procuring Entity in the evaluation of the financial proposals,\nin accordance with ITC Clause 31.4.\n29.2 If a Consultant does not provide clarifications of its Proposal by the date\nand time set in the PE’s request for clarification, its Proposal may be rejected.\n30. Compliance and Responsiveness of Proposals\n30.1 The Procuring Entity’s determination of a proposal’s compliance and\nresponsiveness shall be based on the contents of the proposal itself.\n30.2 A substantially compliant and responsive proposal is one that conforms to all\nthe terms, conditions, and requirements of the Request for Proposals\nDocument without material deviation, reservation, or omission. A material\ndeviation, reservation, or omission is one that:\n(a) is inconsistent with the request for proposal and which may limit in any\nsubstantial way, the rights of the procuring entity or the obligations of\nthe consultant under the contract;\n(b) if corrected would unfairly affect the competitive position of the other\nconsultants whose proposals are administratively compliant; or\n(c) impacts the key factors of a procurement including cost, risk, time and\nquality and causes unacceptable -\n(i) time schedules, where it is stated in the request for proposals that\ntime is of the essence;\n(ii) alternative technical details, such as design, materials,\nworkmanship, specifications, standards or methodologies; or\n(iii) counter proposals with respect to key contract terms and conditions,\nsuch as payment terms, price adjustment, liquidated damages, sub-\ncontracting or warranty.\n30.3 If a proposal is not substantially compliant and responsive to the Request for\nProposals Document, it shall be rejected by the Procuring Entity and may not\nsubsequently be made compliant and responsive by the Consultant by\ncorrection of the material deviation, reservation, or omission.\n31. Nonconformities, Errors, and Omissions\n\n-- 26 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n31.1 Provided that a proposal is substantially compliant and responsive, the\nProcuring Entity may waive any non-conformity or omission in the proposal\nthat does not constitute a material deviation.\n31.2 Provided that a proposal is substantially compliant and responsive, the\nProcuring Entity may request that the Consultant submit the necessary\ninformation or documentation, within a reasonable period of time, to rectify\nnonmaterial nonconformities or omissions in the proposal related to\ndocumentation requirements. Such omission shall not be related to any aspect\nof the price of the proposal. Failure of the Consultant to comply with the\nrequest may result in the rejection of its proposal.\n31.3 Provided that a proposal is substantially compliant and responsive, the\nProcuring Entity shall rectify nonmaterial nonconformities or omissions. To this\neffect, the proposal price may be adjusted, for comparison purposes only, to\nreflect the price of the missing or non-conforming item or component. The cost\nof any missing items will be added to the proposal price using the highest price\nfrom other consultants.\n31.4 Provided that the proposal is substantially compliant and responsive, the\nProcuring Entity shall correct arithmetic errors on the following basis:\n(a) if there is a discrepancy between the unit price and the total price that is\nobtained by multiplying the unit price and quantity, the unit price shall\nprevail and the total price shall be corrected, unless in the opinion of the\nProcuring Entity there is an obvious misplacement of the decimal point in\nthe unit price, in which case the total price as quoted shall govern and the\nunit price shall be corrected;\n(b) if there is an error in a total corresponding to the addition or subtraction\nof subtotals, the subtotals shall prevail, and the total shall be corrected;\nand\n(c) if there is a discrepancy between words and figures, the amount in words\nshall prevail, unless the amount expressed in words is related to an\narithmetic error, in which case the amount in figures shall prevail subject\nto (a) and (b) above.\n31.5 If the Consultant that submitted the best evaluated bid does not accept the\ncorrection of errors, its proposal shall be rejected.\n\n-- 27 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n32. Preliminary Examination of Proposals – Eligibility and Administrative\nCompliance\n32.1 The Procuring Entity shall examine the legal documentation and other\ninformation submitted by Consultants to verify the eligibility of Consultants in\naccordance with ITC Clause 4.\n32.2 If after the examination of eligibility, the Procuring Entity determines that the\nConsultant is not eligible, it shall reject the proposal.\n32.3 The Procuring Entity shall examine the technical proposals to confirm that all\ndocuments and technical documentation requested in ITC Clause 14 has been\nprovided, and to determine the completeness of each document submitted.\n32.4 The Procuring Entity shall confirm that the following documents and\ninformation have been provided in the technical proposal. If any of these\ndocuments or information is missing, the offer shall be rejected.\n(a) Technical Proposal Submission Sheet, including:\n(i) a brief description of the services offered; and\n(ii) the correct validity date of the proposal\n(b) separately sealed financial proposal;\n(c) written confirmation of authorisation to commit the Consultant; and\n(d) a Tender Security or Tender Securing Declaration, if required.\n32.5 Eligibility and administrative compliance shall be determined on a pass or\nfail basis and a proposal which is not eligible or administratively compliant\nshall be rejected at the preliminary stage of evaluation.\n33. Detailed Evaluation\n33.1 The Procuring Entity shall technically evaluate the proposals on the basis of the\nConsultant’s responsiveness to the Terms of Reference, applying the\nevaluation criteria, sub-criteria, and methodology specified in Section 3. A\nproposal shall be rejected at this stage if it does not respond to important\naspects of the Terms of Reference or if it fails to achieve any minimum technical\nscore indicated in Section 3.\n33.2 The Procuring Entity may, where so indicated in the PDS, conduct interviews\nwith the key staff stated in the PDS. The expected method and date of interview\nshall be as indicated in the PDS. All costs associated with any interviews shall\n\n-- 28 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nbe for the account of the consultant(s) concerned. Consultants shall be\nprovided with adequate notice of any interviews planned.\n33.3 The proposals proceeding to the financial evaluation shall be determined in\naccordance with the methodology and criteria specified in Section 3.\n34. Opening of Financial Proposals\n34.1 After the detailed evaluation is completed, the Procuring Entity shall notify\nthose Consultants whose proposals did not qualify for the financial opening,\nindicating reasons why their proposal was disqualified and that their financial\nproposals will be returned unopened after of at least 10 working days from\ndisplay of the best evaluated consultant notice.\n34.2 The Procuring Entity shall simultaneously notify the Consultant(s) whose\nproposals passed the technical evaluation stage, indicating the date and time\nset for the opening of financial proposal(s). The opening date shall not be\nsooner than fourteen (14) days after the notification date where foreign\ntenderers are included, or seven (7) days where all tenderers are national. The\nnotification will be sent in writing.\n34.3 The financial proposal(s) shall be opened in the presence of the Consultants’\nrepresentatives who choose to attend. The name of the Consultant, the\ntechnical score, and the proposal price(s) shall be read out and recorded when\nthe financial proposal(s) are opened. The Procuring Entity shall prepare minutes\nof the public opening.\n35. Conversion to Single Currency\n35.1 For evaluation and comparison purposes, the Procuring Entity shall convert all\nproposal prices expressed in the amounts in various currencies into a single\ncurrency. The exchange rate shall be the prevailing Central Bank of Eswatini\nexchange rate and shall not precede the tender submission deadline by less\nthan twenty one (21) days. Should this date be a non-working day, the selling\nexchange rate on the date prior to this non-working day shall be used for\ncurrency conversion or as otherwise specified in the PDS.\n36. Margin of Preference\n\n-- 29 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n36.1 Unless otherwise specified in the PDS, a margin of preference shall apply. Where\na Margin of Preference applies, its application and detail shall be specified in\nSection 3, Evaluation Methodology and Criteria.\n37. Financial Comparison of Proposals\n37.1 The Procuring Entity shall financially compare each financial proposal that has\nbeen opened.\n37.2 To financially evaluate a proposal, the Procuring Entity shall only use the criteria\nand methodologies defined in this Clause and in Section 3, Evaluation\nMethodology and Criteria. No other criteria or methodology shall be permitted.\n37.3 In the calculation of the evaluated price of each proposal, the Procuring Entity\nshall include the costs stated in Section 3, Evaluation Methodology and Criteria.\n37.4 To determine the evaluated price, the Procuring Entity shall consider the\nfollowing:\n(a) the proposal price;\n(b) price adjustment for correction of arithmetic errors in accordance with ITC\nSub-Clause 31.4;\n(c) adjustment for nonconformities and omissions in accordance with ITC\nSub-Clause 31.3; and\n(d) adjustments due to the application of a margin of preference, in\naccordance with ITC Clause 36.\n38. Determination of Best Evaluated Proposal\n38.1 The Procuring Entity shall compare all substantially compliant and responsive\nproposals to determine the best evaluated bid/proposal, in accordance with\nSection 3, Evaluation Methodology and Criteria.\n39. Post-qualification of the Consultant\n39.1 If so stated in Section 3, the Procuring Entity shall determine to its satisfaction\nwhether the Consultant that is selected as having submitted the best evaluated\nproposal is qualified to perform the Contract satisfactorily.\n39.2 The determination shall be based upon an examination of the documentary\nevidence of the Consultant’s qualifications submitted by the Consultant,\npursuant to ITC Clause 19, to clarifications in accordance with ITC Clause 29 and\n\n-- 30 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nthe qualification criteria indicated in Section 3, Evaluation Methodology and\nCriteria. Factors not included in Section 3 shall not be used in the evaluation of\nthe Consultant’s qualifications.\n39.3 An affirmative determination shall be a prerequisite for award of the Contract\nto the Consultant. A negative determination shall result in disqualification of\nthe proposal, in which event the Procuring Entity shall proceed to the next best\nevaluated proposal to make a similar determination of that Consultant’s\ncapabilities to perform satisfactorily.\n39.4 If pre-qualification has been conducted, no post-qualification will be conducted\nbut pre-qualification information shall be verified.\n40. Negotiations\n40.1 Negotiations may be held with the best evaluated Consultant following the\nevaluation of proposals.\n40.2 The cost of any negotiations or technical discussions shall be borne by the\nrespective parties themselves.\nF. Award of Contract\n41. Award Procedure\n41.1 The Procuring Entity shall issue a Notice of Intention to Award within ten (10)\nworking days after a decision of the relevant approvals authority to award a\ncontract, to all Consultants who participated and the Agency for publication on\nits website.\n41.2 A Procuring Entity shall not award a contract to the best evaluated consultant\nuntil the lapse of ten (10) working days after the date of issuance of the notice\nof intention to award.\n41.3 The Procuring Entity shall award the Contract to the Consultant whose offer\nhas been determined to be the best evaluated proposal, provided that the\nConsultant is determined to be qualified to perform the Contract satisfactorily\nand subject to satisfactory negotiations.\n42. Procuring Entity’s Right to Accept or Reject Any or All Proposals\n42.1 The Procuring Entity reserves the right to accept or reject any proposal, and to\nannul the procurement process and reject all proposals at any time prior to\n\n-- 31 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\ncontract signature and issue by the Procuring Entity, without thereby incurring\nany liability to Consultants, subject to adherence to Regulation 26 and 27 of the\nPublic Procurement Regulations of 2020.\n43. Signing and effectiveness of the Contract\n43.1 On expiry of the ten (10) working days after the date of issuance of the Letter\nof Appointment/ Letter of award, the Procuring Entity shall sign a contract with\nthe successful Consultant.\n43.2 Failure by the successful Consultant to sign the contract shall constitute\nsufficient ground for annulment of the contract award.\n43.3 Effectiveness of the Contract shall be subject to any conditions specified in the\nContract.\n44. Debriefing\n44.1 Where a Consultant requests information on the reasons for their success or\nfailure of their proposal, after a Notice of Intention to Award has been issued,\nthe Procuring Entity shall give the Consultant a written debrief.\n45. Procurement Related Complaints and Administrative Review\n45.1 The procedures for making a Procurement-related Complaint are as specified\nin the PDS.\n46. Abnormal Low and Abnormally High Prices\n46.1 Abnormally Low Prices\n46.1.1 An Abnormally Low Price is one where the financial price, in combination with\nother constituent elements of the proposal, appears unreasonably low to the\nextent that the price raises material concerns with the Procuring Entity as to\nthe capability of the Consulting firm to perform the Contract for the offered\nprice.\n46.1.2 In the event of identification of a potentially Abnormally Low Price by the\nevaluation committee, the Procuring Entity shall seek written clarification\nfrom the firm, including a detailed price analyses of its price in relation to the\nsubject matter of the contract, scope, delivery schedule, allocation of risks and\nresponsibilities and any other requirements of the RFP document.\n\n-- 32 of 98 --\n\nPart 1: Section 1 Instructions to Consultants\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n46.1.2 After evaluation of the price analyses, if the Procuring Entity determines that\nthe firm has failed to demonstrate its capability to perform the contract for\nthe offered price, the Procuring Entity shall reject the firm\'s proposal.\n46.2 Abnormally High Prices\n46.2.1 An abnormally high price is one where the proposal price, in combination with\nother constituent elements of the proposal, appears unreasonably too high\nto the extent that the Procuring Entity is concerned that it (the Procuring\nEntity) may not be getting value for money or it may be paying too high a price\nfor the contract compared with market prices or that genuine competition\nbetween Consultants is compromised.\n46.2.2 In case of an abnormally high tender price, the Procuring Entity shall make a\nsurvey of the market prices, check if the estimated cost of the contract is\ncorrect, and review the RFP to check if the Terms of Reference, scope of work\nand conditions of contract are contributory to the abnormally high proposals.\nThe Procuring Entity may also seek written clarification from the Consultants\non the reason or the high proposal price. The Procuring Entity shall proceed\nas follows:\ni) If the proposal price is abnormally high based on wrong estimated cost of\nthe contract, the Procuring Entity may accept or not accept the proposal\ndepending on the Procuring Entity\'s budget considerations.\nii) If Terms of Reference, scope of work and/or conditions of contract are\ncontributory to the abnormally high proposal prices, the Procuring Entity\nshall reject all proposals and may re-invite for proposals for the contract\nbased on revised estimates, Terms of Reference, scope of work and\nconditions of contract.\n46.2.3 If the Procuring Entity determines that the Proposal Price is abnormally too\nhigh because genuine competition between Consultants is compromised\n(often due to collusion, corruption or other manipulations), the Procuring\nEntity shall reject all Proposals and shall institute or cause competent\nGovernment Agencies to institute an investigation on the cause of the\ncompromise and inform the Agency, before re-inviting for proposals.\n\n-- 33 of 98 --\n\nPart 2: Section 2. Proposal Data Sheet\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 2: Proposal Data Sheet\nInstructions to\nConsultants\nReference\nData relevant to the ITC\nA. General\nITC 1.1 The Procuring Entity is: Public Service Pensions Fund (PSPF)\nITC 1.3 Subject: The subject of the procurement is: Supply, Implementation,\nSupport of an Electronic of Document Management System (EDMS)\nITC 1.3 Reference: The Procurement Reference Number is: PSPF/RFP/03/2026\nITC 4.2 Joint Ventures: The individuals or firms in a joint venture, consortium or\nassociation shall be jointly and severally liable.\nITC 5.4 Downstream work: The Procuring Entity envisages the need for continuity\nfor downstream work.\nB. Request for Proposals Document\nITC 7 Clarification: For clarification purposes only the Procuring Entity’s address\nis:\nEmail: tenders@pspf.co.sz cc prucurement@pspf.co.sz\nThe Procuring Entity will respond to any request for clarification provided\nthat such request is received no later than 3 June 2026\nC. Preparation of Proposals\nITC 11.1 Submission Method: The proposal submission method shall be: Physical\nor through Email\nITC 11.2 Pre-Proposal meeting: A Pre-Proposal meeting shall not be held.\nDate: .....N/A.......................... Time : ..................................\nAddress for Pre-Proposal meeting: ...........n/a ..........\nThe contact details of the Procuring Entity’s official(s) are:\nName and position: ..................................\nPhysical Address: ..................................\n\n-- 34 of 98 --\n\nPart 2: Section 2. Proposal Data Sheet\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nInstructions to\nConsultants\nReference\nData relevant to the ITC\nTelephone: ..................................\nE mail: ..................................\nITC 12.1 Joint ventures: Short-listed Consultants shall/shall not be permitted to\nassociate with individual Consultants or other Consultants or entities in a\njoint venture.\nITC 12.2 Prior to granting approval to enter into a joint venture, the Procuring Entity\nshall/shall not conduct an assessment of Consultants not invited for this\nassignment.\nITC 13.1 Estimated Man Months: The estimated number of professional staff-\nmonths required for the assignment is: .................................. man months.\nor\nBudget for the Assignment: The allocated budget for the Assignment\nis..................................\nITC 14.1(m) Additional information in Technical Proposal: Additional information\nrequired in the Technical Proposal includes: ..................................\nITC 15.1 (f) Additional information in Financial Proposal: Additional information\nrequired in the Financial Proposal includes: ..................................\nITC 15.3 Price Breakdown: The Financial Proposal .................................. be broken\ndown into the price for each Activity.\nITC 15.4 Taxes: The Financial Proposal .................................. indicate taxes etc as a\nseparate amount.\nITC 16.1 Prices: The prices quoted by the Consultant shall be: ..................................\nITC 17.1 (a) Currency: For Services originating in Eswatini the currency of the proposal\nshall be: ..................................\nITC 17.1 (b) Currency: For Services originating from outside of Eswatini the currency of\nthe proposal shall be: South African Rand (ZAR)\nITC 20.1 Validity: Proposals must remain valid until 10 September 2026\nITC 21.1 Tender Securing Declaration: A Tender Securing Declaration shall be\nrequired in place of Tender Security.\n\n-- 35 of 98 --\n\nPart 2: Section 2. Proposal Data Sheet\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nInstructions to\nConsultants\nReference\nData relevant to the ITC\nITC 21.2 Validity of Tender Securing Declaration: The Tender Security or Tender\nSecuring Declaration shall be valid until: 30 September 2026\nITC 22.1 Number of Copies: In addition to the original of the technical and financial\nproposal, the number of copies of each required is: 2 hard copies\nIf submitting by Email the requirement for copies shall be ignored\nITC 22.2 Form of Authorisation: Power of Attorney or a Notarised Power of Attorney\nif signed outside Eswatini.\nD. Submission and Opening of Proposals\nITC 24.1 Proposal Submission: For proposal submission purposes only, the\nProcuring Entity’s address is:\nPhysical Address: PSPF Reception, Ground Floor, Ingcamu\nBuilding, Mhlambanyatsi Road, Mbabane\nFor Email Submission: tenders should be sent to tenders@pspf.co.sz . Only\npdf format shall be accepted. Technical and Financial proposal should be in\nseparate folders.\nEach should be password-locked. After submission deadline tenderer\nshould submit passwords ONLY for the technical proposal\nThe deadline for proposal submission is: 1200hrs, Wednesday, 10 June\n2026\nITC 27.1 Proposal Opening: The proposal opening for the technical proposal shall\ntake place at:\nPhysical Address: 1ST Floor Boardroom, Ingcamu Building, Mbabane\nDate: 10 June 2026 Time (local time): 1205hrs\nITC 33.2 Interviews: Interviews shall not be held.\n\n-- 36 of 98 --\n\nPart 2: Section 2. Proposal Data Sheet\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nInstructions to\nConsultants\nReference\nData relevant to the ITC\nKey Staff/staff to be interviewed: ..................................\nAnticipated method/mode of Interviews: ..................................\nAnticipated date of Interviews: ..................................\nE. Evaluation of Proposals\nITC 35 Exchange Rate: The currency that shall be used for financial comparison\npurposes to convert all proposal prices expressed in various currencies into\na single currency is: South African Rand (ZAR)\nThe source of exchange rate shall be: Central Bank of Eswatini.\nThe date for the exchange rate shall be: Submission Deadline\nITC 36.1 Margin of Preference: A margin of preference shall apply.\nIf a margin of preference applies, the application methodology and the level\nof margin shall be as stated in Section 3, Evaluation Methodology and\nCriteria.\nITC 45.1 The procedures for making a Procurement-related Complaint are detailed\nin the ESPPRA website https://esppra.co.sz\nIf a Consultant wishes to make a Procurement-related Complaint, the\nConsultant shall submit its complaint following these procedures, in\nwriting (by the quickest means available, that is by email), to:\nTitle/position: Chief Executive Officer\nProcuring Entity: Public Service Pensions Fund (PSPF)\nEmail address: masotja@pspf.co.sz\n➢ The letter of complaint should reach the CEO with 10 working\ndays of the publication of the Intention to Award (ITA). The CEO\nshall then institute an investigation and issue a decision within 10\nworking days from the of receipt of complaint.\nEscalation of Complaint to the ESPPRA\n➢ Should a tenderer not be satisfied with outcome from the Procuring\nEntity. The Tenderer may, within 10 working days of receiving the\nPE’s decision, proceed to apply for an administrative review with the\nESPPRA\n\n-- 37 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 3. Evaluation Methodology and Criteria\nA Evaluation Methodology\n1. Methodology Used\nThe evaluation methodology to be used for the evaluation of proposals received shall\nbe\nQuality and Cost Based Selection (QCBS): The procuring entity shall select the quality and\ncost-based selection method as the preferred method to be used in evaluating proposals.\nThis implies that the proposal is judged on its quality and pricing (quality-price oriented)\n2. Summary of Methodology\nThe evaluation shall be conducted in three sequential stages –\n(a) a preliminary examination to determine the eligibility of\nconsultants and the administrative compliance of bids received;\n(b) a detailed evaluation to determine the commercial and technical\nresponsiveness of the eligible and compliant proposals; and\n(c) a financial comparison to compare costs of the eligible, compliant,\nresponsive proposals received and determine the best evaluated\nbid.\nFailure of a proposal at any stage of the evaluation shall prevent further\nconsideration at the next stage of evaluation.\nB Preliminary Examination Criteria\n3. Eligibility Criteria\n3.1 The eligibility requirements shall be determined for: -\n(a) Eligible Consultants in accordance with ITC Clause 4 and Section 40 of\nthe Public Procurement Act, 2011; and\n3.2 The documentation required to provide evidence of eligibility shall be: -\n\n-- 38 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nEligibility Requirement Documentary Evidence to be\nProvided by the Consultant\n(a) The Consultant has legal\ncapacity to enter into the\ncontract\n(i) Certificate of Incorporation or\nRegistration\n(ii) Trading License for the\ncurrent year\nAny other sufficient evidence\n(b) The Consultant is not insolvent,\nin receivership, bankrupt or\nbeing wound up, its affairs are\nnot being administered by a\ncourt or a judicial officer, its\nbusiness activities have not\nbeen suspended, and it is not\nthe subject of legal proceedings\nfor any of the foregoing\nA written declaration signed by the\nauthorised representative of the\nconsultant\nOr\nAny other sufficient evidence.\n(c) The Consultant has fulfilled its\nobligations to pay taxes\nTax Compliance Certificate issued\nby Tax Regulator\n(d) The Consultant has fulfilled its\nobligations to social security\ncontributions\nEswatini National Provident Fund\nCompliance Certificate[for Swati\nfirms]\nSocial Security Compliance\nCertificate or equivalent [for foreign\nfirms]\n(e) The Consultant adheres to basic\nlabour legislation\nLabour Compliance Certificate [for\nSwati firms only] or any equivalent\ndocument of the issuing country\n(f) The Consultant does not have a\nconflict of interest in relation to\nthe procurement requirement\nA written declaration signed by the\nauthorised representative of the\nconsultant\n(g) The Consultant, or any of its\ndirectors or officers, have not\nbeen convicted of any criminal\noffence relating to professional\nconduct or the making of false\nA written declaration signed by the\nauthorised representative of the\nconsultant\nPolice Clearances for directors or\nofficers\n\n-- 39 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nstatements or\nmisrepresentations as to its\nqualifications to enter into a\nprocurement contract within a\nperiod of five years preceding\nthe commencement of\nprocurement proceedings\nA Certificate or Letter of Good\nConduct Issued by a Competent\nAuthority in the Consultant’s\nCountry [for foreign firms]\n(f) The Consultant is not subject to\nsuspension in accordance with\nsection 55 [of the Public\nProcurement Act, 2011]1, and\nnone of its directors or officers\nhave been involved in a\ntenderer or supplier currently\nsubject to suspension\nA written declaration signed by the\nauthorised representative of the\nconsultant\n1 Refers to suspension by the Eswatini Public Procurement Regulatory Agency\n\n-- 40 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n3.3 A Power of Attorney signed outside Eswatini shall be notarized authorising\nsignature of the bid on behalf of the Consultant.\n3.4 For a Joint Venture, the documentation in Section 3.2 shall be required for\neach member of the Joint Venture and the following additional documentation shall\nbe required:\n(a) a certified copy of the Joint Venture Agreement or letter of intent to\nenter into such an agreement, which is legally binding on all partners,\nshowing that:\n(i) all partners shall be jointly and severally liable for the\nexecution of the Contract in accordance with the Contract\nterms;\n(ii) one of the partners will be nominated as being in charge, and\nreceive instructions for and on behalf of any and all partners of\nthe joint venture; and\n(iii) the execution of the entire Contract, including payment, shall\nbe done exclusively with the partner in charge.\n(b) a Power of Attorney from each member of the JV nominating a\nRepresentative in the JV and a Power of Attorney from the JV\nnominating a representative who shall have the authority to conduct\nall business for and on behalf of any and all the parties of the JV during\nthe bidding process and, in the event the JV is awarded the Contract,\nduring contract execution.\n4. Administrative Compliance Criteria\nThe evaluation of Administrative Compliance shall be conducted in accordance with\nITB Sub-Clauses 32.3 and 32.4.\n\n-- 41 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n\n-- 42 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nC Detailed Evaluation Criteria\n5. Technical Criteria\n5.1 Technical responsiveness shall be evaluated in accordance with ITB Clause\n33.\n5.2 The Terms of Reference in the Statement of Requirements details the minimum\ntechnical requirements expected from the consultant. The Criteria, sub-criteria,\nand point system for the evaluation of the Technical Proposals shall be as follows:\nCriteria\nWeight\n(%) Detailed Breakdown\nTechnical Compliance 40%\nFunctional fit (20%), architecture (8%),\nintegration (6%), security (6%)\nExperience & References 25%\nSimilar projects (12%), references (7%),\nexperience (6%)\nSupport, Maintenance &\nTraining 20%\nSLA (7%), training (7%), support model (6%)\nSystem Demonstration &\nTesting 15%\nDemo (5%), usability (3%), performance (3%),\nsecurity (2%), reporting (2%)\nTotal Technical Score 100%\nThe minimum technical score required to pass the technical evaluation is 70 points.\nD Financial Comparison Criteria\n6. Financial Proposals for QCBS, FBS, LCS\nFollowing the ranking of the Technical Proposals, and after internal approvals, the Procuring\nEntity shall simultaneously notify in writing those Consultants whose Proposals were\nconsidered responsive to the RFP and TOR, and that have achieved the minimum qualifying\ntechnical score, advising them the following: (i) their Proposal was responsive to the RFP\nand TOR and met the minimum qualifying technical score; (ii) provide information relating to\nthe Consultant\'s overall technical score, as well as scores obtained for each criterion and\nsub-criterion;(iii) their Financial Proposal will be opened at the public opening of Financial\n\n-- 43 of 98 --\n\nPart 2: Section 3. Evaluation Methodology and Criteria\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nProposals; and (iv) notify them of the date, time and location of the public opening and invite\nthem for the opening of the Financial Proposals.\n8. Combined Quality and Cost Evaluation\na. Quality and Cost Based Selection (QCBS) Method\n8.1 In the case of Quality and Cost Based Selection (QCBS), the total\nscore is calculated by weighting the technical and financial scores\nand adding them as per the formula and instructions below. The\nConsultant that achieves the highest combined technical and\nfinancial score will be notified and invited for negotiations.\nThe lowest evaluated Financial Proposal (Fm) is given the maximum financial\nscore (Sf) of 100.\nThe formula for determining the financial scores (Sf) of all other Proposals is\ncalculated as following:\nSf = 100 x Fm/ F, in which “Sf” is the financial score, “Fm” is the lowest price,\nand “F” the price of the proposal under consideration.\nThe weights given to the Technical (T) and Financial (P) Proposals are:\nT = 70, and\nP = ____30\nProposals are ranked according to their combined technical (St) and financial (Sf)\nscores using the weights (T = the weight given to the Technical Proposal; P =\nthe weight given to the Financial Proposal; T + P = 1) as following:\nS = St x T% + Sf x P%.\n\n-- 44 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 4. Proposal Forms\nTable of Contents\n4.1 Technical Proposal – Standard Forms\n4.1.1 Technical Proposal Submission Sheet.\n4.1.2 Code of ethical conduct in business for consultants and providers\n4.1.3 Consultant’s References.\n4.1.4 Comments and Suggestions on the Terms of Reference.\n4.1.5 Description of the Methodology for performing the Assignment.\n4.1.6 Team Composition and Task Assignments.\n4.1.7 Format of Curriculum Vitae for Proposed Professional Staff.\n4.1.8 Confirmation of availability of professional staff\n4.1.9 Estimated Time Schedule for Professional Staff.\n4.1.10 Activity (Work) Schedule.\n4.1.11 Tender Securing Declaration\n4.1.12 Tender Security\n4.1.13 Declaration of Eligibility\n4.2 Financial Proposal - Standard Forms\n4.2.1 Financial Proposal Submission Sheet.\n4.2.2 Summary of Proposal Price (Breakdown of Lump Sum).\n4.2.3 Breakdown of Fees.\n4.2.4 Breakdown of Reimbursables.\n4.2.5 Breakdown of Miscellaneous Expenses.\n\n-- 45 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[This Proposal Submission Sheet should be on the letterhead of the Consultant and should be\nsigned by a person with the proper authority to sign documents that are binding on the\nConsultant. It should be included by the Consultant in its technical proposal]\n4.1.1 Technical Proposal Submission Sheet\nDate: [insert date (as day, month and year) of proposal submission]\nProcurement Reference No: [insert Procurement Reference number]\nTo: [insert complete name of Procuring Entity]\nWe, the undersigned, declare that:\n(a) We have examined and have no reservations to the Request for Proposals\nDocument, including Addenda No.: [insert the number and issuing date of each\nAddenda];\n(b) We offer to provide the services in conformity with the Request for Proposals\nDocument for the [insert a brief description of the Services];\n(c) We hereby submit our proposal which includes this technical proposal, and a\nfinancial proposal sealed under a separate envelope;\n(d) Our proposal shall be valid until the date specified in ITC Clause 20.1 and it shall\nremain binding upon us and may be accepted at any time before and including that\ndate;\n(e) We, including any subcontractors or consultants for any part of the contract\nresulting from this procurement process, are eligible to participate in public\nprocurement in accordance with ITC Clause 4.1;\n(f) We, including any associates, Joint Venture partners or Sub-contractors for any part\nof the contract, have nationals from eligible countries [insert the nationality of the\nConsultant, including that of all parties that comprise the Consultant, if the Consultant is\na Joint Venture, consortium or association, and the nationality of each subcontractor];\n(g) We have signed and undertake to abide by the Code of Ethical Conduct for\nConsultants attached during the procurement process and the execution of any\nresulting contract;\n(h) We are not participating, as Consultants, in more than one proposal in this\nprocurement process;\n(i) We, including any subcontractors or consultants, do not have any conflict of interest\nand have not participated in the preparation of the original project for the Procuring\nEntity;\n\n-- 46 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n(j) We, our affiliates or subsidiaries—including any subcontractors for any part of the\ncontract—have not been suspended by ESPPRA from participating in public\nprocurement;\n(k) Our Proposal is binding upon us, subject to modifications agreed during any contract\nnegotiations, and we undertake to negotiate on the basis of the staff proposed in\nour Proposal;\n(l) We understand that this Proposal, shall not be binding on the Entity until a formal\ncontract is prepared and executed;\n(m) We understand that you are not bound to accept the lowest proposal or any other\nproposal that you may receive;\nSigned: [signature of person whose name and capacity are shown below]\nName: [insert complete name of person signing the Proposal]\nIn the capacity of [insert legal capacity of person signing the proposal]\nDuly authorised to sign the proposal for and on behalf of: [insert complete name of\nConsultant]\nDated on ____________ day of __________________, _______ [insert date of\nsigning]\n\n-- 47 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.1.2 CODE OF ETHICAL CONDUCT IN BUSINESS FOR CONSULTANTS\n1. Ethical Principles\nConsultants and providers shall at all times-\n(a) maintain integrity and independence in their professional judgement and conduct;\n(b) comply with both the letter and the spirit of-\ni. the laws of Eswatini; and\nii. any contract awarded.\n(c) avoid associations with businesses and organisations which are in conflict with\nthis code.\n2. Standards\nConsultants and providers shall-\n(a) strive to provide works, services and supplies of high quality and accept full\nresponsibility for all works, services or supplies provided;\n(b) comply with the professional standards of their industry or of any professional\nbody of which they are members.\n3. Conflict of Interest\nConsultants and providers shall not accept contracts which would constitute a\nconflict of interest with, any prior or current contract with any Procuring Entity.\nConsultants and providers shall disclose to all concerned parties those conflicts of\ninterest that cannot reasonably be avoided or escaped.\n4. Confidentiality and Accuracy of Information\n(1) Information given by consultants and providers in the course of procurement\nprocesses or the performance of contracts shall be true, fair and not designed\nto mislead.\n(2) Providers shall respect the confidentiality of information received in the course of\nperformance of a contract and shall not use such information for personal gain.\n5. Gifts and Hospitality\nConsultants and providers shall not offer gifts or hospitality directly or indirectly, to\nstaff of a Procuring Entity that might be viewed by others as having an influence on\na government procurement decision.\n6. Inducements\n(1) Consultants and providers shall not offer or give anything of value to influence the\naction of a public official in the procurement process or in contract execution.\n(2) Consultants and providers shall not ask a public official to do anything which is\ninconsistent with the Act, Regulations, Guidelines or the Code of Ethical Conduct\nin Business.\n\n-- 48 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n7. Fraudulent Practices\nConsultants and providers shall not-\n(a) collude with other businesses and organisations with the intention of depriving\na Procuring Entity of the benefits of free and open competition;\n(b) enter into business arrangements that might prevent the effective operation of\nfair competition;\n(c) engage in deceptive financial practices, such as bribery, double billing or other\nimproper financial practices;\n(d) misrepresent facts in order to influence a procurement process or the execution\nof a contract to the detriment of the Procuring Entity; or utter false documents;\n(e) unlawfully obtain information relating to a procurement process in order to\ninfluence the process or execution of a contract to the detriment of the PE;\n(f) withholding information from the PE during contract execution to the detriment\nof the PE.\nI ................................................ agree to comply with the above code of ethical conduct in\nbusiness.\n--------------------------------------- -------------------------------\n----------------\nAUTHORISED SIGNATORY NAME OF CONSULTANT\n\n-- 49 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal]\n4.1.3 Consultant’s References\nRelevant services carried out in the last ..................... years (Insert number of years\nrequired) that best illustrate experience.\nUsing the format below, provide information on each assignment for which the\nConsultant, either individually as a corporate entity or as one of the major companies\nwithin an association, was legally contracted.\nConsultant’s Name:\nAssignment name: Country:\nLocation within country: Professional Staff provided by\nconsultant (profiles):\nName of client: No of staff:\nAddress: No of Staff-Months; Duration of\nassignment:\nStart date (Month/Year): Completion date (Month/Year): Approx. Value of services (in\nCurrency SZL):\nName of Associated Consultants, if any: No of Months of Professional\nStaff provided by Associated\nConsultants:\nName of senior staff (Project Director/Coordinator, Team Leader) involved, and functions\nperformed:\nNarrative description of Project:\n\n-- 50 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nDescription of actual services provided by your Staff:\n\n-- 51 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal. If none, include form and state “None”]\n4.1.4 Comments and Suggestions on the Terms of Reference\n[Comments and suggestions on the Terms of Reference that could improve the\nquality/effectiveness of the assignment; and on requirements for counterpart staff and facilities,\nwhich are provided by the Client, including: administrative support, office space, local\ntransportation, equipment, data, etc.]\nA - On the Terms of Reference\n{Improvements to the Terms of Reference, if any}\nB - On Counterpart Staff and Facilities\n{Comments on counterpart staff and facilities to be provided by the Client. For example,\nadministrative support, office space, local transportation, equipment, data, background\nreports, etc., if any}\n\n-- 52 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included\nby the Consultant in its proposal]\n4.1.5 Description of the Methodology for performing the\nAssignment\nA description of the approach, methodology and work plan for performing the\nassignment, including a detailed description of the proposed methodology and staffing\nfor training, if the Terms of Reference specify training as a specific component of the\nassignment.\n{Suggested structure of your Technical Proposal}:\na) Technical Approach and Methodology\nb) Work Plan\nc) Organization and Staffing}\na) Technical Approach and Methodology.{Please explain your understanding of the\nobjectives of the assignment as outlined in the Terms of Reference (TORs), the\ntechnical approach, and the methodology you would adopt for implementing the\ntasks to deliver the expected output(s), and the degree of detail of such output.\nPlease do not repeat/copy the TORs in here.}\nb) Work Plan.{Please outline the plan for the implementation of the main\nactivities/tasks of the assignment, their content and duration, phasing and\ninterrelations, milestones (including interim approvals by the Client), and tentative\ndelivery dates of the reports. The proposed work plan should be consistent with\nthe technical approach and methodology, showing your understanding of the TOR\nand ability to translate them into a feasible working plan. A list of the final\ndocuments (including reports) to be delivered as final output(s) should be included\nhere. The work plan should be consistent with the Work Schedule Form.}\nc) Organization and Staffing.{Please describe the structure and composition of your\nteam, including the list of the Key Experts, Non-Key Experts and relevant technical\nand administrative support staff.}\n\n-- 53 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n\n-- 54 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal]\n4.1.6 Team Composition and Task Assignments\n1. Technical/Managerial Staff\nName Position Task(s)\n2. Support Staff\nName Position Task(s)\n\n-- 55 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n\n-- 56 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal]\n4.1.7 Format of Curriculum Vitae for Proposed Professional\nStaff\nCURRICULUM VITAE (CV)\nPosition Title and No. {e.g., A-1, TEAM LEADER}\nName of Expert: {Insert full name}\nDate of Birth: {day/month/year}\nCountry of Citizenship/Residence\nEducation: {List college/university or other specialized education, giving names of\neducational institutions, dates attended, degree(s)/diploma(s) obtained}\n___________________________________________________________\n_____________\n___________________________________________________________\n_____________\nEmployment record relevant to the assignment: {Starting with present position, list in\nreverse order. Please provide dates, name of employing organization, titles of positions\nheld, types of activities performed and location of the assignment, and contact\ninformation of previous clients and employing organization(s) who can be contacted for\nreferences. Past employment that is not relevant to the assignment does not need to\nbe included.}\nPeriod Employing organization and\nyour title/position. Contact\ninformation for references\nCountry Summary of\nactivities performed\nrelevant to the\nAssignment\n[e.g., May\n2000-\npresent]\n[e.g., Ministry of ……,\nadvisor/consultant to…\nFor references:\nTel………….........../e-mail……; Mr.\nA2 , Project manager]\n\n-- 57 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nMembership in Professional Associations and Publications:\n___________________________________________________________\n___________\nLanguage Skills (indicate only languages in which you can work): ______________\n___________________________________________________________\n___________\n\n-- 58 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nAdequacy for the Assignment:\nDetailed Tasks Assigned on\nConsultant’s Team of Experts:\nReference to Prior Work/Assignments\nthat Best Illustrates Capability to Handle\nthe Assigned Tasks\n{List all deliverables/tasks as in TECH- 5\nin which the Expert will be involved)\nExpert’s contact information : (e-mail…………………., phone……………)\nCertification:\nI, the undersigned, certify that to the best of my knowledge and belief, this CV correctly\ndescribes myself, my qualifications, and my experience, and I am available to undertake\nthe assignment in case of an award. I understand that any misstatement or\nmisrepresentation described herein may lead to my disqualification or dismissal by the\nClient, and/or sanctions by the Bank.\n{day/month/year}\n\n-- 59 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nName of Expert Signature\nDate\n{day/month/year}\nName of authorized Signature\nDate\nRepresentative of the Consultant\n(the same who signs the Proposal)\n\n-- 60 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.1.8 Format for confirmation of availability of Key Professional Staff\nSubject of\nprocurement:\nProcurement\nreference number\nConsultant\nList of key professional\nstaff\nCompetencies of key\nprofessional staff\nPercentage of time for\nwhich key staff shall be\navailable\n\n-- 61 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nConfirmation\nI ............................................................................(insert name of consultant) hereby\ncertify that the staff described above shall be available as indicated\nSignature: _______________________\n___\nName: _____________________\n\n-- 62 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal. Consultants may reproduce this format in landscape format if\nmore practical but are responsible for its accurate reproduction.]\n4.1.9 Estimated Time Schedule for Professional Staff\nMonths (in the Form of a Bar Chart)\nName Position Reports\nDue/Activities\n1 2 3 4 5 6 7 8 9 1\n0\n1\n1\n1\n2\nNumber of\nMonths\nSubtotal (1)\nSubtotal (2)\nSubtotal (3)\nSubtotal (4)\nFull-time: Part-time:\nSignature:\n(Authorised Representative)\nFull Name: Title:\nConsultant:\n\n-- 63 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n\n-- 64 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[The information requested is required in the format provided below and should be included by\nthe Consultant in its proposal. Consultants may reproduce this format in landscape format if\nmore practical but are responsible for its accurate reproduction]\n4.1.10 Activity (Work) Schedule\nA. Technical Input\n[1st, 2nd, etc. are months from the start of assignment.]\n1st 2nd 3rd 4th 5th 6th 7th 8th 9th 10th 11th 12th\nActivity (Work)\nB. Completion and Submission of Reports and other Deliverables\nReports Date\n1. Inception Report\n2. Interim Progress Reports\n(a) First Status Report\n(b) Second Status Report\n3. Draft Final Report\n4. Final Report\n\n-- 65 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n5. Other Deliverables\n\n-- 66 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.1.11 Tender Securing Declaration\n[The Consultant shall fill in this Form in accordance with the instructions indicated. If the\nConsultant is a Joint Venture, Consortium or Association the Proposal Securing Declaration\nmust be in the name of the Joint Venture, Consortium or Association that submits the proposal.\nIf the Joint Venture has not been legally constituted at the time of bidding, the Proposal Securing\nDeclaration shall be in the names of all future partners as named in the letter of intent]\nDate: [insert date (as day, month and year) of Proposal Submission]\nProcurement Reference No.: [insert reference number of selection process]\nTo: [insert complete name of Procuring Entity]\nI/We, the undersigned, declare that:\n1. I/We understand that, according to your conditions, proposals must be supported by\na Proposal Securing Declaration.\n2. I/We accept that I/we may be debarred for three years by the Agency from being\neligible for bidding in any contract with the Government of Eswatini, if we are in breach\nof our obligation(s) under the Request for Proposals conditions, because we:\na. have withdrawn our proposal during the period of proposal validity specified\nby us in the Technical Proposal Submission Sheet, except as provided in ITC\nSub-Clause 20.3; or\nb. having been notified of the acceptance of our proposal by the Procuring\nEntity, during the period of proposal validity, fail or refuse to:\n(i) sign the Contract in accordance with ITC Clause 43;\n(ii) furnish the Performance Security, in accordance with the ITC Clause 45;\nor\n(iii) accept the correction of our bid by the Procuring Entity, pursuant to ITC\nsub-Clause 31.4.\n3. I/We understand this Proposal Securing Declaration shall expire on [Insert date as per\nITC Clause 21].\nSigned: [insert signature of person whose name and capacity are shown] In the capacity of\n[insert legal capacity of person signing the Proposal Securing Declaration]\n\n-- 67 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nName: [insert complete name of person signing the Proposal Securing Declaration]\nDuly authorized to sign the proposal for and on behalf of: [insert complete name of\nConsultant]\nDated on ___________ day of __________________, _______ [insert date of\nsigning]\n\n-- 68 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[This Proposal Submission Sheet should be on the letterhead of the Consultant and should be\nsigned by a person with the proper authority to sign documents that are binding on the\nConsultant. It should be included by the Consultant in its financial proposal]\n4.1.12 Tender Security\nTender Security (Bank Guarantee)\n[The Bank shall fill in this Bank Guarantee Form in accordance with the instructions indicated.]\n________________________________\nBeneficiary: ___________________\nDate: ________________\nTENDER GUARANTEE No.: _________________\nWe have been informed that ___________ (hereinafter called \"the Tenderer\") has\nsubmitted to you its Tender dated (hereinafter called \"the Tender\") for the execution of\n__________ under Invitation for Tenders No. __________ (“the IFB”).\nFurthermore, we understand that, according to your conditions, Tenders must be\nsupported by a Tender guarantee.\nAt the request of the Tenderer, we __________ hereby irrevocably undertake to pay you\nany sum or sums not exceeding in total an amount of _________ (_________) upon\nreceipt by us of your first demand in writing accompanied by a written statement stating\nthat the Tenderer is in breach of its obligation(s) under the Tender conditions, because\nthe Tenderer:\n(a) has withdrawn its Tender during the period of Tender validity specified by the\nTenderer in the Form of Tender; or\n(b) having been notified of the acceptance of its Tender by the Procuring Entity during\nthe period of Tender validity, (i) fails or refuses to execute the Contract Form; or (ii)\nfails or refuses to furnish the performance security, if required, in accordance with\nthe Instructions to Tenderers.\nThis guarantee will expire: (a) if the Tenderer is the successful Tenderer, upon our receipt\nof copies of the contract signed by the Tenderer and the performance security issued to\nyou upon the instruction of the Tenderer; or (b) if the Tenderer is not the successful\nTenderer, upon the earlier of (i) our receipt of a copy of your notification to the Tenderer\nof the name of the successful Tenderer; or (ii) twenty-eight days after the expiration of\nthe Tenderer’s Tender.\n\n-- 69 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nConsequently, any demand for payment under this guarantee must be received by us at\nthe office on or before that date.\nThis guarantee is subject to the Uniform Rules for Demand Guarantees, ICC Publication\nNo. 458.\n_____________________________\n[signature(s)]\n\n-- 70 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nTender Security (Tender Bond)\n[The Surety shall fill in this Tender Bond Form in accordance with the instructions indicated.]\nBOND NO. ______________________\nBY THIS BOND ____________ as Principal (hereinafter called “the Principal”), and\n___________________, authorized to transact business in\n____________________, as Surety (hereinafter called “the Surety”), are held and\nfirmly bound unto ________________as Obligee (hereinafter called “the Procuring\nEntity”) in the sum of ___________2 _____________, for the payment of which sum,\nwell and truly to be made, we, the said Principal and Surety, bind ourselves, our\nsuccessors and assigns, jointly and severally, firmly by these presents.\nWHEREAS the Principal has submitted a written Tender to the Procuring Entity dated the\n_____ day of ______, 20__, for the construction of ____________(hereinafter called\nthe “Tender”).\nNOW, THEREFORE, THE CONDITION OF THIS OBLIGATION is such that if the Principal:\n(a) withdraws its Tender during the period of Tender validity specified in the Form of\nTender; or\n(b) having been notified of the acceptance of its Tender by the Procuring Entity during\nthe period of Tender validity; (i) fails or refuses to execute the Contract Form; or (ii)\nfails or refuses to furnish the Performance Security, if required, in accordance with\nthe Instructions to Tenderers.\nthen the Surety undertakes to immediately pay to the Procuring Entity up to the above\namount upon receipt of the Procuring Entity’s first written demand, without the\nProcuring Entity having to substantiate its demand, provided that in its demand the\nProcuring Entity shall state that the demand arises from the occurrence of any of the\nabove events, specifying which event(s) has occurred.\nThe Surety hereby agrees that its obligation will remain in full force and effect up to and\nincluding the date 28 days after the date of expiration of the Tender validity as stated in\n2 The amount of the Bond shall be denominated in the currency of the Procuring Entity’s country or the\nequivalent amount in a freely convertible currency.\n\n-- 71 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nthe Invitation to Tender or extended by the Procuring Entity at any time prior to this date,\nnotice of which extension(s) to the Surety being hereby waived.\nIN TESTIMONY WHEREOF, the Principal and the Surety have caused these presents to be\nexecuted in their respective names this ____ day of ____________ 20__.\nPrincipal: _______________________ Surety:\n_____________________________\nCorporate Seal (where appropriate)\n_______________________________\n_____________________________\n_______\n(Signature) (Signature)\n(Printed name and title) (Printed name and title)\n\n-- 72 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.1.13\nDeclaration of Eligibility\n[The Tenderer must provide a signed declaration on its company letterhead in the following format.\nIf the Proposal is being presented by a joint venture or consortium all members must each sign their\ndeclaration.]\n[>>>Name of Tenderer, Address, and Date>>>]\nRe Tender Reference ……………………………….\nIn accordance with the eligibility requirements of the Invitation to Tender documents we hereby\ndeclare that: -\n\n-- 73 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n(a) We, including any joint venture partners or consortium partners, are a legal entity and have\nthe legal capacity to enter into the contract.\n(b) We are not insolvent, in receivership, bankrupt or being wound up, our affairs are not being\nadministered by a court or a judicial officer, our business activities have not been\nsuspended and we are not the subject of legal proceedings for any of the foregoing.\n(c) We have fulfilled our obligations to pay taxes and social security contributions.\n(d) We declare that we adhere to basic labour legislation.\n(e) We have not, and our directors or officers have not, been convicted of any criminal offence\nrelated to our/their professional conduct or the making of false statements or\nmisrepresentations as to their qualifications to enter into a contract within a period of five\nyears preceding the commencement of the procurement proceedings; and\n(f) I/We declare that we are eligible to participate in the above-mentioned public procurement\ntender as per paragraphs (a) – (e) above.\n(g) We further declare that we are not Politicians and or Public Officers.\n(h) That we do not have a conflict of interest in relation to the procurement requirement as\ndefined in the Instructions to Tenderers.\n(i) I/We are aware that, where it shall be found that any or all of the below mentioned\ndirectors of our Company have provided misleading information in preparing this tender\ndocument, the tender will be cancelled, and contracts awarded shall be terminated\nimmediately.\nName___________________________ (In the capacity of)\n________________________\nAuthorised Representative Signature_________________________ Date\n4.2.1 Financial Proposal Submission Sheet\nDate: [insert date (as day, month and year) of proposal submission]\nProcurement Reference No: [insert Procurement Reference number]\n\n-- 74 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nTo: [insert complete name of Procuring Entity]\nWe, the undersigned, declare that:\n(a) The total price of our Proposal is: [insert the total proposal price in words and figures,\nindicating the various amounts and the respective currencies], inclusive of local taxes;\n(b) The following commissions, gratuities, or fees have been paid or are to be paid with\nrespect to this procurement process or execution of the Contract: [insert complete\nname of each Recipient, its full address, the reason for which each commission or gratuity\nwas paid and the amount and currency of each such commission or gratuity. If none has\nbeen paid or is to be paid, indicate “none”];\nName and address of\nRecipient\nPurpose/ Reason Currency and Amount\nName: ______________________[insert complete name of person signing the\nproposal]\nIn the capacity of _____________________[insert legal capacity of person signing the\nproposal]\nSigned: ________________[signature of person whose name and capacity are shown\nabove]\nDuly authorised to sign the proposal for and on behalf of: ______[insert complete name\nof Consultant]\nDated on __________day of __________________, _______ [insert date of\nsigning]\n\n-- 75 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n[Consultants may reproduce this sheet in landscape format if more practical but are\nresponsible for its accurate reproduction. State currency or currencies of proposal. If three\ncurrencies are not used state “nil” as appropriate. If the PDS requires the proposal price to be\nquoted separately for different Activities, complete this form as a “Summary of Proposal Price”\nfor each activity and complete one overall Summary of prices.]\n4.2.2 Summary of Proposal Price (Breakdown of Lump\nSum)\nCost item Currency Amount(s)\nFees – currency 1\nFees – currency 2\nReimbursables – currency 1\nReimbursables – currency 2\nMiscellaneous Expenses –currency 1\nMiscellaneous Expenses –currency 2\nLocal taxes\nTotal Lump Sum/Cost Estimate –\ncurrency 1\nTotal Lump Sum/Cost Estimate –\ncurrency 2\n\n-- 76 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.2.3 Breakdown of Fees\n[Consultants may reproduce this sheet in landscape format if more practical but are\nresponsible for its accurate reproduction. The Consultant should complete a separate form for\neach currency or add currency columns and show up to three totals. Complete this form for the\ntotal proposal or for each activity as indicated in the ITC]\nState activity name or total proposal:___________________________________________\nName Position Input\nQty\nUnit\n(Days/months\netc.)\nRate Total\nGrand Total\n\n-- 77 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.2.4 Breakdown of Reimbursables\n[Consultants may reproduce this sheet in landscape format if more practical but are\nresponsible for its accurate reproduction. The Consultant should complete a separate form for\neach currency or add currency column and show up to three totals. Complete this form for the\ntotal proposal or for each activity as indicated in the ITC]\nState activity name or total proposal:_______________________________\nCurrency:_________\nDescription of Cost Quantity Unit of\nMeasure\nUnit Price Total Price\nGrand Total\nNotes: Local transportation costs are not to be included if local transportation is being\nmade available by the Procuring Entity. Similarly, the project site, office\nrent/accommodations/clerical assistance costs are not to be included if being\nmade available by the Procuring Entity.\n\n-- 78 of 98 --\n\nPart 1: Section 4 Proposal Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n4.2.5 Breakdown of Miscellaneous Expenses\n[Consultants may reproduce this sheet in landscape format if more practical but are\nresponsible for its accurate reproduction. The Consultant should complete a separate form for\neach currency or add currency column and show up to three totals. Complete this form for the\ntotal proposal or for each activity as indicated in the ITC].\nState activity name or total proposal:_____________________ Currency: ______\nDescription of Cost Quantity Unit of\nMeasure\nUnit Price Total Price\nGrand Total\n\n-- 79 of 98 --\n\nPart 1: Section 5 Eligible Countries\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 5. Eligible Countries\nProcurement Reference Number:\nAll countries are eligible except countries subject to the following provisions.\nA country shall not be eligible if:\n(a) as a matter of law or official regulation, the Government of Eswatini prohibits\ncommercial relations with that country, provided that the Government of\nEswatini is satisfied that such exclusion does not preclude effective\ncompetition for the provision of services required; or\n(b) by an act of compliance with a decision of the United Nations Security\nCouncil taken under Chapter VII of the Charter of the United Nations, the\nGovernment of Eswatini prohibits the provision of Services from that\ncountry or any payments to persons or entities in that country.\n\n-- 80 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nPART 2 - Statement of Requirements\nSection 6. Statement of Requirements\nTerms of Reference\n1. Introduction\nThe Public Service Pension Fund (PSPF) invites qualified vendors to submit\nproposals for the supply, implementation, and support of an Electronic\nDocument Management System (EDMS) to improve document handling,\nstorage, retrieval, security, and workflow automation.\n2. Objectives\n• Digitize paper-based records\n• Migrate records and workflows from the existing EDMS\n• Improve document accessibility and retrieval\n• Enhance security and compliance\n• Enable workflow automation and approvals\n• Ensure disaster recovery and backup\n• Integrate EDMS with internal PSPF systems\n3. Scope of Work\nSystem Supply & Installation\ni. Provide EDMS software (cloud-based)\nii. Install and configure the system\n3.2 Document Digitization\ni. Scanning and indexing of existing records\nii. OCR (Optical Character Recognition) for searchable text\niii. Migration of records and workflows from current EDMS\n\n-- 81 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n3.3 Workflow Automation\ni. Configure document approval workflows\nii. User role management\niii. Automated real-time notifications\n3.4 Integration\ni. Integrate with existing systems (Sage ERP, Pension Administration\nSystem, HRIS, Email)\n3.5 Training\ni. Provide user and administrator training\n3.6 Support & Maintenance\ni. Provide technical support\nii. System updates and upgrades\niii. Provide user and technical support manuals\n3.7 System Testing & Acceptance\ni. Provide a test environment for system validation\nii. Support User Acceptance Testing (UAT)\niii. Assist with test scripts and execution\niv. Address defects identified during testing\nv. Final system acceptance will be subject to successful completion of\ntesting against agreed requirements\n4. Functional Requirements\nThe EDMS should include:\n\n-- 82 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\ni. Document capture, classification, and indexing\nii. Advanced search and retrieval capabilities\niii. Version control and document history\niv. Role-based access control (RBAC)\nv. Audit trails for all user activities\nvi. Workflow automation (approvals, escalations, duplicate checks, sub-\nworkflows, batching)\nvii. Retention and disposal scheduling\nviii. Secure mobile and remote access\nix. Email integration (alerts and notifications)\nx. Reporting capabilities\n5. Compliance and Governance\ni. Compliance with the Eswatini Data Protection Act\nii. Retention schedules with automatic deletion\niii. Permanent audit logs of access and modifications\n6. Technical Requirements\ni. Web-based system (preferred)\nii. Cloud deployment\niii. Compatibility with existing IT infrastructure\niv. Active Directory integration\nv. Relational database support (SQL or similar)\nvi. Backup and disaster recovery capabilities\n\n-- 83 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nvii. Security (encryption at rest and in transit, multi-factor authentication)\n7. Vendor Requirements\nVendors must:\ni. Have at least 10 years of EDMS experience\nii. Provide references from similar projects\niii. Demonstrate financial stability\niv. Provide certified and experienced technical staff\n8. Proposal Submission Requirements\nThis tender shall follow a Two-Envelope System. Seperate technical and\nfinancial proposals\nTechnical Proposal\nMust include:\ni. Company profile\nii. Technical proposal\niii. Project plan\niv. Compliance certificates\nv. Team CVs\nvi. References\nImportant: No information on pricing is allowed on the technical.\nFinancial Proposal\nMust include:\n• Detailed pricing\n• Cost breakdown (software, implementation, support, etc.\n\n-- 84 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n9. Evaluation Criteria and Methodology\nThe selection method shall be Quality and Cost-Based Selection (QCBS) in\naccordance with the Procurement Regulations, 2020.\nTechnical Evaluation\nCriteria\nWeight\n(%) Detailed Breakdown\nTechnical Compliance 40%\nFunctional fit (20%), architecture (8%),\nintegration (6%), security (6%)\nExperience & References 25%\nSimilar projects (12%), references (7%),\nexperience (6%)\nSupport, Maintenance &\nTraining 20%\nSLA (7%), training (7%), support model (6%)\nSystem Demonstration &\nTesting 15%\nDemo (5%), usability (3%), performance (3%),\nsecurity (2%), reporting (2%)\nTotal Technical Score 100%\nTechnical Pass Mark\ni. Vendors must achieve a minimum of 70% of the Technical Score (i.e.,\n70 out of 100 points)\nii. Only bidders who meet or exceed this threshold will proceed to\nfinancial evaluation\nFinancial Evaluation\nThe Financial Score will be calculated using the following QCBS formula:\nFinancial score = Fmin ÷ Fbid\nWhere:\n\n-- 85 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\n• Fmin = Lowest evaluated financial proposal\n• Fbid = Financial proposal of the bidder being evaluated\nThe weighted financial score:\nWeighted Financial Score = 𝐹𝑠 × 20%\nFinal Combined Score\nFinal Score = (Tech x 0.7) + ( Fin x 0.3)\n• The highest-ranked bidder based on the combined score will be\nrecommended for award\n10. System Demonstration & Testing\nPurpose\nValidate system functionality, usability, performance, and compliance.\nVendor Requirements\ni. Live system demo\nii. Provide sandbox/test system\niii. Perform workflows:\n➢ Capture\n➢ Retrieval\n➢ Approval\n➢ Audit trails\niv. Show integration, security, reporting\nEvaluation Focus\ni. Functional completeness\nii. Usability\niii. Performance\n\n-- 86 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\niv. Workflow accuracy\nv. Security compliance\nvi. Scalability\nScoring\ni. Based on predefined scripts\nii. Failure on critical requirements may lead to disqualification\n11.Required Project Team Qualifications\nVendors must propose a qualified project team with the following minimum\nroles and competencies:\nProject Manager\n• Degree in Information Technology, Computer Science, Project\nManagement, or related field.\n• Minimum 5 years’ experience managing ICT/EDMS projects.\n• Project management certification preferred (PMP, PRINCE2, Agile,\netc.).\nProject Team\nSystem Architect / Technical Lead\n• Degree in Computer Science, Software Engineering, or related field.\n• Experience in enterprise system architecture and integrations.\n• Knowledge of cloud and on-premises deployments.\n• Knowledge of backup, disaster recovery, and performance\noptimization.\nDatabase Administrator\n• Experience managing relational or enterprise databases.\n• Knowledge of backup, disaster recovery, and performance\noptimization.\n\n-- 87 of 98 --\n\nPart 2: Section 6. Statement of Requirements\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nEDMS/Workflow Specialist\n• Demonstrated experience configuring EDMS and workflow\nautomation platforms.\n• Knowledge of document indexing, records management, retention\npolicies, and workflow mapping.\n\n-- 88 of 98 --\n\nPart 3: Section 8 Special Conditions of Contract\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nPART 3 - Contract\nSection 7: General Conditions of Contract\nfor the Procurement of Consultancy Services\nAny resulting contract shall be subject to the Government of Eswatini General Conditions\nof Contract (GCC) for the Procurement of Consultancy Services available on the Agency’s\nwebsite except where modified by the Special Conditions below.\n\n-- 89 of 98 --\n\nPart 3: Section 8 Special Conditions of Contract\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 8. Special Conditions of Contract\nThe following Special Conditions of Contract (SCC) shall supplement the General\nConditions of Contract (GCC). Whenever there is a conflict, the provisions herein shall\nprevail over those in the GCC.\nGCC clause\nreference\nSpecial Conditions of Contract\nThe Procurement Reference Number is: .........................\nGCC 1.2 (e) The Eligible Countries are those listed in Section 5 of the Request for\nProposals Document.\nGCC 1.2(k) Member in Charge: The Member in Charge is: .........................\nGCC 4.1(f) Contract Documents: Other documents forming part of the contract\nare: .........................\nGCC 4.4 Authorised Representatives: The Authorised Representatives are:\nfor the Procuring Entity: .........................\nfor the Consultant: .........................\nGCC 5.1 Law: The Contract shall be governed by the Laws of Eswatini.\nGCC 7.1 Notices: The addresses for Notices are:\nfor the Procuring Entity:\nPhysical Address: .........................\nTown/City: .........................\nP. O. Box No: .........................\nCountry: .........................\nTelephone: .........................\nEmail: .........................\nFor the Consultant\nPhysical Address: .........................\nTown/City: .........................\nP. O. Box No: .........................\nCountry: .........................\n\n-- 90 of 98 --\n\nPart 3: Section 8 Special Conditions of Contract\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nGCC clause\nreference\nSpecial Conditions of Contract\nTelephone: .........................\nEmail: .........................\nGCC 8.1 Commencement: The Period within which the Services shall have\ncommenced is: .........................\nGCC 17.2 Dispute settlement: Dispute settlement shall be in accordance with\nthe Alternative Dispute Resolution Process under the Laws of\nEswatini.\nGCC 18.1 Completion of the Services: The Period within which the Services shall\nhave been completed following commencement of the Services is:\n.........................\nGCC 19.5(c) Further Assistance: The Procuring Entity shall provide the following\nfurther assistance: ......................................................\nGCC 20.1 Counterpart Staff: Counterpart Staff ......................... be provided\nGCC 21.2 Payment currencies: Payments shall be made in the currency or\ncurrencies of the contract price.\nThe exchange rate for purposes of payment shall be the Central Bank\nof Eswatini exchange rate prevailing at the time of financial proposal\nopening\nGCC 22.1 The Contract is a......................... ( Lump Sum, Time based contract, etc).\nGCC 24.1 Documentation for Payment: The following documentation shall be\nrequired to support invoices requesting payments: .........................\nGCC 25.1 Payment Schedule: The payment schedule shall be: .........................\nGCC 26.1 Advance Payment Guarantee: An Advance Payment Guarantee\n......................... required.\nThe period of validity of the Advance Payment Guarantee shall be:\n.........................\nGCC 27.1 Payment Period: Payment shall be made by the Procuring Entity\nwithin ......................... days of receipt and certification of the invoice\n\n-- 91 of 98 --\n\nPart 3: Section 8 Special Conditions of Contract\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nGCC clause\nreference\nSpecial Conditions of Contract\naccompanied by supporting documents and within days in the\ncase of the final payment.\nGCC 31.5 Additional provisions: The additional provisions for Personnel time\nare: .........................\nGCC 32.1 Price variation: The Contract Price including the remuneration rates is\nnot subject to price variation for fluctuations in market, commodity or\nother variable rates.\nGCC 33.1 Taxes and duties: The Consultant ......................... bear and pay all\ntaxes, duties, and levies imposed on the Consultant, by all municipal,\nstate or national government authorities:\nGCC 34.5(c) The Procuring Entity’s prior approval: The Procuring Entity’s prior\napproval is also required for: .........................\nGCC 36.1 Joint Venture requirements: The individuals or firms in a joint venture,\nconsortium or association shall be jointly and severally liable.\nGCC 38.3(b) Additional activities prohibited: The following activities are prohibited:\nGCC 39.3 Total Liability: The total liability under the Contract shall be the total\ncontract value.\nGCC 40.1 Insurance taken out by Consultant: The risks and coverage shall be:\n(i) Third Party motor vehicle\n(ii) Third Party liability\n(iii) Employer’s liability and workers’ compensation\n(iv) Professional liability\n(v) Loss or damage to equipment and property\n(vi) Other\nGCC 44.1 Restrictions on the use of Deliverables: The future use of\ndeliverables are restricted as follows:\nGCC 47.2 Personnel entitlements: The Key Personnel shall be entitled to\npayment for: .........................\n\n-- 92 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nSection 9. Contract Forms\nTable of Contract Forms\nAgreement 92\nAdvance Payment Security 95\n\n-- 93 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nAgreement\nFor Lump Sum/Time Based Contracts\nThis Agreement is made this…………. day of the month of ……………………… between\n……………………… of ………………………………………….. (hereinafter called the “Procuring Entity”)\nand ……………………………………….. of …………… hereinafter called the “Consultant”).\nWHEREAS\n(a) the Procuring Entity has requested the Consultant to provide certain consultancy\nservices (hereinafter called the “Services”) as defined herein and attached to this\nContract;\n(b) the Consultant having represented to the Procuring Entity that it has the required\nprofessional skills, personnel and technical resources, has agreed to provide the\nServices on the terms and conditions set forth in this Contract.\nNOW THEREFORE the parties hereto agree as follows:\n1. The documents forming the Contract shall be as stated in and in the order of priority\nstated in the General Conditions of Contract.\n2. The mutual rights and obligations of the Procuring Entity and the Consultant shall be\nas set forth in the Contract, in particular:\n(a) The Consultant shall carry out the Services in accordance with the\nprovisions of the Contract; and\n(b) the Procuring Entity shall pay the Consultant the Contract Price of\n____________________ or such other sum as may become payable\nunder the provisions of the Contract, at the times and in the manner\nprescribed by the Contract.\nIN WITNESS WHEREOF, the Parties hereto have caused this Contract to be signed in their\nrespective names as of the day and year first above written.\nSigned by ___________________________ (Authorized Representative of the\nProcuring Entity)\nName: _______________________________ Position:\n________________________\n\n-- 94 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nIn the presence of:\nName: _______________________________ Position:\n________________________\nSigned by _____________________________ (Authorized Representative of the\nConsultant)\nName: _______________________________ Position:\n________________________\nIn the presence of:\nName: _______________________________ Position:\n________________________\n\n-- 95 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nAppendices\nAPPENDIX A STATEMENT OF REQUIREMENTS\n[Detailed descriptions of the Services to be provided, dates for completion of tasks,\nlocation of tasks, etc.]\nAPPENDIX B KEY PERSONNEL AND SUB-CONTRACTOR\nB.1 Team Composition – Technical/Managerial Staff: Names, (where available),\npositions, assigned tasks and staff-months for each (Section 4 Table 4.1.5).\nB.2 Team Composition – Support Staff [Names, where available], positions,\nassigned tasks and staff-months for each. (Same as B.1 for Key foreign\nPersonnel to be assigned to work outside Eswatini). (Section 4 Table 4.1.5)\nB.3 List of Sub-contractors (where available); same information with respect to their\nPersonnel as in B.1.\nB.4 List of Sub-contractors (where available); Same information as B.1 for Key local\nPersonnel.]\nB.5 Time Schedule for Professional Staff (Section 4 Table 4.1.7). Specify working\nhours, holidays and travel time, etc. in accordance with GC Clause 48.\nAPPENDIX C BREAKDOWN OF CONTRACT PRICE IN FOREIGN CURRENCY\n[List here the elements of cost used to arrive at the breakdown of the lump-sum\nprice—foreign currency portion:\nC.1 Breakdown of Contract Price (summarising the main elements of the contract\nprice detailing fees, reimbursables and miscellaneous expenses (Section 4 Table\n4.2.2) :\nC.2 Breakdown of Fees into the monthly rates for Personnel (Key Personnel and\nother Personnel) (Section 4 Table 4.2.3).\nC.3. Breakdown of Reimbursable (Section 4 Table 4.2.4)\nC.4 Breakdown of Miscellaneous Expenses (Section 4 Table 4.2.5)\nThis appendix will exclusively be used for determining remuneration for\nadditional services.]\nAPPENDIX D BREAKDOWN OF CONTRACT PRICE IN ESWATINI LILANGENI\n[List here the elements of cost used to arrive at the breakdown of the lump-sum\nprice—local currency portion:\n\n-- 96 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nD.1 Breakdown of Contract Price (summarising the main elements of the contract\nprice detailing fees, reimbursables and miscellaneous expenses (S. 4 Table 4.2.2)\nD.2 Breakdown of Fees into the monthly rates for Personnel (Key Personnel and other\nPersonnel) (Section 4 Table 4.2.3).\nD.3. Breakdown of Reimbursable expenditures (Section 4 Table 4.2.4)\nD.4 Breakdown of Miscellaneous Expenses (Section 4 Table 4.2.5). This appendix will\nexclusively be used for determining remuneration for additional services.\n[The Advance Payment Security should be on the letterhead of the issuing Financial Institution and\nshould be signed by a person with the proper authority to sign documents that are binding on the\nFinancial Institution]\nAdvance Payment Security\nDate: [insert date (as day, month, and year) of Advance Payment Security]\nProcurement Reference No.: [insert Procurement Reference number]\nTo: [insert complete name of Procuring Entity]\nIn accordance with the payment provision included in the Contract, in relation to advance\npayments, [insert complete name of Consultant] (hereinafter called “the Consultant”) shall\ndeposit with the Procuring Entity a security consisting of [indicate type of security], to\nguarantee its proper and faithful performance of the obligations imposed by said Clause\nof the Contract, in the amount of [insert currency and amount of guarantee in words and\nfigures].\nWe, the undersigned [insert complete name of Guarantor], legally domiciled in [insert full\naddress of Guarantor] (hereinafter “the Guarantor”), as instructed by the Consultant, agree\nunconditionally and irrevocably to guarantee as primary obligor and not as surety merely,\nthe payment to the Procuring Entity on its first demand without whatsoever right of\nobjection on our part and without its first claim to the Consultant, in the amount not\nexceeding [insert currency and amount of guarantee in words and figures].\nThis security shall remain valid and in full effect from the date of the advance payment\nreceived by the Consultant under the Contract until [insert day and month], [insert year].\nThis guarantee is subject to the Uniform Rules for Demand Guarantees, ICC Publication\nNo. 758, except that subparagraph (ii) of Sub-article 20(a) is hereby excluded.\n\n-- 97 of 98 --\n\nPart 3: Section 9: Contract Forms\nRFP for Consultancy Services following publication of a Notice of Expression of Interest\nName: [insert complete name of person signing the Security]\nIn the capacity of [insert legal capacity of person signing the Security]\nSigned: [signature of person whose name and capacity are shown above]\nDuly authorised to sign the Security for and on behalf of: [insert complete name of the\nFinancial Institution]\nDated on ____________ day of __________________, _______ [insert date of\nsigning]\n\n-- 98 of 98 --', 1, 1, '2026-08-16 00:47:04', 1);
INSERT INTO `document_versions` (`id`, `document_id`, `version_no`, `file_name`, `mime_type`, `size_bytes`, `storage_object_id`, `ocr_text`, `is_current`, `created_by`, `created_at`, `company_id`) VALUES
(4, 1, 2, 'version2_test.txt', 'text/plain', 201, 4, 'Updated pension claim narrative for Themba Dlamini - retirement claim assessment v2, registry check and manager authorisation both complete. Additional member number MB-778812 for OCR keyword testing.', 0, 1, '2026-08-16 02:23:14', 1),
(5, 1, 3, 'version3_test.txt', 'text/plain', 75, 5, 'Third version test - confirms version_no arithmetic fix, member MB-778812.', 0, 1, '2026-08-16 02:25:33', 1),
(6, 4, 1, 'Silalele_Correctional_Merged.pdf', 'application/pdf', 495934, 6, 'Masilela Silalele Mayenziwe\nEswatini Medical Christian University\nDepartment of Social Work\nMbabane\nEswatini\nAugust 3, 2026\nThe Commissioner General\nHis Majesty’s Correctional Services\nP. O Box 166\nMbabane\nEswatini\nDear Sir/ Madam\nRE: REQUEST FOR PERMISSION TO COLLECT DATA AT BHALEKANE\nCORRECTIONAL CENTRE\nI am a final year Social Work Student at Eswatini Medical Christian University, conducting a\nresearch project titled, ‘A Study on the Influence of Rehabilitation Strategies on Inmate Behavior in\nEswatini’.\nI kindly request permission to collect data from relevant participants at Bhalekane Correctional\nCentre. The data collection will involve interviews and questionnaires and will be conducted in\naccordance with ethical requirements of the university and the regulations of His Majesty’s\nCorrectional Services. I assure you that all information collected will be treated with strict\nconfidentiality and will be used solely for academic purposes. Participation will be voluntary, and\nthe rights, privacy and dignity of all participants will be respected throughout the research process.\nI would greatly appreciate your consideration of this request and the opportunity to conduct my\nstudy at Bhalekane Correctional Centre. Thank you for considering my request. I look forward to\nyour favorable response.\nYours Faithfully,\nMasilela Silalele Mayenziwe\nCONTACT: 78763420/ 79044357\nEMAIL: silalelevungandze@gmail.com\n\n-- 1 of 2 --\n\n\n\n-- 2 of 2 --', 1, 1, '2026-08-16 02:34:55', 1),
(7, 5, 1, 'IMG_20260504_0001.pdf', 'application/pdf', 788119, 7, '\\\n\\I\n\\1\nt\n\\\n\\\n\n-- 1 of 1 --', 1, 2, '2026-08-16 21:14:41', 1),
(8, 6, 1, 'test-upload.txt', 'text/plain', 38, 8, 'This is a smart upload test document.', 1, 1, '2026-08-16 21:47:25', 1),
(9, 7, 1, 'test-upload.txt', 'text/plain', 38, 9, 'This is a smart upload test document.', 1, 1, '2026-08-16 21:48:23', 1),
(10, 8, 1, 'Rider_Employment_Agreement_.pdf', 'application/pdf', 74215, 10, 'RIDER EMPLOYMENT AGREEMENT\nCompany-Owned Motorbike\nThis agreement is made between Thumo (Pty) Ltd (“the Company / the Owner”) and\n________________________ (“the Rider”), regarding the Rider\'s employment as a delivery rider using a\ncompany-owned motorbike.\nDate: ________________________\n1. Appointment\nThe Company hereby appoints the Rider as an employed delivery rider, and the Rider accepts the\nappointment, on the terms set out in this agreement. The Rider confirms that he has read and understood these\nterms and enters into this agreement freely. Employment commences on the date stated above and continues\nuntil ended in accordance with this agreement.\n2. Ownership of the Bike\n● The motorbike remains the property of the Company at all times.\n● The Rider does not own the bike and has no claim to it.\n● The Company may reclaim the bike at any time if the Rider breaks this agreement, especially if COD\ncash is not deposited in full.\n3. Working Days\n● The Rider agrees to work every scheduled working day, not only when it suits him.\n● If the Rider cannot work due to sickness or emergency, he must inform the Company in advance.\n● Working only when convenient, or being absent without notice, is a breach of this agreement.\n4. Cash Handling (COD)\nThis is the most important part of the agreement.\n● All cash collected from customers (COD) belongs to the Company and the stores. It is NOT the\nRider\'s money.\n● The Rider must deposit ALL COD cash collected to the Owner, in full, on the agreed schedule (daily,\nunless otherwise agreed in writing).\n● The Owner then forwards the store money to the company account and keeps the delivery earnings as\nagreed below.\n● Under no circumstances may the Rider use, hold back, or “eat” any part of the COD cash. Doing so is\ntreated as a serious breach and may lead to the bike being reclaimed and further action being taken.\n5. Earnings\n● “Earnings” means the delivery fees the Rider earns, plus any top-up (subsidy) that applies on a given\nday.\n● All earnings are deposited to the Owner together with the COD cash.\n● The Owner keeps the earnings and uses them to pay the Rider\'s salary, fuel, and bike maintenance.\n6. Salary\nThe Rider\'s base salary is E1,800 per month, but this amount depends on how much the Rider earns — it is\nthe base in a normal month, not a guaranteed fixed amount regardless of performance.\n● The salary is not fully fixed. It depends on how well the Rider takes care of the bike and how much\nfuel is used.\n\n-- 1 of 3 --\n\n● Good performance — full working days, careful riding, low fuel waste, all cash deposited — protects\nthe full salary and may earn a bonus in a good month.\n● Poor performance leads to deductions as set out in Section 8.\n7. Fuel\n● The agreed fuel limit is E65 per day.\n● The Rider must send a fuel slip for EVERY day fuel is bought.\n● No slip means that day\'s fuel cannot be claimed and may be treated as wasted fuel.\n● Fuel spent above the daily limit is deducted from the Rider\'s salary, unless approved in advance by the\nOwner.\n8. Deductions\nThe following may be deducted from the Rider\'s monthly salary:\nIssue Deduction from monthly salary\nFuel over the agreed daily limit The full amount spent above the limit is deducted.\nMissing fuel slip That day\'s fuel is not counted / cannot be claimed, and may be treated as\nwasted fuel.\nDamage from careless riding Repair cost deducted, in full or by instalments agreed in writing.\nCOD cash not deposited in full Full shortfall deducted, and is treated as a serious breach.\nNot reporting for work without\nnotice\nA day\'s pay may be deducted for each unexcused absence.\n9. Care of the Bike\n● The Rider must ride carefully and obey traffic rules.\n● The Rider must keep the bike clean and report any fault, damage, or accident to the Owner\nimmediately.\n● Servicing and maintenance are arranged by the Owner and paid from earnings; the Rider must not do\nunauthorised repairs.\n● Damage caused by careless or reckless riding may be charged to the Rider.\n10. Accidents and Medical Costs\nThe Rider understands and accepts the following regarding accidents and injury:\n● The Rider must ride safely, obey all traffic laws, and wear the provided safety gear at all times. The\nRider must report any accident to the Company immediately, however minor.\n● The Company does not provide medical insurance or medical cover for the Rider, and is not able to\ncarry the cost of medical treatment in the event of an accident or injury. The Rider is responsible for\nhis own medical costs.\n● The Rider is encouraged to arrange his own personal medical cover or accident cover, and to ride in a\nway that keeps himself safe.\n● Although the Company is not obliged to do so, it may, purely out of goodwill and at its own\ndiscretion, choose to assist with some costs in a genuine case. Any such help is a once-off act of\ngenerosity, is not a promise or a right, and does not create any obligation on the Company to do the\nsame again.\n● Nothing in this clause is intended to remove any right the Rider may have under the labour or\nworkmen\'s compensation laws of Eswatini, which apply where required.\n\n-- 2 of 3 --\n\n11. Ending the Agreement\n● Either party may end this agreement by giving reasonable notice in writing.\n● The Company may end it immediately, and reclaim the bike, if the Rider fails to deposit COD cash in\nfull, abandons the work, or seriously damages the bike through carelessness.\n● On ending, the Rider must return the bike, keys, and any Company property immediately, and settle\nany outstanding cash.\n12. Agreement\nBoth parties confirm that they understand and accept the terms above.\nOwner / Company\nSignature: ______________________________ Date: ________________\nRider\nSignature: ______________________________ Date: ________________\nFull name: ______________________________\nID number: ______________________________\n\n-- 3 of 3 --', 1, 2, '2026-08-16 22:05:40', 1),
(11, 9, 1, 'test-upload.txt', 'text/plain', 38, 11, 'This is a smart upload test document.', 1, 1, '2026-08-16 22:10:45', 1),
(12, 10, 1, 'scanned-invoice-0042.txt', 'text/plain', 48, 12, 'Overnight watched-folder capture test document.', 1, 7, '2026-08-16 23:04:17', 1),
(13, 11, 1, 'scanned-report-0099.txt', 'text/plain', 46, 13, 'Second overnight watched-folder capture test.', 1, 7, '2026-08-16 23:06:33', 1),
(14, 12, 1, 'batch1.txt', 'text/plain', 26, 14, 'manual upload test file 1', 1, 1, '2026-08-16 23:07:16', 1),
(15, 13, 1, 'batch2.txt', 'text/plain', 50, 15, 'manual upload test file 2 with retirement details', 1, 1, '2026-08-16 23:07:16', 1),
(16, 14, 1, 'payout_voucher_demo1.txt', 'text/plain', 115, 16, 'This is a test payout voucher document for the workflow automation demo. Member: M-2026-4471. Amount: E 12,500.00.', 1, 7, '2026-08-17 11:02:00', 1),
(17, 15, 1, 'payout_voucher_rejectme.txt', 'text/plain', 57, 17, 'Rejection-flow demo payout voucher. Member: M-2026-9002.', 1, 7, '2026-08-17 11:18:20', 1),
(18, 16, 1, 'payout_voucher_escalateme.txt', 'text/plain', 58, 18, 'Escalation-flow demo payout voucher. Member: M-2026-9100.', 1, 7, '2026-08-17 11:23:00', 1),
(22, 20, 1, '.keep', 'application/octet-stream', 0, 22, NULL, 1, 10, '2026-08-19 15:14:04', 1),
(23, 21, 1, 'Lucious-Lyon-payroll-2026-08-01-to-2026-08-19 (1).pdf', 'application/pdf', 3041, 23, 'Lucious Lyon\nMbabane · Rider Payroll\nPeriod: 2026-08-01 → 2026-08-19\nGenerated: 8/19/2026, 8:25:23 PM\nSALARY SUMMARY\nEarned Expenses Net Earnings Salary Due Deposited\nE1237.41 E879.03 E358.38 E358.38 E4130.00\nEXPENSE BREAKDOWN BY CATEGORY\nFuel Tyres Maintenance / Repairs Other\nE275.00 E0.00 E410.00 E194.03\nEXPENSE ENTRIES\nDate Category Amount Notes\n2026-08-19 Other E160.15 missing\n2026-08-18 Other E33.88 missing\n2026-08-18 Fuel E65.00\n2026-08-17 Maintenance / Repairs E410.00 chain change\n2026-08-16 Fuel E70.00\n2026-08-08 Fuel E70.00\n2026-08-07 Fuel E70.00\nLucious Lyon — Rider Payroll Page 1 of 1\n\n-- 1 of 1 --', 1, 10, '2026-08-19 21:09:25', 1),
(24, 22, 1, 'operation_error.png', 'image/png', 79184, 24, '€ 2 C © localhost:5173/#/login w © i\nOperationError\n&) 12Cc BR @ cooch am BB > PB &o © A @& ING oo 1958\n', 1, 2, '2026-08-19 22:37:20', 1),
(25, 23, 1, 'Rider_Employment_Agreement.docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 11203, 25, 'RIDER EMPLOYMENT AGREEMENT\n\nCompany-Owned Motorbike\n\n\n\nThis agreement is made between ________________________ (“the Company / the Owner”) and ________________________ (“the Rider”), regarding the use of a company-owned motorbike for delivery work.\n\nDate: ________________________\n\n1. Change of Terms\n\nThe Rider previously used the bike as an independent rider. Both parties agree that this arrangement is ended. From the date above, the Rider becomes an employed rider of the Company under the terms written below. This is a fresh start, and the past issues are treated as closed as long as the new terms are followed.\n\n2. Ownership of the Bike\n\nThe motorbike remains the property of the Company at all times.\n\nThe Rider does not own the bike and has no claim to it.\n\nThe Company may reclaim the bike at any time if the Rider breaks this agreement, especially if COD cash is not deposited in full.\n\n3. Working Days\n\nThe Rider agrees to work every scheduled working day, not only when it suits him.\n\nIf the Rider cannot work due to sickness or emergency, he must inform the Company in advance.\n\nWorking only when convenient, or being absent without notice, is a breach of this agreement.\n\n4. Cash Handling (COD)\n\nThis is the most important part of the agreement.\n\nAll cash collected from customers (COD) belongs to the Company and the stores. It is NOT the Rider\'s money.\n\nThe Rider must deposit ALL COD cash collected to the Owner, in full, on the agreed schedule (daily, unless otherwise agreed in writing).\n\nThe Owner then forwards the store money to the company account and keeps the delivery earnings as agreed below.\n\nUnder no circumstances may the Rider use, hold back, or “eat” any part of the COD cash. Doing so is treated as a serious breach and may lead to the bike being reclaimed and further action being taken.\n\n5. Earnings\n\n“Earnings” means the delivery fees the Rider earns, plus any top-up (subsidy) that applies on a given day.\n\nAll earnings are deposited to the Owner together with the COD cash.\n\nThe Owner keeps the earnings and uses them to pay the Rider\'s salary, fuel, and bike maintenance.\n\n6. Salary\n\nThe Rider\'s base salary is E ______________ per month (recommended: E1,500 base).\n\nThe salary is not fully fixed. It depends on how well the Rider takes care of the bike and how much fuel is used.\n\nGood performance — full working days, careful riding, low fuel waste, all cash deposited — protects the full salary and may earn a bonus in a good month.\n\nPoor performance leads to deductions as set out in Section 8.\n\n7. Fuel\n\nThe agreed fuel limit is E ______________ per day (recommended: E45/day).\n\nThe Rider must send a fuel slip for EVERY day fuel is bought.\n\nNo slip means that day\'s fuel cannot be claimed and may be treated as wasted fuel.\n\nFuel spent above the daily limit is deducted from the Rider\'s salary, unless approved in advance by the Owner.\n\n8. Deductions\n\nThe following may be deducted from the Rider\'s monthly salary:\n\nIssue\n\nDeduction from monthly salary\n\nFuel over the agreed daily limit\n\nThe full amount spent above the limit is deducted.\n\nMissing fuel slip\n\nThat day\'s fuel is not counted / cannot be claimed, and may be treated as wasted fuel.\n\nDamage from careless riding\n\nRepair cost deducted, in full or by instalments agreed in writing.\n\nCOD cash not deposited in full\n\nFull shortfall deducted, and is treated as a serious breach.\n\nNot reporting for work without notice\n\nA day\'s pay may be deducted for each unexcused absence.\n\n\n\n9. Care of the Bike\n\nThe Rider must ride carefully and obey traffic rules.\n\nThe Rider must keep the bike clean and report any fault, damage, or accident to the Owner immediately.\n\nServicing and maintenance are arranged by the Owner and paid from earnings; the Rider must not do unauthorised repairs.\n\nDamage caused by careless or reckless riding may be charged to the Rider.\n\n10. Ending the Agreement\n\nEither party may end this agreement by giving reasonable notice in writing.\n\nThe Company may end it immediately, and reclaim the bike, if the Rider fails to deposit COD cash in full, abandons the work, or seriously damages the bike through carelessness.\n\nOn ending, the Rider must return the bike, keys, and any Company property immediately, and settle any outstanding cash.\n\n11. Agreement\n\nBoth parties confirm that they understand and accept the terms above.\n\n\n\nOwner / Company\n\nSignature: ______________________________     Date: ________________\n\n\n\nRider\n\nSignature: ______________________________     Date: ________________\n\nFull name: ______________________________\n\nID number: ______________________________', 1, 7, '2026-08-19 22:45:08', 1),
(26, 24, 1, 'smoketest.txt', 'text/plain', 19, 26, 'smoke test content', 1, 10, '2026-08-20 19:20:17', 1);

-- --------------------------------------------------------

--
-- Table structure for table `document_workflow_instances`
--

CREATE TABLE `document_workflow_instances` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `document_id` int(10) UNSIGNED NOT NULL,
  `workflow_id` int(10) UNSIGNED NOT NULL,
  `current_step_id` int(10) UNSIGNED DEFAULT NULL,
  `parent_instance_id` bigint(20) UNSIGNED DEFAULT NULL,
  `status` enum('in_progress','approved','rejected','cancelled') NOT NULL DEFAULT 'in_progress',
  `started_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `document_workflow_instances`
--

INSERT INTO `document_workflow_instances` (`id`, `document_id`, `workflow_id`, `current_step_id`, `parent_instance_id`, `status`, `started_at`, `completed_at`, `company_id`) VALUES
(1, 1, 1, 2, NULL, 'approved', '2026-08-16 01:57:43', '2026-08-16 02:22:18', 1),
(2, 2, 1, 2, NULL, 'approved', '2026-08-16 14:52:11', '2026-08-16 14:53:52', 1),
(3, 3, 1, 1, NULL, 'rejected', '2026-08-16 14:54:44', '2026-08-16 14:55:08', 1),
(4, 14, 4, 6, NULL, 'approved', '2026-08-17 11:02:00', '2026-08-17 11:11:43', 1),
(5, 14, 3, 4, 4, 'approved', '2026-08-17 11:05:16', '2026-08-17 11:11:43', 1),
(6, 15, 4, 5, NULL, 'rejected', '2026-08-17 11:18:20', '2026-08-17 11:22:28', 1),
(7, 16, 4, 5, NULL, 'in_progress', '2026-08-17 11:23:00', NULL, 1),
(8, 23, 4, 5, NULL, 'in_progress', '2026-08-19 23:45:11', NULL, 1);

-- --------------------------------------------------------

--
-- Table structure for table `folders`
--

CREATE TABLE `folders` (
  `id` int(10) UNSIGNED NOT NULL,
  `parent_id` int(10) UNSIGNED DEFAULT NULL,
  `name` varchar(150) NOT NULL,
  `path` varchar(500) NOT NULL,
  `department_id` int(10) UNSIGNED DEFAULT NULL,
  `retention_class_id` int(10) UNSIGNED DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `folders`
--

INSERT INTO `folders` (`id`, `parent_id`, `name`, `path`, `department_id`, `retention_class_id`, `created_by`, `created_at`, `company_id`) VALUES
(1, NULL, 'Pension Claims', 'Pension Claims', 1, NULL, 1, '2026-08-15 23:21:04', 1),
(6, NULL, 'James', 'James', NULL, NULL, 10, '2026-08-19 15:15:24', 1),
(11, NULL, 'July-end-26', 'July-end-26', NULL, NULL, 10, '2026-08-19 19:57:53', 1),
(12, NULL, 'Smoke Test Folder', 'Smoke Test Folder', NULL, NULL, 1, '2026-08-20 19:18:49', 1);

-- --------------------------------------------------------

--
-- Table structure for table `groups`
--

CREATE TABLE `groups` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `groups`
--

INSERT INTO `groups` (`id`, `name`, `description`, `created_at`, `company_id`) VALUES
(1, 'Finance Reviewers', 'Ad-hoc finance approval group', '2026-08-16 04:09:55', 1);

-- --------------------------------------------------------

--
-- Table structure for table `group_members`
--

CREATE TABLE `group_members` (
  `group_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `group_members`
--

INSERT INTO `group_members` (`group_id`, `user_id`, `company_id`) VALUES
(1, 2, 1),
(1, 4, 1);

-- --------------------------------------------------------

--
-- Table structure for table `integrations`
--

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
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `integrations`
--

INSERT INTO `integrations` (`id`, `name`, `description`, `endpoint`, `status`, `config_json`, `last_sync_at`, `stats_json`, `updated_at`, `company_id`) VALUES
('ad', 'Active Directory', 'Single sign-on & group membership', 'ldaps://dc01.pspf.local:636', 'error', '{\"url\": \"ldaps://dc01.pspf.local:636\", \"bindDN\": \"\", \"searchBase\": \"dc=pspf,dc=local\", \"searchFilter\": \"(&(objectClass=user)(mail={{email}}))\", \"tlsRejectUnauthorized\": true, \"enabled\": false}', '2026-08-17 17:11:43', NULL, '2026-08-20 16:52:10', 1),
('aws_s3', 'AWS S3', 'Primary encrypted document store', 's3.af-south-1.amazonaws.com/pspf-edms-dr', 'connected', NULL, '2026-08-16 20:32:23', NULL, '2026-08-20 16:52:10', 1),
('azure_blob', 'Azure Blob Storage', 'Secondary / DR document store', NULL, 'error', NULL, '2026-08-16 17:14:32', NULL, '2026-08-20 16:52:10', 1),
('email_intake', 'Email Intake', 'Polls a mailbox for new messages with attachments', NULL, 'error', '{\"host\": \"\", \"port\": 993, \"user\": \"\", \"mailbox\": \"INBOX\", \"pollIntervalMinutes\": 10, \"enabled\": false}', '2026-08-20 00:05:44', NULL, '2026-08-20 16:52:10', 1),
('ftp', 'FTP Intake', 'Polls a remote FTP/SFTP directory for new documents', NULL, 'error', '{\"host\": \"\", \"port\": 21, \"user\": \"\", \"path\": \"/\", \"pollIntervalMinutes\": 15, \"enabled\": false}', '2026-08-20 00:05:53', NULL, '2026-08-20 16:52:10', 1),
('gcp_storage', 'Google Cloud Storage', 'Alternate document store', NULL, 'connected', NULL, '2026-08-16 20:32:09', NULL, '2026-08-20 16:52:10', 1),
('hris', 'HRIS — Government Payroll', 'Member service records & exits', 'sftp://payroll.gov.sz/exports', 'connected', NULL, NULL, NULL, '2026-08-20 16:52:10', 1),
('local', 'Local disk (dev)', 'Filesystem fallback for local/XAMPP development', NULL, 'connected', NULL, '2026-08-16 20:32:44', NULL, '2026-08-20 16:52:10', 1),
('sms', 'SMS Gateway (Vonage)', 'MFA one-time codes and alert delivery', 'rest.nexmo.com', 'connected', '{\"provider\": \"vonage\", \"from\": \"PSPFEDMS\", \"enabled\": true}', '2026-08-20 00:06:31', NULL, '2026-08-20 16:52:10', 1),
('smtp', 'E-mail & notifications', 'Approval alerts, statement delivery', 'smtp.pspf.co.sz:587', 'connected', NULL, '2026-08-18 11:17:32', NULL, '2026-08-20 16:52:10', 1),
('watched_folder', 'Watched Folder', 'Auto-captures files dropped into a local intake directory', NULL, 'connected', '{\"path\": \"\", \"pollIntervalSeconds\": 20, \"enabled\": true}', '2026-08-20 19:32:52', '{\"lastFileCount\": 0}', '2026-08-20 19:32:52', 1);

-- --------------------------------------------------------

--
-- Table structure for table `key_encryption_keys`
--

CREATE TABLE `key_encryption_keys` (
  `id` int(10) UNSIGNED NOT NULL,
  `kek_version` varchar(40) NOT NULL,
  `provider` enum('env','aws_kms','azure_key_vault','gcp_kms') NOT NULL DEFAULT 'env',
  `kms_key_reference` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `rotated_at` datetime DEFAULT NULL,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `key_encryption_keys`
--

INSERT INTO `key_encryption_keys` (`id`, `kek_version`, `provider`, `kms_key_reference`, `is_active`, `created_at`, `rotated_at`, `company_id`) VALUES
(1, 'kek-local-dev-1', 'env', NULL, 1, '2026-08-15 22:00:27', NULL, 1);

-- --------------------------------------------------------

--
-- Table structure for table `licenses`
--

CREATE TABLE `licenses` (
  `id` int(10) UNSIGNED NOT NULL,
  `license_key` char(36) NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL,
  `license_type` enum('trial','standard','enterprise') NOT NULL DEFAULT 'trial',
  `status` enum('active','suspended','expired','revoked') NOT NULL DEFAULT 'active',
  `issued_at` datetime NOT NULL DEFAULT current_timestamp(),
  `expires_at` datetime NOT NULL,
  `max_users` int(10) UNSIGNED DEFAULT NULL,
  `storage_quota_bytes` bigint(20) UNSIGNED DEFAULT NULL,
  `enabled_modules_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`enabled_modules_json`)),
  `signed_token` text NOT NULL,
  `issued_by` int(10) UNSIGNED NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `revoked_by` int(10) UNSIGNED DEFAULT NULL,
  `revoke_reason` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `licenses`
--

INSERT INTO `licenses` (`id`, `license_key`, `company_id`, `license_type`, `status`, `issued_at`, `expires_at`, `max_users`, `storage_quota_bytes`, `enabled_modules_json`, `signed_token`, `issued_by`, `revoked_at`, `revoked_by`, `revoke_reason`, `created_at`) VALUES
(1, 'dbee0c9a-feae-494a-8305-fb240a537d1f', 2, 'trial', 'revoked', '2026-08-20 16:56:37', '2026-09-19 14:56:37', NULL, NULL, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiJkYmVlMGM5YS1mZWFlLTQ5NGEtODMwNS1mYjI0MGE1MzdkMWYiLCJzdWIiOiJjb21wYW55OjIiLCJjb21wYW55SWQiOjIsImNvbXBhbnlDb2RlIjoiQUNNRSIsImxpY2Vuc2VUeXBlIjoidHJpYWwiLCJtYXhVc2VycyI6bnVsbCwic3RvcmFnZVF1b3RhQnl0ZXMiOm51bGwsImVuYWJsZWRNb2R1bGVzIjpbXSwiaWF0IjoxNzg3MjM3Nzk3LCJleHAiOjE3ODk4Mjk3OTYsImlzcyI6ImRvY3NlY3VyZS1lc3dhdGluaSJ9.NK2Xat77NtTe7RigUxjr_AtxZTnYjqZ8ahFl_FJpJOuTU3f7obEXEeWg091VXlk8abOqarye6dpcFBzbM-bI2EWy5xB2cvvYXPF8f1J2uL5ut41TlwYKospd0qzm3UVIQvOPtOkxFNplV1qa7d2QBYCw6wl9nyYm4_kLNGtYum0Fkcll48ywd7t5viT0zO9bZ_75wSKSvaSXjZ4KdjI_4C_m0vKYAesxB6gM8TX1n0GuRE2l89GJ-RunsKTMzpWV7SlVeJRBTg99TMecfrqf_ZldjT4SJG_O61UHc3TAwULgnUJwW-HQ1TefDGhWb6J0zN9Dzn5u9XiBAQxGZXXXXX', 1, '2026-08-20 16:57:51', 1, 'superseded', '2026-08-20 16:56:37'),
(2, '83957726-356c-41ef-a6df-5cc947dd1f0d', 2, 'trial', 'revoked', '2026-08-20 16:57:51', '2026-08-19 17:22:57', NULL, NULL, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiI4Mzk1NzcyNi0zNTZjLTQxZWYtYTZkZi01Y2M5NDdkZDFmMGQiLCJzdWIiOiJjb21wYW55OjIiLCJjb21wYW55SWQiOjIsImNvbXBhbnlDb2RlIjoiQUNNRSIsImxpY2Vuc2VUeXBlIjoidHJpYWwiLCJtYXhVc2VycyI6bnVsbCwic3RvcmFnZVF1b3RhQnl0ZXMiOm51bGwsImVuYWJsZWRNb2R1bGVzIjpbXSwiaWF0IjoxNzg3MjM3ODcxLCJleHAiOjE3ODk4Mjk4NzAsImlzcyI6ImRvY3NlY3VyZS1lc3dhdGluaSJ9.kZd2OZbxe23hV1zJ_sMZD1FczubBisuvzouxjw7wgwzxyYFEjq-rcjkpfmzt450WqLNaIk3hiRG00uG0ERAE9Gd30mlbV72p2feRhtKgy2U-Yk3tykJpRUcrlyEXwDS82_sZb-aqucE4k4UlMVxGW8ZerDtWL0UqNHsk46ZiPwKEM5jMWC_YZUDZs8wUt65fm7sXBKCWmb2CPZRODzOWz0fZN3oh6_ZlcFnd1rA0LIRwANq-xaH8-QLUxXkXzWgHz0TIeHAQJsz7uq1ZMGjU0W-YdcgoaVq6bYEHYTy4zUQ7nUvouMOhcADSLL-xzcCDE5hBhA04xsmtjHn5nwSaag', 1, '2026-08-20 17:23:43', 1, 'superseded', '2026-08-20 16:57:51'),
(3, 'ff4d21b0-efe3-476c-9dc0-9f35760d6e06', 1, 'enterprise', 'active', '2026-08-20 17:12:04', '2027-08-20 15:12:04', NULL, NULL, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiJmZjRkMjFiMC1lZmUzLTQ3NmMtOWRjMC05ZjM1NzYwZDZlMDYiLCJzdWIiOiJjb21wYW55OjEiLCJjb21wYW55SWQiOjEsImNvbXBhbnlDb2RlIjoiUFNQRiIsImxpY2Vuc2VUeXBlIjoiZW50ZXJwcmlzZSIsIm1heFVzZXJzIjpudWxsLCJzdG9yYWdlUXVvdGFCeXRlcyI6bnVsbCwiZW5hYmxlZE1vZHVsZXMiOltdLCJpYXQiOjE3ODcyMzg3MjQsImV4cCI6MTgxODc3NDcyMywiaXNzIjoiZG9jc2VjdXJlLWVzd2F0aW5pIn0.QXpCKCQb_Xk7hFI5dhbt2j7vb0RUiFfoft4dbGM7gxO8E8rXXyXIqZHjizatuqtPWpkoLxQFK_ZoCCsPneFtTQqd4Ntv_AM6LHLXfo6cyV4OQOhxTonxZLOr91TpJJXfczwdbYj2i869M1SoEauaV-2CWkBSQfVt3tcHcDxmIkv6NkpRiXhJjGKEj8I0BsTUIhu7hgEDs9ZnhhpynSVMTaGz35MSwjiQf3UYzmRAWiVE3iBk849TPDbvADxnHsb246McNKkGHikdjYiawbKP67rf6FH2M6feDq1-Gi5T6VNHB3PyyMhKrPcK1ovB3v5Tid-LFwRxDOxN-RrrLUZIDg', 1, NULL, NULL, NULL, '2026-08-20 17:12:04'),
(4, '1377f316-078a-44a0-97f4-00938a840d4c', 2, 'trial', 'expired', '2026-08-20 17:23:43', '2026-08-20 15:23:46', NULL, NULL, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiIxMzc3ZjMxNi0wNzhhLTQ0YTAtOTdmNC0wMDkzOGE4NDBkNGMiLCJzdWIiOiJjb21wYW55OjIiLCJjb21wYW55SWQiOjIsImNvbXBhbnlDb2RlIjoiQUNNRSIsImxpY2Vuc2VUeXBlIjoidHJpYWwiLCJtYXhVc2VycyI6bnVsbCwic3RvcmFnZVF1b3RhQnl0ZXMiOm51bGwsImVuYWJsZWRNb2R1bGVzIjpbXSwiaWF0IjoxNzg3MjM5NDIzLCJleHAiOjE3ODcyMzk0MjUsImlzcyI6ImRvY3NlY3VyZS1lc3dhdGluaSJ9.nkzDw5AMtzo6FKyErWxWsKcgbnHoNMj0P5Gj1sUL06Ak_qluXl3HYbhMkhpN0uRPMeLRonpLNhb_Xgh_jh5Gq9PDR6rNC6HHlD0qyF8Wv48r9xfLMogVzMpZ5-OqVJfzW7zE7S_Q-VkzRm1i-F62qdkkj_hK8oWCIHttNAyjnf7CPmilP_3lRFRHp_-V-3MLsBnLQ8wweLKXG5Qj_cKHuo6SZDnWk_j7ketk_VRVmbVBrzB0OahVa9vn_QBDN5xH8vvdiGK7MEoHBTl_eZfiu8u053SsD5JKHQdrSCkEYgOE7zZR1dRq_jwhvxfHe1JghQcvN17zm0vXvfBlVYhukw', 1, NULL, NULL, NULL, '2026-08-20 17:23:43'),
(5, '8ebd35f7-1fd1-489e-b891-ea5d3bed9024', 2, 'standard', 'active', '2026-08-20 17:24:33', '2027-08-20 15:24:33', NULL, NULL, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiI4ZWJkMzVmNy0xZmQxLTQ4OWUtYjg5MS1lYTVkM2JlZDkwMjQiLCJzdWIiOiJjb21wYW55OjIiLCJjb21wYW55SWQiOjIsImNvbXBhbnlDb2RlIjoiQUNNRSIsImxpY2Vuc2VUeXBlIjoic3RhbmRhcmQiLCJtYXhVc2VycyI6bnVsbCwic3RvcmFnZVF1b3RhQnl0ZXMiOm51bGwsImVuYWJsZWRNb2R1bGVzIjpbXSwiaWF0IjoxNzg3MjM5NDczLCJleHAiOjE4MTg3NzU0NzIsImlzcyI6ImRvY3NlY3VyZS1lc3dhdGluaSJ9.PHkJFFtvwymw00_Tr7DHSzKvWqdMLnbkQqCtxdI29oIXvklZkgOJG6_0JUoK8CAhQQIUF59tEQLL6IkNiWGfqjvELFoQzH-SouDpejBNNDEJIBvCUNBjgmvi0tbmZajeWb1Wy5-AeOPKPS1h0xSDdTts2Jl5Oggp0Z3z7R3RMetVz5BRdPPpILb8bJh6emviFX0PoHiyY6xg22fzIu1qrnQ_xiRJFv_mU6qZHONGXWRJtGXepYCTiby-Bo1Uh2V7RRbNDwVULT4ZDu329RVJeLEPJ-pTpZVwvktPb98KpbUIB_lwvb1l1XWcO_Aj35UHFCjA1om-AOGzneqBBDS3Sg', 1, NULL, NULL, NULL, '2026-08-20 17:24:33'),
(6, 'af5e482f-893f-42d6-839b-030b2dde6d7f', 3, 'trial', 'active', '2026-08-20 18:41:15', '2026-09-19 16:40:56', 5, 5368709120, NULL, 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJqdGkiOiJhZjVlNDgyZi04OTNmLTQyZDYtODM5Yi0wMzBiMmRkZTZkN2YiLCJzdWIiOiJjb21wYW55OjMiLCJjb21wYW55SWQiOjMsImNvbXBhbnlDb2RlIjoiVkVMRFgiLCJsaWNlbnNlVHlwZSI6InRyaWFsIiwibWF4VXNlcnMiOjUsInN0b3JhZ2VRdW90YUJ5dGVzIjo1MzY4NzA5MTIwLCJlbmFibGVkTW9kdWxlcyI6W10sImlhdCI6MTc4NzI0NDA3NSwiZXhwIjoxNzg5ODM2MDU2LCJpc3MiOiJkb2NzZWN1cmUtZXN3YXRpbmkifQ.f-ArrZZqqdMIX-UfLvXrfFR13oXvWnGprwj324UvTYS2QbowUqXYZwTbcESp7_iCIk4rGNtEtJR_7OJpzmdUZ5auFUUmiVbiwscJZTrAdReSfvCXx7MC-6VPdmBZKLEDqwFvtRI29XfsTXNBex9zQaJ7Bx8v6rOxGVMBL2tGp_XHvRSERD3f3-cZl4cXAqWWkJyNyUbNmF7itCQHeDvDMlbKceG3HJJk7jSuhqm_bMDALsy7j3-GwOuZZ-ZhOKuZKW2EEuFMUvVxuFpDhm4_GxeJU1qayNvV9GYM4TfiG6yuNjY5_RZ89mX4pUA-aBotZhcKXLmozQz4qod3NgyehQ', 1, NULL, NULL, NULL, '2026-08-20 18:41:15');

-- --------------------------------------------------------

--
-- Table structure for table `license_validation_log`
--

CREATE TABLE `license_validation_log` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `license_id` int(10) UNSIGNED DEFAULT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL,
  `result` enum('valid','expired','signature_invalid','suspended','revoked','not_found','malformed') NOT NULL,
  `source` enum('login','scheduled_check','manual_admin_check') NOT NULL DEFAULT 'login',
  `detail` varchar(500) DEFAULT NULL,
  `checked_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `license_validation_log`
--

INSERT INTO `license_validation_log` (`id`, `license_id`, `company_id`, `result`, `source`, `detail`, `checked_at`) VALUES
(1, 1, 2, 'valid', 'manual_admin_check', NULL, '2026-08-20 16:57:02'),
(2, 1, 2, 'signature_invalid', 'manual_admin_check', 'invalid signature', '2026-08-20 16:57:32'),
(3, 2, 2, 'valid', 'login', NULL, '2026-08-20 16:58:09'),
(4, 2, 2, 'valid', 'login', NULL, '2026-08-20 16:59:31'),
(5, 2, 2, 'valid', 'scheduled_check', NULL, '2026-08-20 17:09:17'),
(6, 2, 2, 'valid', 'login', NULL, '2026-08-20 17:10:08'),
(7, 3, 1, 'valid', 'login', NULL, '2026-08-20 17:12:17'),
(8, 3, 1, 'valid', 'login', NULL, '2026-08-20 17:22:43'),
(9, 2, 2, 'valid', 'scheduled_check', NULL, '2026-08-20 17:23:18'),
(10, 4, 2, 'expired', 'scheduled_check', 'jwt expired', '2026-08-20 17:24:03'),
(11, NULL, 2, 'not_found', 'login', 'No active license row', '2026-08-20 17:24:03'),
(12, 5, 2, 'valid', 'login', NULL, '2026-08-20 17:24:34'),
(13, 3, 1, 'valid', 'login', NULL, '2026-08-20 17:24:49'),
(14, 3, 1, 'valid', 'scheduled_check', NULL, '2026-08-20 17:26:31'),
(15, 5, 2, 'valid', 'scheduled_check', NULL, '2026-08-20 17:26:31'),
(16, 3, 1, 'valid', 'login', NULL, '2026-08-20 17:26:48'),
(17, 5, 2, 'valid', 'manual_admin_check', NULL, '2026-08-20 17:58:08'),
(18, 3, 1, 'valid', 'scheduled_check', NULL, '2026-08-20 18:26:31'),
(19, 5, 2, 'valid', 'scheduled_check', NULL, '2026-08-20 18:26:31'),
(20, 6, 3, 'valid', 'manual_admin_check', NULL, '2026-08-20 18:41:22'),
(21, 6, 3, 'valid', 'login', NULL, '2026-08-20 18:49:05'),
(22, 3, 1, 'valid', 'scheduled_check', NULL, '2026-08-20 19:16:12'),
(23, 5, 2, 'valid', 'scheduled_check', NULL, '2026-08-20 19:16:12'),
(24, 6, 3, 'valid', 'scheduled_check', NULL, '2026-08-20 19:16:12'),
(25, 3, 1, 'valid', 'login', NULL, '2026-08-20 19:16:46'),
(26, 3, 1, 'valid', 'login', NULL, '2026-08-20 19:18:04'),
(27, 6, 3, 'valid', 'login', NULL, '2026-08-20 19:18:34'),
(28, 3, 1, 'valid', 'login', NULL, '2026-08-20 19:18:49'),
(29, 3, 1, 'valid', 'login', NULL, '2026-08-20 19:19:33');

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `type` varchar(60) NOT NULL,
  `title` varchar(190) NOT NULL,
  `body` varchar(500) DEFAULT NULL,
  `related_record_type` varchar(60) DEFAULT NULL,
  `related_record_id` varchar(60) DEFAULT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`id`, `user_id`, `type`, `title`, `body`, `related_record_type`, `related_record_id`, `is_read`, `created_at`, `company_id`) VALUES
(1, 2, 'info', 'Welcome to PSPF EDMS', 'Your account has been provisioned.', NULL, NULL, 1, '2026-08-16 04:09:55', 1),
(2, 2, 'approval', 'Record PC-2026-0001 needs review', 'A pension claim is pending your decision.', 'document', '1', 1, '2026-08-16 04:09:55', 1),
(3, 2, 'system', 'Retention class updated', 'Pension claim records retention changed to 1 year.', 'retention_class', '1', 1, '2026-08-16 04:09:55', 1),
(4, 2, 'system', 'Record disposed', 'PC-2026-0001 was disposed per retention schedule.', 'document', '1', 1, '2026-08-16 04:09:55', 1),
(5, 3, 'role_changed', 'Your role was changed', 'Your role is now \"Finance Officer\".', 'user', '3', 0, '2026-08-16 14:48:31', 1),
(6, 3, 'role_changed', 'Your role was changed', 'Your role is now \"Records Officer\".', 'user', '3', 0, '2026-08-16 14:49:42', 1),
(7, 3, 'account_locked', 'Your account was locked', 'Contact your System Administrator if you believe this is an error.', 'user', '3', 0, '2026-08-16 14:50:19', 1),
(8, 3, 'account_unlocked', 'Your account was unlocked', 'You can now sign in again.', 'user', '3', 0, '2026-08-16 14:51:15', 1),
(9, 1, 'approval_pending', 'Approval required: PY-2026-0002', '\"Payout Authorisation - Batch 214\" is awaiting your review (step \"Registry check\").', 'document', '2', 0, '2026-08-16 14:52:11', 1),
(10, 4, 'approval_pending', 'Approval required: PY-2026-0002', '\"Payout Authorisation - Batch 214\" is awaiting your review (step \"Manager authorisation\").', 'document', '2', 0, '2026-08-16 14:53:07', 1),
(11, 1, 'approval_completed', 'Approved: PY-2026-0002', '\"Payout Authorisation - Batch 214\" has completed its approval workflow.', 'document', '2', 0, '2026-08-16 14:53:52', 1),
(12, 1, 'approval_pending', 'Approval required: CS-2026-0003', '\"RFP Document - EDMS Procurement\" is awaiting your review (step \"Registry check\").', 'document', '3', 0, '2026-08-16 14:54:44', 1),
(13, 1, 'approval_rejected', 'Returned: CS-2026-0003', '\"RFP Document - EDMS Procurement\" was rejected: Missing signature page', 'document', '3', 0, '2026-08-16 14:55:08', 1),
(14, 1, 'record_disposed', 'Disposed: CS-2026-1651', '\"Silalele Correctional Merged\" was marked disposed.', 'document', '4', 0, '2026-08-16 14:56:06', 1),
(15, 6, 'restore_completed', 'Database restore performed', 'User 2 restored backup \"system-backups/pspf_edms-2026-08-16T22-52-42-563Z.sql.enc\". A safety backup (id 3) of the prior state was taken first.', 'backup', '2', 0, '2026-08-17 00:53:26', 1),
(16, 6, 'restore_completed', 'Database restore performed', 'User 2 restored backup \"system-backups/pspf_edms-2026-08-16T22-56-55-621Z.sql.enc\". A safety backup (id 4) of the prior state was taken first.', 'backup', '3', 0, '2026-08-17 00:57:37', 1),
(17, 4, 'approval_pending', 'Approval required: PV-2026-7673', '\"payout_voucher_demo1.txt\" is awaiting your review (step \"Manager review\").', 'document', '14', 0, '2026-08-17 11:02:00', 1),
(18, 9, 'approval_pending', 'Approval required: PV-2026-7673', '\"payout_voucher_demo1.txt\" is awaiting your review (step \"Finance sign-off\").', 'document', '14', 0, '2026-08-17 11:07:12', 1),
(19, 7, 'approval_completed', 'Approved: PV-2026-7673', '\"payout_voucher_demo1.txt\" has completed its approval workflow.', 'document', '14', 0, '2026-08-17 11:11:43', 1),
(20, 4, 'approval_pending', 'Approval required: PV-2026-0334', '\"payout_voucher_rejectme.txt\" is awaiting your review (step \"Manager review\").', 'document', '15', 0, '2026-08-17 11:18:20', 1),
(21, 7, 'approval_rejected', 'Returned: PV-2026-0334', '\"payout_voucher_rejectme.txt\" was rejected: Missing supporting bank confirmation letter.', 'document', '15', 0, '2026-08-17 11:22:28', 1),
(22, 4, 'approval_pending', 'Approval required: PV-2026-2568', '\"payout_voucher_escalateme.txt\" is awaiting your review (step \"Manager review\").', 'document', '16', 0, '2026-08-17 11:23:00', 1),
(23, 5, 'approval_escalated', 'Escalated: PV-2026-2568', '\"payout_voucher_escalateme.txt\" (step \"Manager review\") has been pending past its SLA and needs attention.', 'document', '16', 0, '2026-08-17 11:23:58', 1),
(24, 4, 'approval_overdue', 'Overdue: PV-2026-2568', '\"payout_voucher_escalateme.txt\" (step \"Manager review\") is overdue and has been escalated to Records Manager.', 'document', '16', 0, '2026-08-17 11:23:58', 1),
(25, 1, 'department_changed', 'Your department was changed', 'Ask a System Administrator if you believe this is an error.', 'user', '1', 0, '2026-08-17 13:58:00', 1),
(26, 3, 'password_reset_by_admin', 'Your password was reset', 'A System Administrator set a new password for your account. Contact them directly to receive it.', 'user', '3', 0, '2026-08-17 14:01:32', 1),
(27, 1, 'backup_completed', 'Database backup completed', 'A new encrypted backup (system-backups/pspf_edms-2026-08-17T15-10-25-744Z.sql.enc) was created and pushed to aws_s3.', 'backup', '5', 0, '2026-08-17 17:10:29', 1),
(28, 10, 'department_changed', 'Your department was changed', 'Ask a System Administrator if you believe this is an error.', 'user', '10', 1, '2026-08-18 14:38:55', 1),
(29, 10, 'mfa_updated', 'MFA was disabled for your account', 'Contact your System Administrator if you believe this is an error.', 'user', '10', 1, '2026-08-18 15:41:21', 1),
(30, 11, 'department_changed', 'Your department was changed', 'Ask a System Administrator if you believe this is an error.', 'user', '11', 0, '2026-08-19 21:33:03', 1),
(31, 1, 'backup_completed', 'Database backup completed', 'A new encrypted backup (system-backups/pspf_edms-2026-08-19T20-39-49-755Z.sql.enc) was created and pushed to local.', 'backup', '6', 0, '2026-08-19 22:39:50', 1),
(32, 10, 'backup_completed', 'Database backup completed', 'A new encrypted backup (system-backups/pspf_edms-2026-08-19T20-39-49-755Z.sql.enc) was created and pushed to local.', 'backup', '6', 1, '2026-08-19 22:39:50', 1),
(33, 4, 'approval_pending', 'Approval required: CS-2026-3386', '\"Rider_Employment_Agreement.docx\" is awaiting your review (step \"Manager review\").', 'document', '23', 0, '2026-08-19 23:45:11', 1),
(34, 4, 'password_reset_by_admin', 'Your password was reset', 'A System Administrator set a new password for your account. Contact them directly to receive it.', 'user', '4', 0, '2026-08-20 00:50:38', 1),
(35, 1, 'backup_completed', 'Database backup completed', 'A new encrypted backup (system-backups/pspf_edms-2026-08-20T17-19-51-370Z.sql.enc) was created and pushed to aws_s3.', 'backup', '7', 0, '2026-08-20 19:19:55', 1),
(36, 10, 'backup_completed', 'Database backup completed', 'A new encrypted backup (system-backups/pspf_edms-2026-08-20T17-19-51-370Z.sql.enc) was created and pushed to aws_s3.', 'backup', '7', 0, '2026-08-20 19:19:55', 1);

-- --------------------------------------------------------

--
-- Table structure for table `otp_codes`
--

CREATE TABLE `otp_codes` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `channel` enum('sms','email') NOT NULL,
  `purpose` enum('login_mfa','password_reset','email_verify') NOT NULL,
  `code_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `consumed_at` datetime DEFAULT NULL,
  `attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `otp_codes`
--

INSERT INTO `otp_codes` (`id`, `user_id`, `channel`, `purpose`, `code_hash`, `expires_at`, `consumed_at`, `attempts`, `created_at`, `company_id`) VALUES
(1, 2, 'email', 'login_mfa', 'ecb1f5ff6e08e4a2bddda0a71a90e56abd09f9984dbabe09cd0b004ecde1e71a', '2026-08-15 22:27:00', NULL, 0, '2026-08-15 22:22:00', 1),
(2, 2, 'email', 'login_mfa', '9a7fc1bf7205e87ee80a301f28411ed4ae10baf01e3d5d42dadf17a79688cb8a', '2026-08-15 22:35:25', NULL, 0, '2026-08-15 22:30:25', 1),
(3, 2, 'email', 'login_mfa', '2706f68e75381532967ca7f1e2f9519ed488ba624107db6042cc055d5b7fb15e', '2026-08-16 00:01:33', NULL, 0, '2026-08-15 23:56:33', 1),
(4, 6, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-16 03:24:50', '2026-08-16 03:15:12', 0, '2026-08-16 03:12:54', 1),
(5, 5, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-16 03:30:00', '2026-08-16 03:20:13', 0, '2026-08-16 03:19:46', 1),
(6, 2, 'email', 'login_mfa', 'cb6b95c69d785c7f0c27343eb3e5f8ee3990740de03812cbd24e076b749d0999', '2026-08-16 04:00:09', '2026-08-16 03:55:44', 0, '2026-08-16 03:55:09', 1),
(7, 2, 'email', 'login_mfa', '4be6749154343923e753b1978048fad0e60d2e92297dae6e7ade129d2e611fd4', '2026-08-16 19:42:35', '2026-08-16 19:38:03', 0, '2026-08-16 19:37:35', 1),
(8, 2, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-17 11:06:02', '2026-08-17 10:56:24', 0, '2026-08-17 10:55:46', 1),
(9, 9, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-17 11:19:03', '2026-08-17 11:09:25', 0, '2026-08-17 11:08:53', 1),
(10, 2, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-17 11:24:35', '2026-08-17 11:15:05', 0, '2026-08-17 11:14:26', 1),
(11, 2, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-17 12:20:47', '2026-08-17 12:11:16', 0, '2026-08-17 12:10:32', 1),
(12, 2, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-17 13:43:52', '2026-08-17 13:34:32', 0, '2026-08-17 13:33:34', 1),
(13, 10, 'sms', 'login_mfa', '0902d1837dde92f7551f0722df455c4d5379a6cb58aeff49b3e657aa56476fe0', '2026-08-17 14:54:46', NULL, 0, '2026-08-17 14:49:46', 1),
(14, 10, 'sms', 'login_mfa', '6dae793ba770f07988901437d23203d3dfac2ccdf6bd06a2110a8f937b278b87', '2026-08-17 14:59:31', NULL, 0, '2026-08-17 14:54:31', 1),
(15, 10, 'sms', 'login_mfa', 'e88911375f4d3b11dc5456a65471d5521f4c57edae181b7309642bf253b22a34', '2026-08-17 16:41:28', '2026-08-17 16:37:02', 0, '2026-08-17 16:36:28', 1),
(16, 10, 'sms', 'login_mfa', '38f37eb42ae937b1ccd39bbb04e18146e7616fef3a056288480bd8c79c6fcda1', '2026-08-17 18:50:04', NULL, 0, '2026-08-17 18:45:04', 1),
(17, 10, 'email', 'login_mfa', '60dbee05d00306c85164c7df2d58022a2969914e6f4215b830ff354a0deb09a3', '2026-08-17 21:00:31', NULL, 0, '2026-08-17 20:55:31', 1),
(18, 10, 'email', 'login_mfa', '14899952f6a1b4270d711c6d28bde05952832cbb46deaf1b6c3c88a06785740d', '2026-08-17 21:01:25', NULL, 0, '2026-08-17 20:56:25', 1),
(19, 10, 'email', 'login_mfa', '4abfdd099627d8114855aa5bd816f844ca26d9fc242a4caa696bae2c2b0c4a7d', '2026-08-17 21:02:24', '2026-08-17 20:58:10', 0, '2026-08-17 20:57:24', 1),
(20, 10, 'email', 'login_mfa', '93585b1378fbbd1530b50bce8051532c37b782946b58e0e956f38f4f1c4ba12c', '2026-08-17 21:13:11', NULL, 0, '2026-08-17 21:08:11', 1),
(21, 9, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-18 11:22:25', '2026-08-18 11:17:52', 0, '2026-08-18 11:17:25', 1),
(22, 5, 'email', 'login_mfa', '481f6cc0511143ccdd7e2d1b1b94faf0a700a8b49cd13922a70b5ae28acaa8c5', '2026-08-18 12:31:00', '2026-08-18 12:26:04', 0, '2026-08-18 12:26:00', 1),
(23, 5, 'email', 'login_mfa', '481f6cc0511143ccdd7e2d1b1b94faf0a700a8b49cd13922a70b5ae28acaa8c5', '2026-08-18 12:31:43', '2026-08-18 12:26:46', 0, '2026-08-18 12:26:43', 1),
(24, 10, 'sms', 'login_mfa', 'd853fec0e8f635a6f564c233318139c118f6ee13825a86d3a7b71f57c40c0e43', '2026-08-18 15:26:55', '2026-08-18 15:22:17', 0, '2026-08-18 15:21:55', 1),
(25, 2, 'sms', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-19 22:00:05', '2026-08-19 21:50:33', 0, '2026-08-19 21:50:05', 1),
(26, 2, 'email', 'login_mfa', '7a9263597d70ef5805492196fec123c2f8b380b26b45adfcea608c72d4b27d7c', '2026-08-20 12:05:51', NULL, 0, '2026-08-20 12:00:51', 1),
(27, 2, 'email', 'login_mfa', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-08-20 12:11:16', '2026-08-20 12:02:53', 0, '2026-08-20 12:01:16', 1),
(29, 13, 'email', 'login_mfa', '34bda45d8d9b18bb4afdaec0087341ac19f7d029a90c125d0dbcc8dca0df124c', '2026-08-20 19:23:34', '2026-08-20 19:19:13', 0, '2026-08-20 19:18:34', 3);

-- --------------------------------------------------------

--
-- Table structure for table `platform_admins`
--

CREATE TABLE `platform_admins` (
  `id` int(10) UNSIGNED NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(190) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `is_owner` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_locked` tinyint(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `last_login_at` datetime DEFAULT NULL,
  `last_login_ip` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `platform_admins`
--

INSERT INTO `platform_admins` (`id`, `full_name`, `email`, `password_hash`, `is_owner`, `is_active`, `is_locked`, `failed_login_attempts`, `last_login_at`, `last_login_ip`, `created_at`, `updated_at`) VALUES
(1, 'DocSecore Bootstrap Admin', 'admin@docsecure.co.sz', '$2a$12$e7r1E4LHJh68l8rmzZJGUu04M7cWZTz3bqMKvpI.oK0vEOsA14Day', 1, 1, 0, 0, '2026-08-20 18:39:02', '::1', '2026-08-20 16:52:02', '2026-08-20 18:39:02');

-- --------------------------------------------------------

--
-- Table structure for table `platform_admin_audit_log`
--

CREATE TABLE `platform_admin_audit_log` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `platform_admin_id` int(10) UNSIGNED DEFAULT NULL,
  `action` varchar(60) NOT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL,
  `detail` varchar(500) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `platform_admin_audit_log`
--

INSERT INTO `platform_admin_audit_log` (`id`, `platform_admin_id`, `action`, `company_id`, `detail`, `ip_address`, `created_at`) VALUES
(1, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:53:35'),
(2, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:54:12'),
(3, 1, 'company.create', 2, 'Acme Corp', '::1', '2026-08-20 16:54:13'),
(4, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:56:36'),
(5, 1, 'admin_user.create', 2, 'admin@acme.test', '::1', '2026-08-20 16:56:37'),
(6, 1, 'license.issue', 2, 'trial, expires 2026-09-19T14:56:37.318Z', '::1', '2026-08-20 16:56:37'),
(7, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:57:02'),
(8, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:57:32'),
(9, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 16:57:51'),
(10, 1, 'license.issue', 2, 'trial, expires 2026-09-19T14:57:51.808Z', '::1', '2026-08-20 16:57:51'),
(11, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:12:04'),
(12, 1, 'license.issue', 1, 'enterprise, expires 2027-08-20T15:12:04.841Z', '::1', '2026-08-20 17:12:05'),
(13, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:23:43'),
(14, 1, 'license.issue', 2, 'trial, expires 2026-08-20T15:23:46.716Z', '::1', '2026-08-20 17:23:43'),
(15, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:24:33'),
(16, 1, 'license.issue', 2, 'standard, expires 2027-08-20T15:24:33.739Z', '::1', '2026-08-20 17:24:33'),
(17, 1, 'company.status', 2, 'suspended', '::1', '2026-08-20 17:24:34'),
(18, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:24:48'),
(19, 1, 'company.status', 2, 'active', '::1', '2026-08-20 17:24:49'),
(20, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:27:24'),
(21, 1, 'branding.update', 2, 'theme', '::1', '2026-08-20 17:27:24'),
(22, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 17:55:26'),
(23, 1, 'company.create', 3, 'Veldex Logistics', '::1', '2026-08-20 18:00:21'),
(24, 1, 'auth.login', NULL, NULL, '::1', '2026-08-20 18:39:02'),
(25, 1, 'admin_user.create', 3, 'veldex@test.com', '::1', '2026-08-20 18:40:42'),
(26, 1, 'license.issue', 3, 'trial, expires 2026-09-19T16:40:56.272Z', '::1', '2026-08-20 18:41:15');

-- --------------------------------------------------------

--
-- Table structure for table `platform_admin_sessions`
--

CREATE TABLE `platform_admin_sessions` (
  `id` char(36) NOT NULL,
  `platform_admin_id` int(10) UNSIGNED NOT NULL,
  `refresh_token_hash` char(64) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `platform_admin_sessions`
--

INSERT INTO `platform_admin_sessions` (`id`, `platform_admin_id`, `refresh_token_hash`, `user_agent`, `ip_address`, `expires_at`, `revoked_at`, `created_at`) VALUES
('5fe8f261-717b-4dac-a9be-65373360b732', 1, '335cc7dcced7eca5ab20769c667e18d6bee7411ec0753bf4c73102655a9e477d', 'curl/8.18.0', '::1', '2026-08-27 16:57:02', NULL, '2026-08-20 16:57:02'),
('60815309-0966-4c70-add1-edb13bc471a8', 1, '9eadb942c5940fb02308c99a244d5ec2ec31c522cf00230028609a5258797f92', 'curl/8.18.0', '::1', '2026-08-27 17:12:04', NULL, '2026-08-20 17:12:04'),
('7268495d-9bec-453c-a373-983f5f01e104', 1, 'a4f37ad3a2134f6dc319d983f0ce36ce422b9f9db07936fa80a9c321f515410e', 'curl/8.18.0', '::1', '2026-08-27 16:57:51', NULL, '2026-08-20 16:57:51'),
('a46eb72d-bb19-4035-a088-714dc49c8cb9', 1, '38f540b2c23a2cdb4e6daeb1900e28bf4736edade3dd2b254f37c16cfd7cbfba', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', '2026-08-27 18:39:02', NULL, '2026-08-20 18:39:02'),
('a517bfc1-2758-4e59-a52d-e2836bf162fd', 1, 'bbf789090d856ea54c523661ec1155a9c93f3f3fa19a050e85d8c21b2455abc4', 'curl/8.18.0', '::1', '2026-08-27 16:54:12', NULL, '2026-08-20 16:54:12'),
('b1942638-7457-4a9c-baa3-4a2d5ec5afcd', 1, 'f3345644211a761de165a8e283b6361a9039788f0d31fdb18123df7bb4e49247', 'curl/8.18.0', '::1', '2026-08-27 16:53:35', NULL, '2026-08-20 16:53:35'),
('b1e092d0-7caf-455f-a12e-e143344b326d', 1, '9e5fc89baddba9a05b17dce099a72b6164755627d59c37c6181efd2e1927b637', 'curl/8.18.0', '::1', '2026-08-27 17:24:33', NULL, '2026-08-20 17:24:33'),
('b3cdc472-3e92-4d46-ba3d-f3d327de2989', 1, 'a1f5ef00e9e7657d098da53279c38005eb0036b89f6178ea124a2c1f4e76a6a6', 'curl/8.18.0', '::1', '2026-08-27 17:24:48', NULL, '2026-08-20 17:24:48'),
('baf3b267-1232-4f0d-a5e7-112a0e3f361a', 1, 'c6097e268bf609367b060a74830499d3f7450239e9fb393809b9da92bfaba650', 'curl/8.18.0', '::1', '2026-08-27 16:56:36', NULL, '2026-08-20 16:56:36'),
('bef65d3f-8cd5-4c4d-a7ed-c9585fdbd9b2', 1, '78157e1622c66b8a4b4bace0e0d61bfc6461736594478a5061a17277390559af', 'curl/8.18.0', '::1', '2026-08-27 17:23:43', NULL, '2026-08-20 17:23:43'),
('d5a69767-962a-44d1-9e9e-7c45a0ef9b37', 1, '9af5ea6d620529fcc6ebed922752ca606ef3b5040c6df5f2555564beed29fcc7', 'curl/8.18.0', '::1', '2026-08-27 17:27:23', NULL, '2026-08-20 17:27:24'),
('eff24bfb-3f9a-45ad-ab64-c45b2942e152', 1, '1f7e8c5b433888b3bc779bf1aee53ebc0bd0c0a9af2a659bc425d5a09f3d79ed', 'curl/8.18.0', '::1', '2026-08-27 16:57:32', NULL, '2026-08-20 16:57:32'),
('f7f39834-e95d-4eb1-96e1-fe5aa71aada8', 1, '287497abda76eee08bf8927090c1bba8a0b1393a5e17c6a1a39ed38cb6a74382', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', '2026-08-27 17:55:26', '2026-08-20 18:00:56', '2026-08-20 17:55:26');

-- --------------------------------------------------------

--
-- Table structure for table `retention_classes`
--

CREATE TABLE `retention_classes` (
  `id` int(10) UNSIGNED NOT NULL,
  `code` varchar(20) NOT NULL,
  `name` varchar(150) NOT NULL,
  `retention_years` smallint(5) UNSIGNED NOT NULL,
  `trigger_event` varchar(100) NOT NULL DEFAULT 'record declared final',
  `disposal_action` enum('destroy','archive','transfer_to_national_archives','review') NOT NULL DEFAULT 'review',
  `requires_records_manager_approval` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `retention_classes`
--

INSERT INTO `retention_classes` (`id`, `code`, `name`, `retention_years`, `trigger_event`, `disposal_action`, `requires_records_manager_approval`, `created_at`, `company_id`) VALUES
(1, 'RC-CLAIM-7', 'Pension claim records', 1, 'record declared final', 'transfer_to_national_archives', 1, '2026-08-15 22:00:27', 1),
(2, 'RC-CONTRIB-10', 'Contribution records', 10, 'record declared final', 'archive', 1, '2026-08-15 22:00:27', 1),
(3, 'RC-PAYOUT-7', 'Payout records', 7, 'record declared final', 'archive', 1, '2026-08-15 22:00:27', 1),
(4, 'RC-GOV-PERM', 'Governance / permanent records', 99, 'record declared final', 'review', 1, '2026-08-15 22:00:27', 1),
(6, 'SMK-1', 'Smoke Test Retention', 5, 'record declared final', 'review', 1, '2026-08-20 19:19:51', 1);

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(80) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `mfa_required` tinyint(1) NOT NULL DEFAULT 0,
  `is_system_role` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `roles`
--

INSERT INTO `roles` (`id`, `name`, `description`, `mfa_required`, `is_system_role`, `created_at`, `company_id`) VALUES
(1, 'Records Officer', 'Captures and indexes records', 0, 0, '2026-08-15 22:00:27', 1),
(2, 'Approving Manager', 'Approves claims and workflow steps', 0, 0, '2026-08-15 22:00:27', 1),
(3, 'Finance Officer', 'Handles payouts and contributions', 1, 0, '2026-08-15 22:00:27', 1),
(4, 'Records Manager', 'Owns retention schedules and ACL exceptions', 1, 1, '2026-08-15 22:00:27', 1),
(5, 'System Administrator', 'Full system configuration access', 1, 1, '2026-08-15 22:00:27', 1),
(6, 'Internal Auditor', 'Read-only access to audit trail and reports', 1, 0, '2026-08-15 22:00:27', 1),
(9, 'Records Officer', 'Captures and indexes records', 0, 0, '2026-08-20 16:54:12', 2),
(10, 'Approving Manager', 'Approves claims and workflow steps', 1, 0, '2026-08-20 16:54:13', 2),
(11, 'Finance Officer', 'Handles payouts and contributions', 1, 0, '2026-08-20 16:54:13', 2),
(12, 'Records Manager', 'Owns retention schedules and ACL exceptions', 1, 1, '2026-08-20 16:54:13', 2),
(13, 'System Administrator', 'Full system configuration access', 1, 1, '2026-08-20 16:54:13', 2),
(14, 'Internal Auditor', 'Read-only access to audit trail and reports', 1, 0, '2026-08-20 16:54:13', 2),
(15, 'Records Officer', 'Captures and indexes records', 0, 0, '2026-08-20 18:00:21', 3),
(16, 'Approving Manager', 'Approves claims and workflow steps', 1, 0, '2026-08-20 18:00:21', 3),
(17, 'Finance Officer', 'Handles payouts and contributions', 1, 0, '2026-08-20 18:00:21', 3),
(18, 'Records Manager', 'Owns retention schedules and ACL exceptions', 1, 1, '2026-08-20 18:00:21', 3),
(19, 'System Administrator', 'Full system configuration access', 1, 1, '2026-08-20 18:00:21', 3),
(20, 'Internal Auditor', 'Read-only access to audit trail and reports', 1, 0, '2026-08-20 18:00:21', 3);

-- --------------------------------------------------------

--
-- Table structure for table `role_module_permissions`
--

CREATE TABLE `role_module_permissions` (
  `role_id` int(10) UNSIGNED NOT NULL,
  `module` varchar(60) NOT NULL,
  `can_view` tinyint(1) NOT NULL DEFAULT 0,
  `can_edit` tinyint(1) NOT NULL DEFAULT 0,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `role_module_permissions`
--

INSERT INTO `role_module_permissions` (`role_id`, `module`, `can_view`, `can_edit`, `company_id`) VALUES
(1, 'approvals', 1, 1, 1),
(1, 'capture', 1, 1, 1),
(1, 'repository', 1, 1, 1),
(1, 'versions', 1, 1, 1),
(1, 'viewer', 1, 1, 1),
(2, 'approvals', 1, 1, 1),
(2, 'reports', 1, 0, 1),
(2, 'repository', 1, 0, 1),
(2, 'viewer', 1, 0, 1),
(3, 'approvals', 1, 1, 1),
(3, 'reports', 1, 0, 1),
(3, 'repository', 1, 0, 1),
(3, 'viewer', 1, 0, 1),
(4, 'audit', 1, 0, 1),
(4, 'departments', 1, 0, 1),
(4, 'permissions', 1, 1, 1),
(4, 'reports', 1, 0, 1),
(4, 'repository', 1, 1, 1),
(4, 'retention', 1, 1, 1),
(4, 'settings', 1, 0, 1),
(4, 'users', 1, 0, 1),
(4, 'versions', 1, 1, 1),
(4, 'viewer', 1, 1, 1),
(4, 'workflow', 1, 1, 1),
(5, 'approvals', 1, 1, 1),
(5, 'audit', 1, 1, 1),
(5, 'backup', 1, 1, 1),
(5, 'capture', 1, 1, 1),
(5, 'departments', 1, 1, 1),
(5, 'integrations', 1, 1, 1),
(5, 'permissions', 1, 1, 1),
(5, 'reports', 1, 1, 1),
(5, 'repository', 1, 1, 1),
(5, 'retention', 1, 1, 1),
(5, 'settings', 1, 1, 1),
(5, 'users', 1, 1, 1),
(5, 'versions', 1, 1, 1),
(5, 'viewer', 1, 1, 1),
(5, 'workflow', 1, 1, 1),
(6, 'audit', 1, 0, 1),
(6, 'reports', 1, 0, 1),
(6, 'repository', 1, 0, 1),
(6, 'viewer', 1, 0, 1),
(9, 'approvals', 1, 1, 2),
(9, 'capture', 1, 1, 2),
(9, 'repository', 1, 1, 2),
(9, 'versions', 1, 1, 2),
(9, 'viewer', 1, 1, 2),
(10, 'approvals', 1, 1, 2),
(10, 'reports', 1, 0, 2),
(10, 'repository', 1, 0, 2),
(10, 'viewer', 1, 0, 2),
(11, 'approvals', 1, 1, 2),
(11, 'reports', 1, 0, 2),
(11, 'repository', 1, 0, 2),
(11, 'viewer', 1, 0, 2),
(12, 'audit', 1, 0, 2),
(12, 'departments', 1, 0, 2),
(12, 'permissions', 1, 1, 2),
(12, 'reports', 1, 0, 2),
(12, 'repository', 1, 1, 2),
(12, 'retention', 1, 1, 2),
(12, 'settings', 1, 0, 2),
(12, 'users', 1, 0, 2),
(12, 'versions', 1, 1, 2),
(12, 'viewer', 1, 1, 2),
(12, 'workflow', 1, 1, 2),
(13, 'approvals', 1, 1, 2),
(13, 'audit', 1, 1, 2),
(13, 'backup', 1, 1, 2),
(13, 'capture', 1, 1, 2),
(13, 'departments', 1, 1, 2),
(13, 'integrations', 1, 1, 2),
(13, 'permissions', 1, 1, 2),
(13, 'reports', 1, 1, 2),
(13, 'repository', 1, 1, 2),
(13, 'retention', 1, 1, 2),
(13, 'settings', 1, 1, 2),
(13, 'users', 1, 1, 2),
(13, 'versions', 1, 1, 2),
(13, 'viewer', 1, 1, 2),
(13, 'workflow', 1, 1, 2),
(14, 'audit', 1, 0, 2),
(14, 'reports', 1, 0, 2),
(14, 'repository', 1, 0, 2),
(14, 'viewer', 1, 0, 2),
(15, 'approvals', 1, 1, 3),
(15, 'capture', 1, 1, 3),
(15, 'repository', 1, 1, 3),
(15, 'versions', 1, 1, 3),
(15, 'viewer', 1, 1, 3),
(16, 'approvals', 1, 1, 3),
(16, 'reports', 1, 0, 3),
(16, 'repository', 1, 0, 3),
(16, 'viewer', 1, 0, 3),
(17, 'approvals', 1, 1, 3),
(17, 'reports', 1, 0, 3),
(17, 'repository', 1, 0, 3),
(17, 'viewer', 1, 0, 3),
(18, 'audit', 1, 0, 3),
(18, 'departments', 1, 0, 3),
(18, 'permissions', 1, 1, 3),
(18, 'reports', 1, 0, 3),
(18, 'repository', 1, 1, 3),
(18, 'retention', 1, 1, 3),
(18, 'settings', 1, 0, 3),
(18, 'users', 1, 0, 3),
(18, 'versions', 1, 1, 3),
(18, 'viewer', 1, 1, 3),
(18, 'workflow', 1, 1, 3),
(19, 'approvals', 1, 1, 3),
(19, 'audit', 1, 1, 3),
(19, 'backup', 1, 1, 3),
(19, 'capture', 1, 1, 3),
(19, 'departments', 1, 1, 3),
(19, 'integrations', 1, 1, 3),
(19, 'permissions', 1, 1, 3),
(19, 'reports', 1, 1, 3),
(19, 'repository', 1, 1, 3),
(19, 'retention', 1, 1, 3),
(19, 'settings', 1, 1, 3),
(19, 'users', 1, 1, 3),
(19, 'versions', 1, 1, 3),
(19, 'viewer', 1, 1, 3),
(19, 'workflow', 1, 1, 3),
(20, 'audit', 1, 0, 3),
(20, 'reports', 1, 0, 3),
(20, 'repository', 1, 0, 3),
(20, 'viewer', 1, 0, 3);

-- --------------------------------------------------------

--
-- Table structure for table `system_settings`
--

CREATE TABLE `system_settings` (
  `setting_key` varchar(80) NOT NULL,
  `setting_value` varchar(500) DEFAULT NULL,
  `description` varchar(255) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `system_settings`
--

INSERT INTO `system_settings` (`setting_key`, `setting_value`, `description`, `updated_at`, `company_id`) VALUES
('active_storage_provider', 'aws_s3', 'Default cloud storage provider for new uploads', '2026-08-20 16:52:10', 1),
('backup_schedule_enabled', 'false', 'Run an automatic nightly database backup', '2026-08-20 16:52:10', 1),
('backup_schedule_hour', '2', 'Hour of day (0-23, server local time) the automatic nightly backup runs', '2026-08-20 16:52:10', 1),
('bulk_export_limit', '500', 'Block bulk export above this many records without override', '2026-08-20 16:52:10', 1),
('confidential_reason_required', 'true', 'Confidential records require a stated reason to open', '2026-08-20 16:52:10', 1),
('redact_bank_numbers', 'true', 'Mask bank account numbers for non-Finance roles', '2026-08-20 16:52:10', 1),
('storage_capacity_bytes', '107374182400', 'Total provisioned storage capacity in bytes, shown on the Dashboard (default 100 GB)', '2026-08-20 16:52:10', 1),
('watermark_downloads', 'true', 'Watermark every download with user and timestamp', '2026-08-20 16:52:10', 1);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int(10) UNSIGNED NOT NULL,
  `staff_number` varchar(40) DEFAULT NULL,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(190) NOT NULL,
  `phone_number` varchar(30) DEFAULT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `role_id` int(10) UNSIGNED NOT NULL,
  `department_id` int(10) UNSIGNED DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_locked` tinyint(1) NOT NULL DEFAULT 0,
  `failed_login_attempts` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `mfa_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `email_verified_at` datetime DEFAULT NULL,
  `last_login_at` datetime DEFAULT NULL,
  `last_login_ip` varchar(45) DEFAULT NULL,
  `password_changed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `staff_number`, `full_name`, `email`, `phone_number`, `password_hash`, `role_id`, `department_id`, `is_active`, `is_locked`, `failed_login_attempts`, `mfa_enabled`, `email_verified_at`, `last_login_at`, `last_login_ip`, `password_changed_at`, `created_at`, `updated_at`, `company_id`) VALUES
(1, NULL, 'Test Officer', 'officer@pspf.test', '555-0100', '$2a$10$74puz0qNPo5Um3iheLjKUu2ko5s9uKrYLd.VrzuncMavbAWUw31R6', 1, 4, 1, 0, 0, 0, NULL, '2026-08-20 19:18:49', '::1', '2026-08-16 02:01:08', '2026-08-15 22:01:19', '2026-08-20 19:18:49', 1),
(2, NULL, 'Test Manager', 'manager@pspf.test', NULL, '$2a$10$74puz0qNPo5Um3iheLjKUu2ko5s9uKrYLd.VrzuncMavbAWUw31R6', 5, 1, 1, 0, 0, 1, NULL, '2026-08-20 19:16:46', '::1', '2026-08-15 22:01:20', '2026-08-15 22:01:20', '2026-08-20 19:16:46', 1),
(3, NULL, 'Lockout Test', 'lockout@pspf.test', NULL, '$2a$12$0dK7AYaLvAm/Rp/oSQvjH.INAgnq3KtWi3P/QkdfdPgc5mOpFyLPu', 1, 1, 1, 0, 0, 0, NULL, '2026-08-15 22:31:44', '::1', '2026-08-17 14:01:32', '2026-08-15 22:31:29', '2026-08-20 16:52:03', 1),
(4, NULL, 'Test Manager (Approving)', 'approver@pspf.test', NULL, '$2a$10$74puz0qNPo5Um3iheLjKUu2ko5s9uKrYLd.VrzuncMavbAWUw31R6', 2, NULL, 1, 0, 0, 0, NULL, '2026-08-20 11:20:23', '::1', '2026-08-20 00:50:38', '2026-08-16 02:20:33', '2026-08-20 16:52:03', 1),
(5, NULL, 'Test Records Manager', 'recmanager@pspf.test', NULL, '$2a$10$o.Jm21RFDsKI3V2YaGUrSOHslrSGJdNFa/Qln6rwRzMM8YIYWOjZu', 4, NULL, 1, 0, 0, 1, NULL, '2026-08-18 12:26:46', '::1', '2026-08-16 03:10:55', '2026-08-16 03:10:55', '2026-08-20 16:52:03', 1),
(6, NULL, 'Test Auditor', 'auditor@pspf.test', NULL, '$2a$10$o.Jm21RFDsKI3V2YaGUrSOHslrSGJdNFa/Qln6rwRzMM8YIYWOjZu', 6, NULL, 1, 0, 0, 1, NULL, '2026-08-16 22:11:14', '::1', '2026-08-16 03:10:55', '2026-08-16 03:10:55', '2026-08-20 16:52:03', 1),
(7, NULL, 'System Intake', 'system.intake@pspf.local', NULL, NULL, 1, NULL, 0, 0, 0, 0, NULL, NULL, NULL, NULL, '2026-08-16 22:54:43', '2026-08-20 16:52:03', 1),
(9, NULL, 'Test Finance Officer', 'finance@pspf.test', NULL, '$2a$12$yJz8O1xtCMJErftnleN7Y.cqA5TzxWmF0IFqx93vG9NIEKx7EBJCG', 3, 2, 1, 0, 0, 0, NULL, '2026-08-20 19:18:04', '::1', NULL, '2026-08-17 11:06:49', '2026-08-20 19:18:04', 1),
(10, NULL, 'Celimpihlo Dlamini', 'admin@test.com', '+26876908653', '$2a$12$QopoEKZOqw1Oui66Uu1QHOZ01/1GL.G.AL90Bq9E4KJwFD8dnr8oG', 5, 4, 1, 0, 0, 0, NULL, '2026-08-20 19:19:33', '::1', '2026-08-17 12:23:32', '2026-08-17 12:23:32', '2026-08-20 19:19:33', 1),
(11, NULL, 'thabiso nyamane', 'thabiso.nyamane@gmail.com', NULL, '$2a$12$drg8fC5QWWtXr7xdAYYF0OhPvsrjGEvgnMxO00DyeyyoKm7SbKWwy', 2, 3, 1, 0, 0, 0, NULL, '2026-08-19 21:33:55', '::1', '2026-08-19 21:32:53', '2026-08-19 21:32:53', '2026-08-20 16:52:03', 1),
(12, NULL, 'Acme Admin', 'admin@acme.test', NULL, '$2a$12$FLE3Qf61rxmfiiMIxi.Bd.OlnKdBdnO0O0dsRn2D.F5YG01uWISKm', 13, NULL, 1, 0, 0, 0, NULL, '2026-08-20 17:24:34', '::1', '2026-08-20 16:56:37', '2026-08-20 16:56:37', '2026-08-20 17:24:34', 2),
(13, NULL, 'Sonkhe Dlamini', 'veldex@test.com', NULL, '$2a$12$z6BytUev82wqU1ETNFYKOOs1V7YX.GkH1QK6f/1K2YDeP308V00m.', 19, NULL, 1, 0, 0, 0, NULL, '2026-08-20 19:19:13', '::1', '2026-08-20 18:40:42', '2026-08-20 18:40:42', '2026-08-20 19:19:13', 3);

-- --------------------------------------------------------

--
-- Table structure for table `user_mfa_methods`
--

CREATE TABLE `user_mfa_methods` (
  `id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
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
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `user_mfa_methods`
--

INSERT INTO `user_mfa_methods` (`id`, `user_id`, `method_type`, `secret_encrypted`, `secret_iv`, `secret_auth_tag`, `webauthn_credential_id`, `webauthn_public_key`, `backup_codes_hash_json`, `is_primary`, `is_verified`, `created_at`, `company_id`) VALUES
(7, 5, 'totp', 0x4c55584649334b54494a3245455a324b4c564d4349544c444c4e415736554254, NULL, NULL, NULL, NULL, NULL, 1, 1, '2026-08-16 19:12:29', 1),
(8, 6, 'totp', 0x4d465757345244454a4154475934434c4e55344543324435504952554f365257, NULL, NULL, NULL, NULL, NULL, 1, 1, '2026-08-16 19:27:34', 1),
(10, 2, 'totp', 0x4c4e4855513233324b4132564d3243534b525a5649535a595055345855493245, NULL, NULL, NULL, NULL, NULL, 1, 1, '2026-08-16 19:56:28', 1),
(13, 10, 'totp', 0x4b4d554549324c4c4d5a4b48495344514e5256584f535a51505655454d575a51, NULL, NULL, NULL, NULL, NULL, 1, 1, '2026-08-17 12:38:43', 1),
(14, 10, 'backup_codes', NULL, NULL, NULL, NULL, NULL, '[\"$2a$10$WplcT8v17Ka14V9fe0IQ7uhbU2vaBPgEpxWSmo0LmzUGi/Li6HFhC\",\"$2a$10$pddrneAPKUVtSoaCcLk/PONU3CW2bngXWwRvegZIojGVjgD7MIgi.\",\"$2a$10$9kf/y/Mz7tWaFtHYSJ9wiuQNlPTyYZY.B6RxEuk7nLer2V9cbTVUO\",\"$2a$10$nyp5pHkaOHmQ6.9SNIWpmO0csuQwixLEHxm6bc.0K1goPPifum/ay\",\"$2a$10$/B9IgQYbMxzfx32vca1vSuYuGNmIOJeTYz5yTYKWC6O.hT8GMNg96\",\"$2a$10$vPIiHTXIJYeUH62Z08VveuqI5fitX/7A9YPXyQ0k5pntNAK1./ZUe\",\"$2a$10$lChPIzcFWe3lfee30a0VG.ccINaIkhsNwFX.rez6iFEsmuHXhNaXK\",\"$2a$10$lmyN9bfrHuDYy4F2i1UllugXv/xZOyxpWjicT.RVClQg/F2D2pG7.\"]', 0, 1, '2026-08-17 12:38:51', 1),
(24, 9, 'totp', 0x4b5a3247515332544b55554436594a4a4e4658554b4f4251484e474547555255, NULL, NULL, NULL, NULL, NULL, 1, 0, '2026-08-20 19:18:04', 1);

-- --------------------------------------------------------

--
-- Table structure for table `user_preferences`
--

CREATE TABLE `user_preferences` (
  `user_id` int(10) UNSIGNED NOT NULL,
  `theme_mode` enum('system','light','dark') NOT NULL DEFAULT 'system',
  `density` enum('comfortable','compact') NOT NULL DEFAULT 'comfortable',
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `user_preferences`
--

INSERT INTO `user_preferences` (`user_id`, `theme_mode`, `density`, `updated_at`, `company_id`) VALUES
(1, 'dark', 'comfortable', '2026-08-20 16:52:11', 1),
(2, 'system', 'comfortable', '2026-08-20 16:52:11', 1),
(10, 'light', 'comfortable', '2026-08-20 16:52:11', 1);

-- --------------------------------------------------------

--
-- Table structure for table `user_sessions`
--

CREATE TABLE `user_sessions` (
  `id` char(36) NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `refresh_token_hash` char(64) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `mfa_satisfied` tinyint(1) NOT NULL DEFAULT 0,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `user_sessions`
--

INSERT INTO `user_sessions` (`id`, `user_id`, `refresh_token_hash`, `user_agent`, `ip_address`, `mfa_satisfied`, `expires_at`, `revoked_at`, `created_at`, `company_id`) VALUES
('03483297-ee89-4d39-b8e1-4d30cfdb4d68', 1, 'c2c4762f0f2a22f2f81e650a5b849202714e60225f242266d269e69447e8c2e9', 'curl/8.18.0', '::1', 0, '2026-08-23 14:55:08', NULL, '2026-08-16 14:55:08', 1),
('075defd0-4312-4736-9281-d9d26feff00d', 1, '3a57ce6991add1d110bfe961c94adbf823fe5ebb8a3f6d767ef3a9f304f4bf8d', 'curl/8.18.0', '::1', 0, '2026-08-22 22:33:54', NULL, '2026-08-15 22:33:54', 1),
('0c0f5df1-cf7e-4c73-b3b3-0d95fcfafb74', 4, '97cb6da81ac488806b52e64056adfebb7bc67715e79ccad8bec9d4f577bc9dff', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 14:57:26', '2026-08-18 14:59:05', '2026-08-18 14:57:26', 1),
('0cc56978-87f9-432e-b947-75928533e13a', 10, 'cdf2e7f4810a03521f46ca345b87895dd39c8676d1bb840a26a7c333227fb367', 'curl/8.18.0', '::1', 1, '2026-08-24 14:50:33', NULL, '2026-08-17 14:50:33', 1),
('1075399c-d5f6-44e5-87b7-e69cfbb44ac7', 10, '34ade7f474be8fbdff889753cbe1f6491a2bf6ad4a72222e1f5100050c773924', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-25 15:22:17', '2026-08-18 17:11:55', '2026-08-18 15:22:17', 1),
('124c7d3c-442d-4074-8498-73d6d3f41309', 5, '1b63e71651410294c8a5b7897ccd403c15ebfa1e5da1e8fdd6f639dac1c48899', 'curl/8.18.0', '::1', 1, '2026-08-25 12:26:46', NULL, '2026-08-18 12:26:46', 1),
('1579788d-39e3-4568-af59-23b9c7683c94', 4, 'cc10c5ad97df55a5659c330b838fef40e7a9802d6fa6f4ac7bb49327a11b3305', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-24 11:04:31', '2026-08-17 11:07:45', '2026-08-17 11:04:31', 1),
('157da38c-77be-4032-8742-03fc179b8a54', 9, '0b91cda84c3727986e448e676f222420f4df2f02d7bce9c2968d6ea5dbea9462', 'curl/8.18.0', '::1', 1, '2026-08-25 11:17:52', NULL, '2026-08-18 11:17:52', 1),
('15bff8d0-5261-4a1c-b2b2-83319cc42aa5', 12, '2acd914790dcf490ca6f7a77cc5ebb6f33d6e8464b36bdb87f1da1511870b606', 'curl/8.18.0', '::1', 0, '2026-08-27 17:10:08', '2026-08-20 17:24:34', '2026-08-20 17:10:09', 2),
('16d65a88-89ca-42a6-9539-0459f1bb132a', 10, 'ab7d1c3f3942d220aa4e95d016ecf9ae7d5308985c64fc053c5ad3dd4e3fb0ed', 'curl/8.18.0', '::1', 0, '2026-08-26 13:17:59', NULL, '2026-08-19 13:17:59', 1),
('1e91b86c-398c-4a86-91a4-c60fc9cb1c03', 1, 'ad54e35886c494fe9583441ebeb3c094beccd857ca0b3d886a6ea4b6854d6fa0', 'curl/8.18.0', '::1', 0, '2026-08-25 12:28:38', NULL, '2026-08-18 12:28:38', 1),
('1f4bd123-8cac-4707-8f57-aca5ddb5958c', 10, '9766195b43824b493acd90f2a3760ea2faec38d0a04a76fa74646e5481a2a4b5', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 11:11:35', NULL, '2026-08-20 11:11:35', 1),
('1f6b901d-d609-4ba1-8afd-a640b3dad484', 2, '61e83c0276b31f1b1ff1a14ab0fdd2067114e0be0834f06f698ebfd6368a3ca5', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-26 21:50:33', '2026-08-20 00:50:58', '2026-08-19 21:50:33', 1),
('202d0298-13a0-4e9b-8b8d-6685344595f2', 10, '3339927b195c467c0a43b9039e4a18b6149c6bfb4493ada9d4a740e0edb72847', 'curl/8.18.0', '::1', 0, '2026-08-26 13:16:48', NULL, '2026-08-19 13:16:48', 1),
('205f9f45-e6e8-4c83-b410-d9ba8b8e9078', 1, 'aec29f6fb95199491de865f93f1b42d87ffea0e27532b0342e2db388660b8c92', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-22 22:21:20', NULL, '2026-08-15 22:21:20', 1),
('2289741a-8d0c-41b5-ab50-3179fddaa486', 2, '04f7072d702fab4938f80034368751d23008b45c7eddd145d5da45566df33b41', 'curl/8.18.0', '::1', 0, '2026-08-23 04:20:11', NULL, '2026-08-16 04:20:11', 1),
('235ba160-d36c-47e1-bc93-b9e3f33aba79', 1, '89a8135433bc02c7d269698e6ef843f2d4c3d29d48305475c755158ca4e68b2e', 'curl/8.18.0', '::1', 0, '2026-08-23 22:11:00', NULL, '2026-08-16 22:11:00', 1),
('25051dbe-0b3f-47af-bce4-6ef5227e0481', 2, '345991464e73ec65011c8d131a75c1612356d17bee3a5e80b19851c7601ec7b7', 'curl/8.18.0', '::1', 1, '2026-08-24 00:51:24', NULL, '2026-08-17 00:51:24', 1),
('271b5a82-248e-4b9b-a4c4-cbb1204a3da1', 10, '1bf34af412c178754bba48585b37da711e03fd48b5fca745f027b3427ca3f295', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 21:27:59', '2026-08-17 21:28:20', '2026-08-17 21:27:59', 1),
('2937fe24-8551-4bc0-8e5b-587577c243e9', 1, 'e0021326ca9897cce718fc65ccf6202e6fb8029ae9536b3583b7b9f2759a0b75', 'curl/8.18.0', '::1', 0, '2026-08-23 02:26:24', NULL, '2026-08-16 02:26:24', 1),
('2c62e79f-92c1-4f09-9e83-10791e784dd9', 4, '2117701e49e2115408c51c32da74b7f7683aeb501e18709765c6b73c3e157ed1', 'curl/8.18.0', '::1', 0, '2026-08-26 13:19:14', '2026-08-20 00:50:38', '2026-08-19 13:19:14', 1),
('2c8bf377-cec6-4d09-b7b8-528f484e1685', 1, 'a97e8bc49c688ef54c58d23425bded2ad88eed9b419e00c5fafba4c273a43eba', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 14:59:27', '2026-08-16 15:26:55', '2026-08-16 14:59:27', 1),
('2d827354-b378-4a9f-8c96-ae1cab2ab9b7', 1, '7d9a4fea1dd324ee8909c5c41173cfa5ff75b29078cee39cee892c3cedcba9cd', 'curl/8.18.0', '::1', 0, '2026-08-22 23:21:04', NULL, '2026-08-15 23:21:04', 1),
('2fb59611-8b06-4a98-ae1f-5a0533911388', 1, '78e5c323db8bc0c8174f3da22cfc3fe715f9baa51bfb8a7e33e2c0055c0a69de', 'curl/8.18.0', '::1', 0, '2026-08-23 22:10:44', NULL, '2026-08-16 22:10:44', 1),
('343e8957-4169-404f-ae54-d0807a2e31c4', 1, '7bc9e6151f65786bfb0f1dc77842f9b0ac2c94a740a99df0c2b764d2db6ec4b3', 'curl/8.18.0', '::1', 0, '2026-08-23 14:53:07', NULL, '2026-08-16 14:53:07', 1),
('34aa0962-26b4-4ec3-adc0-203fc6e2432f', 10, '54c97ea4b5b3615becfe206d9ffb6a97c85c9d31f28d47c8efc5279bf20a160e', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-25 13:58:23', '2026-08-18 14:49:15', '2026-08-18 13:58:23', 1),
('35533bf6-a137-4a6d-a9bb-9ff8e453a6ed', 1, '1fc61348c1821f01ef119076aa931e3f7a586bc3b85cd1c8ca8afcc386e009a0', 'curl/8.18.0', '::1', 0, '2026-08-25 12:28:25', NULL, '2026-08-18 12:28:25', 1),
('3663b69c-88de-4020-b804-55dab7026e6e', 10, 'bdd8de6a5bbb63e1902fb859d9ef2bce32d3135b79e22fedc125014b00a65b6d', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 21:29:10', NULL, '2026-08-17 21:29:10', 1),
('36ac7925-dedc-4010-ae2e-3dfc9da077c9', 1, 'c8369c490690056cbe0149e75524b7620bd7391e6b47627e76086ae3349104b0', 'curl/8.18.0', '::1', 0, '2026-08-25 11:18:26', NULL, '2026-08-18 11:18:26', 1),
('3ad08560-3d4e-4a9b-bc20-2a7105c3d5d3', 10, 'c693c0b011c36cf6b81f8395746987567a210dedcd2cd76344d12a33ef8b3d7f', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 00:59:58', NULL, '2026-08-20 00:59:58', 1),
('3d060209-291d-4367-861e-a1290b6dfa91', 1, '5060ce5697230ca2ea91e2c53e53e00a97df789de1df4dbe6565785d55e99c62', 'curl/8.18.0', '::1', 0, '2026-08-23 22:02:02', NULL, '2026-08-16 22:02:02', 1),
('3d17ad33-a494-4462-9bf2-4e242ea6617a', 1, '057bf5d66444a649f2f39818696d1609d8d90aa949283d7340ca6c52adcc568f', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 00:04:36', '2026-08-16 00:09:40', '2026-08-16 00:04:36', 1),
('3eca264e-561c-43e6-9113-becdefd08913', 2, '08724792aad8f4989b9bdff6584d10b7e1d551e041316049749b53306174efee', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 13:34:32', NULL, '2026-08-17 13:34:32', 1),
('40e9c334-28c8-44aa-983f-376536d30ccc', 10, '0180d7557acf5ff36b931b65cc80bb6754fda4669892a8e769d947e1260cea0c', 'curl/8.18.0', '::1', 1, '2026-08-24 14:54:16', NULL, '2026-08-17 14:54:16', 1),
('46149fa8-6340-4f73-b008-364cf879182a', 1, '30560c90f7907f65d3bf81030c1e7e726193f8711a22bb64eb7a2d2994342037', 'curl/8.18.0', '::1', 0, '2026-08-22 23:21:24', NULL, '2026-08-15 23:21:24', 1),
('48f56303-9998-44a6-b150-5fc1db0e8515', 1, 'f66a25ff88be9d121ef70764bedd9d475d98b285ed3721bf5ca5f345a67e5926', 'curl/8.18.0', '::1', 0, '2026-08-24 01:03:17', NULL, '2026-08-17 01:03:17', 1),
('4a28c8dc-301a-4eae-a6aa-7f02ee1b6846', 1, '15e360aecae68e042fef798747b11c97ee55db437437e1cdd42b5a73242ce1aa', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 22:16:02', NULL, '2026-08-16 22:16:02', 1),
('4ccb9e2b-7b25-4a34-baee-eadd7e5d8e6d', 1, 'e04b245346e5e3a49b1b5edb72e35c3a4d2af601fea4459c437843a1c77a5d84', 'curl/8.18.0', '::1', 0, '2026-08-22 22:35:05', NULL, '2026-08-15 22:35:05', 1),
('4e8867de-31a7-481f-998f-564d5e2548ff', 10, '83cf0bc8b27bc7af4df5eaf942ec4ab4f25145adbe4865137dc02da60718e7dc', 'curl/8.18.0', '::1', 0, '2026-08-27 19:19:33', NULL, '2026-08-20 19:19:33', 1),
('50789bf7-f37c-4ed8-96f0-c18b3882d365', 1, '316169de0e79127a8fe11ccb27cb25cab21c0c92ddd2f86fbc8aed6ab19d907f', 'curl/8.18.0', '::1', 0, '2026-08-23 23:06:57', NULL, '2026-08-16 23:06:57', 1),
('516a9fc0-f379-4349-9247-464e29d9b3d3', 1, '501b5008184afad6e70eecc1f6e74e6e576a474129bbc534da8bc1c12cf26b71', 'curl/8.18.0', '::1', 0, '2026-08-23 14:54:44', NULL, '2026-08-16 14:54:44', 1),
('5395df5c-6985-434a-809a-9353584d24a2', 2, '263c8541f44d872a27a2f43a583e25956e8bf6b391e62c8dc0ae521a02b719a9', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 03:55:44', '2026-08-16 14:58:59', '2026-08-16 03:55:44', 1),
('544471b9-c44e-4b0a-9ff3-51e64f7538b6', 2, 'a713aef3138be5754fa6903c3b3fd207d24351ec4af3c545e2455d248c330663', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 00:27:02', '2026-08-16 01:58:25', '2026-08-16 00:27:02', 1),
('5902453d-f09a-4e9c-a0dd-67e9bd34c358', 2, 'cf2c863a61bb872e46eba9796432e5eac6675c845458a3b8c5e59bb40abfa4fb', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 12:11:16', '2026-08-17 12:25:24', '2026-08-17 12:11:16', 1),
('5a4306cc-1b2d-44e4-b9d4-dbc7c8767d36', 1, 'c5045e5353e932e03d8792c9c9409f87cc882f630593f95edbd9e6b2681975a3', 'curl/8.18.0', '::1', 0, '2026-08-22 23:22:26', NULL, '2026-08-15 23:22:26', 1),
('5d6bda0e-2661-41f0-8991-2267661ee9e5', 1, '14ccddc44a67fbb1965d995a0d313af597acf2e0ed1a79220b044ea0d914b7ff', 'curl/8.18.0', '::1', 0, '2026-08-26 13:19:14', NULL, '2026-08-19 13:19:14', 1),
('5e2d6411-c4a4-4bb0-a2ab-15bf7a651ec7', 1, 'ace80e45ab9fc73b504f25fcfa2ea9f33c24fc40fce41a26289c2de467a44e41', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 02:02:07', '2026-08-16 02:04:39', '2026-08-16 02:02:07', 1),
('5ea76294-41b4-42db-aa88-04285d2cbfba', 4, '7e9cf44a6ffd1bda2baaddbd61aa60b1435651abce118a50acaab1d575cd9c22', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 02:21:26', '2026-08-16 02:26:02', '2026-08-16 02:21:26', 1),
('60414dfb-189b-45a6-8382-cdfc16a890da', 10, '6ec538eee7f81a7052e57a7e22a98610a55413c34295ee1cfc62ca26e9e82144', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 20:58:10', '2026-08-17 21:07:10', '2026-08-17 20:58:10', 1),
('627a9f9a-cfd7-461e-96f6-1899e4f2ffb0', 10, 'd517e28411474526a908985d21739e5957216a6e84858dce856dead5c21e1606', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-25 13:46:43', '2026-08-18 13:49:44', '2026-08-18 13:46:43', 1),
('6313c189-1168-4786-82ed-6a016c572d1a', 10, 'b419fd110a3098f1b162dd6006b8b02f85b7bab7383b6479954ee8f235c14703', 'curl/8.18.0', '::1', 0, '2026-08-26 12:51:39', NULL, '2026-08-19 12:51:39', 1),
('65158c6d-a161-4b62-97d2-93dee00e334d', 1, '5ba43cdf878b15f56143f95c8b09c6547f30759fbda5bf157ea699af780b73c1', 'curl/8.18.0', '::1', 0, '2026-08-27 17:26:48', NULL, '2026-08-20 17:26:48', 1),
('65433d6d-26d8-41f2-9a24-6119945aa333', 6, 'eb18bd59f303af685dc12ee30249919ac591cc848b9697ca214a83bfd4abd9c4', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:30:14', '2026-08-16 22:16:00', '2026-08-16 19:30:14', 1),
('65c314d3-8c98-413b-85f6-a7d609114cfd', 2, '55565b14d88dd960a7fe70d5f64a2dac454799c5fad9240995aca368f1f39db2', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 03:50:43', '2026-08-16 03:54:24', '2026-08-16 03:50:43', 1),
('65c7a9b6-1655-4b03-9b1b-04122a6a150b', 2, '0d6a557a9e2308e8bc7331c055af4984557cae8286168144d538304e674af266', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-27 12:02:53', '2026-08-20 12:19:12', '2026-08-20 12:02:53', 1),
('680e971d-4e55-4d87-9040-0d3eec3e9bfc', 10, '6a9a65789e40812c4ba0fb143460134cbbea56d627304f15c3c785d41223b21c', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-25 11:15:22', NULL, '2026-08-18 11:15:22', 1),
('6929afbc-6a23-4582-8a49-31740c825337', 1, '94d42aa458b9941ac6234f059bd47cacf8d6e4e932c2f6692ae48dd14b273331', 'curl/8.18.0', '::1', 0, '2026-08-23 00:46:29', NULL, '2026-08-16 00:46:29', 1),
('6a628b71-869f-4754-a719-be203a445773', 2, 'b87fddd3429e9d5113511e119ebc4bd54b847ee19086b00b9cfa77d20bd89544', 'curl/8.18.0', '::1', 0, '2026-08-23 14:52:11', NULL, '2026-08-16 14:52:11', 1),
('6b619f22-875c-4bb5-b233-633a32430176', 9, '3812f34a41ceb0ea74c4be41bfdf7e7531995a2450d88ec6100941b723933bd0', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 11:09:25', '2026-08-17 11:13:16', '2026-08-17 11:09:25', 1),
('6c132e1b-3365-460e-993e-771a27d82087', 2, '5e292dbafbf5ad7e457404800421828d5c9b9e2d49f8f00cd2dbdffb2cdc8414', 'curl/8.18.0', '::1', 0, '2026-08-23 14:56:06', NULL, '2026-08-16 14:56:06', 1),
('6c2a83d6-e856-4203-928f-9225122431aa', 6, '46fb31956b47de0f3c884205cc7101bbc48b984ef6ab60f28248f11aafdb99da', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 03:15:12', '2026-08-16 03:19:35', '2026-08-16 03:15:12', 1),
('6d6bb588-ab64-4749-8684-99e44e249180', 1, '9e652d122666542cf94ee7a5f2fe2d0a5e0789f405f3b6a067276958484a73ba', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 03:24:07', '2026-08-16 03:24:38', '2026-08-16 03:24:07', 1),
('6e03928d-4d5d-42f0-a072-04cfc3cd1bed', 1, '2f0669fd8563590537a1767ef14446c01d99a7880108e8bac4d614785cc1c650', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-22 23:12:27', '2026-08-15 23:50:07', '2026-08-15 23:12:27', 1),
('74014d32-897a-4d83-96d0-9ed81ae20358', 2, '6831fb94922b1c55232ebdcc927627cc51e9e3946fedfe66904b35a3cea41aac', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 18:52:13', '2026-08-16 19:11:48', '2026-08-16 18:52:13', 1),
('747d54c2-da87-45eb-a8b2-14537bfadec7', 1, 'bb300f252f2e91dfd0f8071648e4a51620d4e8fee57f1bdca7f746bf73ae75bf', 'curl/8.18.0', '::1', 0, '2026-08-22 22:01:32', NULL, '2026-08-15 22:01:32', 1),
('7a1720a0-0d0e-4e24-851f-d8118333a434', 4, '6aebd7d230dc2beb8b988c634fbe37ee31c6c4795ba1d5669a086cd278104343', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 00:51:20', '2026-08-20 00:54:45', '2026-08-20 00:51:20', 1),
('7b66d386-3c9b-4766-948f-0f905c4f77f9', 1, 'c518a5b311e496540356ade7b7279e3c8a81a61ba4fc3106955b7756102cba6f', 'curl/8.18.0', '::1', 0, '2026-08-23 17:17:29', NULL, '2026-08-16 17:17:29', 1),
('7c925a5a-c069-46f8-af9d-4bd2ac8e11b3', 1, '27867c6dfd22b20e98190bc2ca55bcbc871a015356de7856e63aa0542d783bed', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 13:51:04', '2026-08-18 13:51:39', '2026-08-18 13:51:04', 1),
('7ca3c9b5-9bd5-4623-9b98-c3cd0c8b34a8', 4, '9f829ab8e57933f12ead6de27b84fabbfe231a6fa923602ec20a68efb1d48abf', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 14:49:37', '2026-08-18 14:50:34', '2026-08-18 14:49:37', 1),
('7e89f9c5-a2e6-419c-8d81-2de59d6e4c71', 13, 'd75e04636c35702d0cafb03eb10958b1d499b6aff3cd95f7592ca0e7f218896a', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-27 19:19:13', NULL, '2026-08-20 19:19:13', 3),
('7f6a6e2f-2827-40ad-8cb1-47da2253aa6b', 1, 'fd49c1ce4da93dcaa6827a09bef4a97bc121a70c59adb2f581071f3e3c6af5f6', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 12:21:01', NULL, '2026-08-20 12:21:01', 1),
('81598b5d-701f-4c09-b2d5-b959c5c706b5', 4, 'd47ee149a0ff55cd2371ad52d8ae9d86db97c69e2329d52875d7215b20b45e55', 'curl/8.18.0', '::1', 0, '2026-08-26 12:51:40', '2026-08-20 00:50:38', '2026-08-19 12:51:40', 1),
('823e4c87-0c60-4003-9865-6709090cb6f0', 2, '2c05ac0ef3d4d651e801007a452aa7be6c7ba172c9486c0692c3a3afecc17912', 'curl/8.18.0', '::1', 0, '2026-08-23 14:54:44', NULL, '2026-08-16 14:54:44', 1),
('82d0e49d-6faf-48ef-8c6a-56afb958ea2e', 5, '2a168cb8e5d1a85623bd4d3516883a362f4825eb8406892729477f6b3aa95847', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 03:20:13', '2026-08-16 03:23:42', '2026-08-16 03:20:13', 1),
('858885ff-b6b6-4ccb-b143-733604982533', 1, '84ea36aad54bcc850cbc42265d57ed691978316d8adbc5906aa1a4d3ada41456', 'curl/8.18.0', '::1', 0, '2026-08-25 12:25:29', NULL, '2026-08-18 12:25:29', 1),
('8703b25a-4656-4835-ba2f-257882f52f25', 4, 'd58c8e6a8d0f25044051e44aed3d65c88cffb5e90b57ab3a60f4e579fe3d96ac', 'curl/8.18.0', '::1', 0, '2026-08-23 23:07:32', '2026-08-20 00:50:38', '2026-08-16 23:07:32', 1),
('8716e719-2d28-4eac-9ca4-94ab29918b0c', 5, '6057209cd5aee0c353e2cb0cbb2bb36c8c14d3964d57098ca96cc57c5a763dec', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:13:00', '2026-08-16 19:15:48', '2026-08-16 19:13:00', 1),
('878c439c-c354-4e6c-8ab5-926995c3d0ca', 4, '83c6806aa373b5e0f1ef689f851ca0f555c9489e3ad65beb3eeeb6406f204cc3', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 03:24:40', '2026-08-20 00:50:38', '2026-08-16 03:24:40', 1),
('8a07f441-0942-4196-9d58-225a6a21a960', 4, '3b4fc21a816e62c5b03c89cdde42781d5e1f9ced02d737beeab0e3f5892a4f39', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 00:58:25', '2026-08-20 00:59:36', '2026-08-20 00:58:25', 1),
('8c336c27-b41f-4719-9c25-8d13f662f53a', 2, 'c587264251f9b8deab1b774741fb8b3e1f32f5dda7c05cdda0d51d8e22f7abcb', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 00:09:57', NULL, '2026-08-16 00:09:57', 1),
('8e408e3a-293c-42fa-a25c-919ed7dd0ab9', 2, 'e15ff88facf327518c23d8c0e21d4e8ea161c7a616e76c0d48c030c1f582bbaf', 'curl/8.18.0', '::1', 0, '2026-08-23 17:14:01', NULL, '2026-08-16 17:14:01', 1),
('8e83d88c-56f6-4d73-8bca-a878cdfa6ccb', 1, '6b98d940bf439ab0e0ca4df87669c5a2432b99d9927bcb1a27b75d56ee542e3d', 'curl/8.18.0', '::1', 0, '2026-08-23 00:47:18', NULL, '2026-08-16 00:47:18', 1),
('8ec03828-1437-4452-9fe2-12c41bdcd35d', 10, 'cefd63d7e0021400f6271b49d418bfc6f057ea6486a06da5059f0ee12ab8af1e', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 16:37:02', NULL, '2026-08-17 16:37:02', 1),
('92db11d5-28cc-43da-a7df-7b1936252fec', 2, 'f78df8466ef100fb46da5117fb7151dae0be6cb98a51162344101a073930a454', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 18:45:15', '2026-08-16 18:51:02', '2026-08-16 18:45:15', 1),
('9362d194-d016-4680-a5c8-44fc68a2d339', 10, '5c7cb129e945cec60348fd28ff4e4842be32c4b236721fb284a5ce41aef50803', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-26 13:12:44', '2026-08-19 21:33:30', '2026-08-19 13:12:44', 1),
('93adbc74-2e2c-4ca8-b778-862619156e3e', 1, '8f718bc5f95010e085ef9b6ee85ec9350cd3cbf393a651fb7fd3476bf0e7bb1b', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0', '::1', 0, '2026-08-22 23:41:50', NULL, '2026-08-15 23:41:50', 1),
('9a1cf50b-bcc5-405d-a46e-071499add836', 1, 'faaa0b4ddbcd56954230c5d6f0bb32f8cd68707386409b7ede2431b41a305133', 'curl/8.18.0', '::1', 0, '2026-08-25 12:28:07', NULL, '2026-08-18 12:28:07', 1),
('9a35bf37-278c-4946-8301-2c8ee5479f8f', 10, '4c6d86be2e38a1ad43f8371fdcc973dfa3d906c7dd1ae5d1b38b4e50f53193e4', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 00:55:00', '2026-08-20 00:58:00', '2026-08-20 00:55:00', 1),
('9a88e0ef-ac5d-46c7-aceb-8615989a5dba', 2, 'd1b9bd3bb3cc70b9763b82c482544cf526f174220f26054f5425b71bb23e1887', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:38:03', '2026-08-20 18:41:57', '2026-08-16 19:38:03', 1),
('9b0fd72d-aeb5-49b4-b474-5a37fe75858c', 2, '269bad58f1f56e579b67c27d98bfdf9cc758dd5ae6343db3928cbca0b44dec35', 'curl/8.18.0', '::1', 0, '2026-08-27 17:22:43', NULL, '2026-08-20 17:22:43', 1),
('9f5e3964-52b3-46bb-a49d-b2c7742a8e2e', 10, '846d6e2f04555ba7e0221c10c598cd97376c37617262f568b5dfb5e64fa873e4', 'curl/8.18.0', '::1', 1, '2026-08-25 12:25:10', NULL, '2026-08-18 12:25:10', 1),
('a1f14968-7435-4651-b650-9c9233cce3f5', 6, '8864dffe5f4461f9b20adc7308269491b60d418d43bbe3774aac585ad2eb3a16', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:28:17', '2026-08-16 19:29:36', '2026-08-16 19:28:17', 1),
('a7f5a20d-a2b8-44e9-ad94-266681790d45', 1, 'c51c969520558d6465d0ab64974296cf0c8710a79a1c0650cb7723ccbc0fae7e', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 17:15:26', '2026-08-19 13:12:20', '2026-08-18 17:15:26', 1),
('a955311c-0fa2-4993-b229-faf35e262994', 1, '559b800584da6d5910194cc16b2ad01ea26eebcd1af4c89ae9b5ee2a954942be', 'curl/8.18.0', '::1', 0, '2026-08-23 21:46:13', NULL, '2026-08-16 21:46:13', 1),
('ae4b3922-18b0-4e4e-ba51-bf06fd415bda', 5, '945cfd958085becfba0704f66ad3243bdc53cc66e288d77f578dd62242c83d72', 'curl/8.18.0', '::1', 1, '2026-08-25 12:26:04', NULL, '2026-08-18 12:26:04', 1),
('af9eb4d2-ba80-49c8-9b07-6ba8dee8f940', 4, 'ba96d6b8d802ee2df460b2877c6c5d416d22152dd6ef65afea4e857793fe1297', 'curl/8.18.0', '::1', 0, '2026-08-23 14:53:52', '2026-08-20 00:50:38', '2026-08-16 14:53:52', 1),
('b02258e7-e160-432e-9764-cb899e9c9b8e', 12, 'f71f8f5c73d4f671175c5b85e872cc807f34d04e13581166c5be3b6fbabd0742', 'curl/8.18.0', '::1', 0, '2026-08-27 17:24:34', '2026-08-20 17:24:34', '2026-08-20 17:24:34', 2),
('b19498d8-ab19-43eb-a180-0c49bee5d2d0', 10, '8a29e7b60cf9392812e9e2308eaf20bccbedee1f15fa3dd4537223a7a3cba31c', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-25 14:53:58', '2026-08-18 14:56:53', '2026-08-18 14:53:58', 1),
('b256a98b-f721-487a-b550-2332a8bfc2f1', 5, '7a8e333f574eadf17ce22c595975fa27621dc83109a90ae215884e308a89ff35', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:16:25', '2026-08-16 19:27:18', '2026-08-16 19:16:25', 1),
('b79ec08b-1d2e-4788-a4a0-a6b84ebbd505', 1, 'd9c8b17a1e4e3118a32605ac3aea5d96ef445d11ad69c33cf748c3662d151ef4', 'curl/8.18.0', '::1', 0, '2026-08-25 12:28:54', NULL, '2026-08-18 12:28:54', 1),
('b8727a66-98cb-4dca-8acf-3caa0a7ba9e9', 4, 'eb04a4b4a42fd1034445f733d587986b84c5bc5cf6a2a7a95d1a72dd9985f136', 'curl/8.18.0', '::1', 0, '2026-08-25 12:27:24', '2026-08-20 00:50:38', '2026-08-18 12:27:24', 1),
('b8cebb47-d02f-473a-9c22-c3db7e5010b3', 1, 'eda35fc4737f77085789960803574ae37a034a7e3c0375c80d86e81973958cd0', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-22 22:34:40', NULL, '2026-08-15 22:34:40', 1),
('babea9d8-8f18-4cdd-961f-0d63aa2b4e5a', 10, '69ede623390871dbcccf8a273f597ab682a18826db097ee2eda708976516e3a3', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 18:49:12', NULL, '2026-08-17 18:49:12', 1),
('bb37fb5d-6e96-48bf-889a-67567ec21a61', 10, 'b3931fbb2cd707c01301ff87c208f8a975108623876843ce16cef89bc90ff268', 'curl/8.18.0', '::1', 0, '2026-08-26 13:18:23', NULL, '2026-08-19 13:18:23', 1),
('bbdf4069-2acc-4576-b9ed-15a31970ddd3', 1, '2fc53b4da721ceb8827c39cae0c59e87347aa9a14cfa4d4b8cac963c6ebcb7cd', 'curl/8.18.0', '::1', 0, '2026-08-23 22:10:20', NULL, '2026-08-16 22:10:20', 1),
('be01dc22-15c7-4f8d-8420-e0588835843b', 4, 'ee5f1d45b986c588a579263d096dbf9e41c59c0d338549110069bc4f57b5a9f6', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-24 11:21:16', '2026-08-17 11:29:50', '2026-08-17 11:21:16', 1),
('bf43689f-265e-4fea-86e5-8bcd098b695e', 1, '9714abdfdf1596c096e184ffc4fa1858b18fcd3723747dd05c3d3a9d4e1bbdcb', 'curl/8.18.0', '::1', 0, '2026-08-23 22:03:35', NULL, '2026-08-16 22:03:35', 1),
('c31717f8-9f61-4dc8-9006-368dbcf93b87', 1, '1708b6f47ba448af8851c5b2801ed43a31d738cd78308b54cbaa2d72278332b9', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 02:26:04', '2026-08-16 03:12:31', '2026-08-16 02:26:04', 1),
('c33f6672-e3f2-49ce-9d67-0349c6d0ee4d', 10, '1c0c23c90af90b031ab006efed99eabca5eb11355230dd790259e0e399e00f6a', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 12:48:54', '2026-08-17 13:31:01', '2026-08-17 12:48:54', 1),
('c397f198-4f0c-4aa5-8c52-84a02f143d13', 1, '8e45960181acb2aa66f45619da384eaebe7521ff4406fe141e52e2748f612d69', 'curl/8.18.0', '::1', 0, '2026-08-26 12:49:21', NULL, '2026-08-19 12:49:21', 1),
('c5807e1a-5b7d-4e57-a584-9493f7f5cab4', 2, '3e9d836b2749f09c9f3f3be73cc31e146237bb4d2d03b7b3ad55685015b3835b', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 15:27:40', NULL, '2026-08-16 15:27:40', 1),
('ccdc7a8b-f0ca-402e-b8e4-3e9aef682614', 2, 'af1aacfc6cbaefcbd88809ed518d8445afa14b792f78af273f7404ac44cef02f', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:49:47', NULL, '2026-08-16 19:49:47', 1),
('cdbd705d-97ad-4b4e-bd01-a6479ad54511', 4, '964e3ea54859f64a5d86639b8a65ca159a041cd53586aea089a36292217a651f', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 13:50:04', '2026-08-18 13:50:43', '2026-08-18 13:50:04', 1),
('ce444ff7-0dae-4554-99f7-380f3ac1cbf8', 1, '4f582494bacb317a4fcb3f16a1fba88db6e85a3787372d6d213ad4702fa928bd', 'curl/8.18.0', '::1', 0, '2026-08-25 12:29:39', NULL, '2026-08-18 12:29:39', 1),
('cf30591b-cbec-4010-9587-4809420d79d7', 2, '94ca9dc4403ddf2473b5d84f16f24070360bbb93354a2bce477dcd547062cd1a', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 19:56:53', NULL, '2026-08-16 19:56:53', 1),
('cf7bc88c-f850-4b5b-8b08-9f6150cf0a49', 1, '0dcb5a04fd6315067cd6a2a2a6738094f9a7a07636cb99298c38a50c32333a56', 'curl/8.18.0', '::1', 0, '2026-08-27 19:18:49', NULL, '2026-08-20 19:18:49', 1),
('cf8af87f-7b96-4533-abd1-221ffd4878c7', 1, '97cbf75e97a1446137d23c55aaff38db530938bbb4c91538445292c013c73969', 'curl/8.18.0', '::1', 0, '2026-08-23 02:23:14', NULL, '2026-08-16 02:23:14', 1),
('d0a072a2-4701-4b74-84e3-853c93f26d59', 1, 'ff812bb3141e18bfe8df33807ccd74822c8c18c07319879a9fd978499957f9c2', 'curl/8.18.0', '::1', 0, '2026-08-24 00:58:09', NULL, '2026-08-17 00:58:09', 1),
('d1636b6a-cb15-4b4f-8055-1cfb03bf84c0', 1, '868faf10c8485ef2635aea2a08256bf4e3029208ad975dc4f005087cc657c1ca', 'curl/8.18.0', '::1', 0, '2026-08-22 23:22:02', NULL, '2026-08-15 23:22:02', 1),
('d19da929-011c-474b-9810-14668f371f19', 1, 'af89dccc4752009f9a7ac95fd7d42e98a3459a1820ff64272f2ccbd73853f0b2', 'curl/8.18.0', '::1', 0, '2026-08-23 22:02:02', NULL, '2026-08-16 22:02:02', 1),
('d2abd8cd-8eef-488f-9850-4120c759bb2c', 4, '545942d8240d1cda50bcf5fe584283d85689cd5c564f5256bdff00ad556564ae', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-27 11:20:23', NULL, '2026-08-20 11:20:23', 1),
('d301d328-c17a-43d1-9eff-886d5e99befa', 2, '912c57349903ce97282bc712eab5569ba0754e215fb596d299f0d9dfab1fd1e8', 'curl/8.18.0', '::1', 1, '2026-08-23 18:32:37', NULL, '2026-08-16 18:32:37', 1),
('d437c9e9-3a82-48bd-97f7-4e7c5693c3f3', 1, '344312bcd016147442d7cc2d9c24393bf8df3e173f93e0a1a082a070f3a08961', 'curl/8.18.0', '::1', 0, '2026-08-23 00:48:18', NULL, '2026-08-16 00:48:18', 1),
('d57ae113-0be2-4731-8ae1-75c24c7fe953', 4, '3b686aabb6f710291beacf6d6ee932f3c469207b243d08228dfb8d48fa192df2', 'curl/8.18.0', '::1', 0, '2026-08-23 22:11:29', '2026-08-20 00:50:38', '2026-08-16 22:11:29', 1),
('d5a0c6e1-0d10-49fa-8544-5a237dc5b94d', 1, '5ff3adda9dc74ac8aea70894f8d6a69b7d64bf7fbba4b0efb4478d9ecb0b75bf', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-22 22:50:20', NULL, '2026-08-15 22:50:20', 1),
('d6dae649-3d19-4bb7-b04e-3c3ef139a16e', 1, 'f50eaeff91480d590565099f84c1e62c61713920079f57bc672adb7e51d07811', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-23 02:05:31', '2026-08-16 02:21:16', '2026-08-16 02:05:31', 1),
('d73d92c0-ee3c-474c-9a42-920f5a282cf1', 1, '7c290128c5f61001406432c3eca5ea383b7c1c137b2e7e63bdd206ea06ce361d', 'curl/8.18.0', '::1', 0, '2026-08-25 12:24:46', NULL, '2026-08-18 12:24:46', 1),
('d7c0d867-6c00-447d-af16-64f64ea11829', 10, '3e455a9c6fc95b264d4e7c66a3888f1bbc31c7ff53f38e019c22a9ebcf4a1835', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-24 12:25:52', '2026-08-17 12:48:12', '2026-08-17 12:25:52', 1),
('db8a90c4-5f55-4bf5-a5ae-5b4b933c1ae2', 1, 'cab5772f313c39979cc5562382b61500a081fa6f46822a5c28b7075be84ed6ab', 'curl/8.18.0', '::1', 0, '2026-08-26 13:17:10', NULL, '2026-08-19 13:17:10', 1),
('dc30a641-7930-4314-9fac-b5d97b2a66b0', 2, '7704f29e2acb75751f1ab73fa322c2e80067bbe2a48b09eeffd102a85c479e53', 'curl/8.18.0', '::1', 0, '2026-08-27 17:24:49', NULL, '2026-08-20 17:24:49', 1),
('dc42fb8b-a748-4e72-950f-7d7ff14f69cd', 2, '2484afa87be082d427481c1c07921f532adef371048b28c125dc7fa0d3476568', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 10:56:24', '2026-08-17 11:03:16', '2026-08-17 10:56:24', 1),
('dd77e74b-8350-410e-9a5d-c9bd1ae86687', 5, '412b8a20ba1c15d1e0742d20bb1f1d852505dd4b9e36be041465084314a1abd0', 'curl/8.18.0', '::1', 1, '2026-08-23 19:09:51', NULL, '2026-08-16 19:09:51', 1),
('de6cf333-e660-4c7f-bedf-2a16a1b0cf49', 4, '1e5fc1e0ace3763c9a5c56e6ea21fdbe2509f6547a202fee54b002f6722f42df', 'curl/8.18.0', '::1', 0, '2026-08-25 14:58:46', '2026-08-20 00:50:38', '2026-08-18 14:58:46', 1),
('df7a39cf-3028-43d9-8384-5a5a3d0251ba', 2, 'ca6a489bedec38585de19c03946f981735b505e882a77d957e2cd27e473c1eaa', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-23 20:29:51', NULL, '2026-08-16 20:29:51', 1),
('e1c1ff4d-014f-4a51-b1b5-7670f5400229', 1, '61203f16040048e9e2b662896ae64765471ae3dd44c5b89673c1a67abea03de4', 'curl/8.18.0', '::1', 0, '2026-08-23 00:47:37', NULL, '2026-08-16 00:47:37', 1),
('e264afb4-2ba5-4413-8db6-1723f6db487b', 1, '46d9915b07edf463e997b48d4327d583bc7c5355d7381b42050a93287a5cc334', 'curl/8.18.0', '::1', 0, '2026-08-23 22:02:18', NULL, '2026-08-16 22:02:18', 1),
('e2ace459-7607-49fa-a4dd-42d97a4d3b43', 1, '7c8268ba72b663479f70298fab9b44d37a41fe031175a20756a8da744e9bfe91', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-25 14:59:35', '2026-08-18 15:20:24', '2026-08-18 14:59:35', 1),
('e2fc3fdb-5ea4-490a-bce2-2d03a47b1366', 1, '6d14608b12f04ea048da00a279736f49859282296abf81030e53461fcc03a474', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-22 23:54:47', '2026-08-15 23:56:15', '2026-08-15 23:54:47', 1),
('e79a2eb4-1365-48e7-8a09-71b8b8725636', 11, '707c27228f76676ad93fe31b986c25145218b38f51d68bd31377d09a2593f8e3', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-26 21:33:55', '2026-08-19 21:35:39', '2026-08-19 21:33:55', 1),
('ed7fda54-a887-4050-a811-78bd74b644d6', 1, '144fd7bd9e47ee5a887320f576f6cf9df9c151efd569648b93ff1c6316071680', 'curl/8.18.0', '::1', 0, '2026-08-23 02:25:33', NULL, '2026-08-16 02:25:33', 1),
('ef7b541f-3d8a-4f53-84ab-0ea1c29ee802', 2, 'e2b42b35733fbd5e6c6094177b94be3db896564e81e69d0bbbd8af125a08fa70', 'curl/8.18.0', '::1', 0, '2026-08-23 18:31:34', NULL, '2026-08-16 18:31:34', 1),
('f0bbbfba-eb8a-4bb0-939f-7edeb4387419', 1, 'ebccb1e6bfb33618f356f20b1e3a735764283632e34b4ca3ff9c8ec64c1936a0', 'curl/8.18.0', '::1', 0, '2026-08-23 00:47:03', NULL, '2026-08-16 00:47:03', 1),
('f901a632-d2e1-435f-9854-a3859c5165a7', 1, '172cb599b76c22a37ed89b45f763dc3257f02269f9661dea18018bee355d2323', 'curl/8.18.0', '::1', 0, '2026-08-23 02:07:00', NULL, '2026-08-16 02:07:00', 1),
('fa083ba3-f4bc-43f7-9825-2f5e1dea12d6', 12, 'd03a84513410c9984324aa8bff3295f2f550fd78161a527311e37a67d2c803a0', 'curl/8.18.0', '::1', 0, '2026-08-27 16:59:31', '2026-08-20 17:24:34', '2026-08-20 16:59:31', 2),
('faee58cc-4e22-4b03-8cdf-bf3b13c29838', 3, '703c6951b9e4045c1799f396195d2957f70bd1c7a063a4292f97886522fba324', 'curl/8.18.0', '::1', 0, '2026-08-22 22:31:44', '2026-08-17 14:01:32', '2026-08-15 22:31:44', 1),
('fc74098d-5fbb-43b4-bb52-41e4055c885b', 2, 'df402bb248f29e33d00ee5d1eee7c9221097a5b275e2a8e8dd7ec9d38480574b', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 1, '2026-08-24 11:15:05', '2026-08-17 11:19:28', '2026-08-17 11:15:05', 1),
('fcc5faa5-ea27-4135-a531-b85b3238b94b', 10, 'fbfbd6c86e979525e503f4caba5627c7c6a583a44e39fd6f906df2e52be6012d', 'curl/8.18.0', '::1', 0, '2026-08-26 13:18:54', NULL, '2026-08-19 13:18:54', 1),
('feb4342a-4288-45da-b899-9b21b537eea6', 1, '42b0e5c22ed7fba8d02dcc207b3f99f97ace716fb9c07679c1b7aaf29ba8fae3', 'curl/8.18.0', '::1', 0, '2026-08-23 02:06:49', NULL, '2026-08-16 02:06:49', 1),
('ff1759ce-1d1c-4683-be1d-46825f56fffd', 1, '9d310e22ef377fef155f6dcbaa5bdd55ad15a4d35cf1b94b3836c4a2ab3a4a98', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '::1', 0, '2026-08-26 21:38:26', '2026-08-19 21:47:40', '2026-08-19 21:38:26', 1);

-- --------------------------------------------------------

--
-- Table structure for table `user_social_identities`
--

CREATE TABLE `user_social_identities` (
  `id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `provider` enum('google','microsoft','active_directory') NOT NULL,
  `provider_user_id` varchar(190) NOT NULL,
  `provider_email` varchar(190) DEFAULT NULL,
  `raw_profile_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`raw_profile_json`)),
  `linked_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `workflows`
--

CREATE TABLE `workflows` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(150) NOT NULL,
  `trigger_doc_type_id` int(10) UNSIGNED DEFAULT NULL,
  `trigger_folder_id` int(10) UNSIGNED DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `workflows`
--

INSERT INTO `workflows` (`id`, `name`, `trigger_doc_type_id`, `trigger_folder_id`, `is_active`, `created_by`, `created_at`, `company_id`) VALUES
(1, 'Retirement claim assessment', NULL, NULL, 1, 2, '2026-08-16 01:53:18', 1),
(3, 'Finance Sign-off', NULL, NULL, 1, 2, '2026-08-17 10:58:38', 1),
(4, 'Claim Approval', 4, NULL, 1, 2, '2026-08-17 11:01:34', 1),
(5, 'Smoke Test Workflow', NULL, NULL, 1, 10, '2026-08-20 19:19:51', 1);

-- --------------------------------------------------------

--
-- Table structure for table `workflow_approvals`
--

CREATE TABLE `workflow_approvals` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `instance_id` bigint(20) UNSIGNED NOT NULL,
  `step_id` int(10) UNSIGNED NOT NULL,
  `approver_id` int(10) UNSIGNED NOT NULL,
  `decision` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `comment` varchar(500) DEFAULT NULL,
  `decided_at` datetime DEFAULT NULL,
  `escalated_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `workflow_approvals`
--

INSERT INTO `workflow_approvals` (`id`, `instance_id`, `step_id`, `approver_id`, `decision`, `comment`, `decided_at`, `escalated_at`, `created_at`, `company_id`) VALUES
(1, 1, 1, 1, 'approved', 'Registry check complete, documents in order.', '2026-08-16 02:19:42', NULL, '2026-08-16 01:57:43', 1),
(2, 1, 2, 4, 'approved', 'Final authorisation granted.', '2026-08-16 02:22:18', NULL, '2026-08-16 02:21:04', 1),
(3, 2, 1, 1, 'approved', 'Registry check complete', '2026-08-16 14:53:07', NULL, '2026-08-16 14:52:11', 1),
(4, 2, 2, 4, 'approved', 'Approved', '2026-08-16 14:53:52', NULL, '2026-08-16 14:53:07', 1),
(5, 3, 1, 1, 'rejected', 'Missing signature page', '2026-08-16 14:55:08', NULL, '2026-08-16 14:54:44', 1),
(6, 4, 5, 4, 'approved', NULL, '2026-08-17 11:05:16', NULL, '2026-08-17 11:02:00', 1),
(7, 5, 4, 9, 'approved', NULL, '2026-08-17 11:11:43', NULL, '2026-08-17 11:07:12', 1),
(8, 6, 5, 4, 'rejected', 'Missing supporting bank confirmation letter.', '2026-08-17 11:22:28', NULL, '2026-08-17 11:18:20', 1),
(9, 7, 5, 4, 'pending', NULL, NULL, '2026-08-17 11:23:58', '2026-08-14 11:23:51', 1),
(10, 8, 5, 4, 'pending', NULL, NULL, NULL, '2026-08-19 23:45:11', 1);

-- --------------------------------------------------------

--
-- Table structure for table `workflow_steps`
--

CREATE TABLE `workflow_steps` (
  `id` int(10) UNSIGNED NOT NULL,
  `workflow_id` int(10) UNSIGNED NOT NULL,
  `step_order` smallint(5) UNSIGNED NOT NULL,
  `step_name` varchar(150) NOT NULL,
  `role_id` int(10) UNSIGNED NOT NULL,
  `sla_days` smallint(5) UNSIGNED NOT NULL DEFAULT 2,
  `escalation_role_id` int(10) UNSIGNED DEFAULT NULL,
  `sub_workflow_id` int(10) UNSIGNED DEFAULT NULL,
  `company_id` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `workflow_steps`
--

INSERT INTO `workflow_steps` (`id`, `workflow_id`, `step_order`, `step_name`, `role_id`, `sla_days`, `escalation_role_id`, `sub_workflow_id`, `company_id`) VALUES
(1, 1, 1, 'Registry check', 1, 1, NULL, NULL, 1),
(2, 1, 2, 'Manager authorisation', 2, 2, NULL, NULL, 1),
(4, 3, 1, 'Finance sign-off', 3, 2, NULL, NULL, 1),
(5, 4, 1, 'Manager review', 2, 2, NULL, NULL, 1),
(6, 4, 2, 'Finance verification', 1, 2, NULL, 3, 1),
(7, 5, 1, 'Review', 2, 2, NULL, NULL, 1);

--
-- Indexes for dumped tables
--

--
-- Indexes for table `access_requests`
--
ALTER TABLE `access_requests`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_accreq_requester` (`requester_id`),
  ADD KEY `fk_accreq_decider` (`decided_by`),
  ADD KEY `ix_accreq_target` (`target_type`,`target_id`),
  ADD KEY `ix_accreq_status` (`status`),
  ADD KEY `ix_access_requests_company` (`company_id`);

--
-- Indexes for table `audit_log`
--
ALTER TABLE `audit_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_audit_user` (`user_id`),
  ADD KEY `ix_audit_created` (`created_at`),
  ADD KEY `ix_audit_record` (`record_type`,`record_id`),
  ADD KEY `ix_audit_log_company` (`company_id`);

--
-- Indexes for table `backups`
--
ALTER TABLE `backups`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_backup_creator` (`created_by`),
  ADD KEY `ix_backups_company` (`company_id`);

--
-- Indexes for table `capture_batches`
--
ALTER TABLE `capture_batches`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_batch_company_no` (`company_id`,`batch_no`),
  ADD KEY `fk_batch_creator` (`created_by`);

--
-- Indexes for table `capture_batch_items`
--
ALTER TABLE `capture_batch_items`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_batch_item_document` (`document_id`),
  ADD KEY `ix_batch_item_batch` (`batch_id`),
  ADD KEY `ix_capture_batch_items_company` (`company_id`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `company_code` (`company_code`),
  ADD UNIQUE KEY `custom_domain` (`custom_domain`),
  ADD KEY `fk_company_creator` (`created_by`);

--
-- Indexes for table `company_branding_history`
--
ALTER TABLE `company_branding_history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_cbh_admin` (`changed_by`),
  ADD KEY `ix_cbh_company` (`company_id`);

--
-- Indexes for table `departments`
--
ALTER TABLE `departments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_department_company_name` (`company_id`,`name`);

--
-- Indexes for table `documents`
--
ALTER TABLE `documents`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_doc_company_record_no` (`company_id`,`record_no`),
  ADD KEY `fk_doc_type` (`document_type_id`),
  ADD KEY `fk_doc_folder` (`folder_id`),
  ADD KEY `fk_doc_dept` (`department_id`),
  ADD KEY `fk_doc_retention` (`retention_class_id`),
  ADD KEY `fk_doc_owner` (`owner_id`),
  ADD KEY `fk_doc_creator` (`created_by`),
  ADD KEY `ix_doc_member` (`member_number`),
  ADD KEY `ix_doc_status` (`status`),
  ADD KEY `fk_doc_current_version` (`current_version_id`);
ALTER TABLE `documents` ADD FULLTEXT KEY `ftx_doc_title` (`title`);

--
-- Indexes for table `document_acl`
--
ALTER TABLE `document_acl`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_acl_grantor` (`granted_by`),
  ADD KEY `ix_acl_target` (`target_type`,`target_id`),
  ADD KEY `ix_acl_principal` (`principal_type`,`principal_id`),
  ADD KEY `ix_document_acl_company` (`company_id`);

--
-- Indexes for table `document_custom_fields`
--
ALTER TABLE `document_custom_fields`
  ADD PRIMARY KEY (`id`),
  ADD KEY `ix_custom_field_document` (`document_id`),
  ADD KEY `ix_document_custom_fields_company` (`company_id`);
ALTER TABLE `document_custom_fields` ADD FULLTEXT KEY `ftx_custom_field_value` (`field_value`);

--
-- Indexes for table `document_encryption_keys`
--
ALTER TABLE `document_encryption_keys`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `document_version_id` (`document_version_id`),
  ADD KEY `fk_dek_kek` (`key_encryption_key_id`),
  ADD KEY `ix_document_encryption_keys_company` (`company_id`);

--
-- Indexes for table `document_storage_objects`
--
ALTER TABLE `document_storage_objects`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_storage_object` (`provider`,`bucket_or_container`,`object_key`(255)),
  ADD KEY `ix_document_storage_objects_company` (`company_id`);

--
-- Indexes for table `document_types`
--
ALTER TABLE `document_types`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_doctype_company_name` (`company_id`,`name`),
  ADD UNIQUE KEY `uq_doctype_company_code` (`company_id`,`code`);

--
-- Indexes for table `document_versions`
--
ALTER TABLE `document_versions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_doc_version` (`document_id`,`version_no`),
  ADD KEY `fk_ver_storage` (`storage_object_id`),
  ADD KEY `fk_ver_creator` (`created_by`),
  ADD KEY `ix_document_versions_company` (`company_id`);
ALTER TABLE `document_versions` ADD FULLTEXT KEY `ftx_ocr_text` (`ocr_text`);

--
-- Indexes for table `document_workflow_instances`
--
ALTER TABLE `document_workflow_instances`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_dwi_document` (`document_id`),
  ADD KEY `fk_dwi_workflow` (`workflow_id`),
  ADD KEY `fk_dwi_step` (`current_step_id`),
  ADD KEY `fk_dwi_parent_instance` (`parent_instance_id`),
  ADD KEY `ix_document_workflow_instances_company` (`company_id`);

--
-- Indexes for table `folders`
--
ALTER TABLE `folders`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_folder_path` (`company_id`,`path`),
  ADD KEY `fk_folder_parent` (`parent_id`),
  ADD KEY `fk_folder_dept` (`department_id`),
  ADD KEY `fk_folder_retention` (`retention_class_id`),
  ADD KEY `fk_folder_creator` (`created_by`);

--
-- Indexes for table `groups`
--
ALTER TABLE `groups`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_group_company_name` (`company_id`,`name`);

--
-- Indexes for table `group_members`
--
ALTER TABLE `group_members`
  ADD PRIMARY KEY (`group_id`,`user_id`),
  ADD KEY `fk_gm_user` (`user_id`),
  ADD KEY `ix_group_members_company` (`company_id`);

--
-- Indexes for table `integrations`
--
ALTER TABLE `integrations`
  ADD PRIMARY KEY (`id`),
  ADD KEY `ix_integrations_company` (`company_id`);

--
-- Indexes for table `key_encryption_keys`
--
ALTER TABLE `key_encryption_keys`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `kek_version` (`kek_version`),
  ADD KEY `ix_key_encryption_keys_company` (`company_id`);

--
-- Indexes for table `licenses`
--
ALTER TABLE `licenses`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `license_key` (`license_key`),
  ADD KEY `fk_license_issuer` (`issued_by`),
  ADD KEY `fk_license_revoker` (`revoked_by`),
  ADD KEY `ix_license_company` (`company_id`),
  ADD KEY `ix_license_status` (`status`);

--
-- Indexes for table `license_validation_log`
--
ALTER TABLE `license_validation_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_lvl_license` (`license_id`),
  ADD KEY `ix_lvl_company` (`company_id`),
  ADD KEY `ix_lvl_checked` (`checked_at`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_notif_user` (`user_id`),
  ADD KEY `ix_notifications_company` (`company_id`);

--
-- Indexes for table `otp_codes`
--
ALTER TABLE `otp_codes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_otp_user` (`user_id`),
  ADD KEY `ix_otp_codes_company` (`company_id`);

--
-- Indexes for table `platform_admins`
--
ALTER TABLE `platform_admins`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Indexes for table `platform_admin_audit_log`
--
ALTER TABLE `platform_admin_audit_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_paal_admin` (`platform_admin_id`),
  ADD KEY `ix_paal_company` (`company_id`),
  ADD KEY `ix_paal_created` (`created_at`);

--
-- Indexes for table `platform_admin_sessions`
--
ALTER TABLE `platform_admin_sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_pasession_admin` (`platform_admin_id`);

--
-- Indexes for table `retention_classes`
--
ALTER TABLE `retention_classes`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_retention_company_code` (`company_id`,`code`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_role_company_name` (`company_id`,`name`);

--
-- Indexes for table `role_module_permissions`
--
ALTER TABLE `role_module_permissions`
  ADD PRIMARY KEY (`role_id`,`module`),
  ADD KEY `ix_role_module_permissions_company` (`company_id`);

--
-- Indexes for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD PRIMARY KEY (`setting_key`),
  ADD KEY `ix_system_settings_company` (`company_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_users_company_email` (`company_id`,`email`),
  ADD UNIQUE KEY `uq_users_company_staff_number` (`company_id`,`staff_number`),
  ADD KEY `fk_users_role` (`role_id`),
  ADD KEY `fk_users_department` (`department_id`);

--
-- Indexes for table `user_mfa_methods`
--
ALTER TABLE `user_mfa_methods`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_method` (`user_id`,`method_type`),
  ADD KEY `ix_user_mfa_methods_company` (`company_id`);

--
-- Indexes for table `user_preferences`
--
ALTER TABLE `user_preferences`
  ADD PRIMARY KEY (`user_id`),
  ADD KEY `ix_user_preferences_company` (`company_id`);

--
-- Indexes for table `user_sessions`
--
ALTER TABLE `user_sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_session_user` (`user_id`),
  ADD KEY `ix_user_sessions_company` (`company_id`);

--
-- Indexes for table `user_social_identities`
--
ALTER TABLE `user_social_identities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_provider_identity` (`company_id`,`provider`,`provider_user_id`),
  ADD KEY `fk_social_user` (`user_id`);

--
-- Indexes for table `workflows`
--
ALTER TABLE `workflows`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_wf_doctype` (`trigger_doc_type_id`),
  ADD KEY `fk_wf_folder` (`trigger_folder_id`),
  ADD KEY `fk_wf_creator` (`created_by`),
  ADD KEY `ix_workflows_company` (`company_id`);

--
-- Indexes for table `workflow_approvals`
--
ALTER TABLE `workflow_approvals`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_appr_instance` (`instance_id`),
  ADD KEY `fk_appr_step` (`step_id`),
  ADD KEY `fk_appr_user` (`approver_id`),
  ADD KEY `ix_workflow_approvals_company` (`company_id`);

--
-- Indexes for table `workflow_steps`
--
ALTER TABLE `workflow_steps`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_wf_step_order` (`workflow_id`,`step_order`),
  ADD KEY `fk_wfs_role` (`role_id`),
  ADD KEY `fk_wfs_esc_role` (`escalation_role_id`),
  ADD KEY `fk_wfs_subwf` (`sub_workflow_id`),
  ADD KEY `ix_workflow_steps_company` (`company_id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `access_requests`
--
ALTER TABLE `access_requests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_log`
--
ALTER TABLE `audit_log`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=840;

--
-- AUTO_INCREMENT for table `backups`
--
ALTER TABLE `backups`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `capture_batches`
--
ALTER TABLE `capture_batches`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT for table `capture_batch_items`
--
ALTER TABLE `capture_batch_items`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `companies`
--
ALTER TABLE `companies`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `company_branding_history`
--
ALTER TABLE `company_branding_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `departments`
--
ALTER TABLE `departments`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT for table `documents`
--
ALTER TABLE `documents`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT for table `document_acl`
--
ALTER TABLE `document_acl`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=15;

--
-- AUTO_INCREMENT for table `document_custom_fields`
--
ALTER TABLE `document_custom_fields`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `document_encryption_keys`
--
ALTER TABLE `document_encryption_keys`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=24;

--
-- AUTO_INCREMENT for table `document_storage_objects`
--
ALTER TABLE `document_storage_objects`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `document_types`
--
ALTER TABLE `document_types`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `document_versions`
--
ALTER TABLE `document_versions`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `document_workflow_instances`
--
ALTER TABLE `document_workflow_instances`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `folders`
--
ALTER TABLE `folders`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `groups`
--
ALTER TABLE `groups`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `key_encryption_keys`
--
ALTER TABLE `key_encryption_keys`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `licenses`
--
ALTER TABLE `licenses`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `license_validation_log`
--
ALTER TABLE `license_validation_log`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=37;

--
-- AUTO_INCREMENT for table `otp_codes`
--
ALTER TABLE `otp_codes`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT for table `platform_admins`
--
ALTER TABLE `platform_admins`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `platform_admin_audit_log`
--
ALTER TABLE `platform_admin_audit_log`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `retention_classes`
--
ALTER TABLE `retention_classes`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `user_mfa_methods`
--
ALTER TABLE `user_mfa_methods`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT for table `user_social_identities`
--
ALTER TABLE `user_social_identities`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `workflows`
--
ALTER TABLE `workflows`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `workflow_approvals`
--
ALTER TABLE `workflow_approvals`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `workflow_steps`
--
ALTER TABLE `workflow_steps`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `access_requests`
--
ALTER TABLE `access_requests`
  ADD CONSTRAINT `fk_access_requests_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_accreq_decider` FOREIGN KEY (`decided_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_accreq_requester` FOREIGN KEY (`requester_id`) REFERENCES `users` (`id`);

--
-- Constraints for table `audit_log`
--
ALTER TABLE `audit_log`
  ADD CONSTRAINT `fk_audit_log_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `backups`
--
ALTER TABLE `backups`
  ADD CONSTRAINT `fk_backup_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_backups_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `capture_batches`
--
ALTER TABLE `capture_batches`
  ADD CONSTRAINT `fk_batch_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_capture_batches_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `capture_batch_items`
--
ALTER TABLE `capture_batch_items`
  ADD CONSTRAINT `fk_batch_item_batch` FOREIGN KEY (`batch_id`) REFERENCES `capture_batches` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_batch_item_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_capture_batch_items_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `companies`
--
ALTER TABLE `companies`
  ADD CONSTRAINT `fk_company_creator` FOREIGN KEY (`created_by`) REFERENCES `platform_admins` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `company_branding_history`
--
ALTER TABLE `company_branding_history`
  ADD CONSTRAINT `fk_cbh_admin` FOREIGN KEY (`changed_by`) REFERENCES `platform_admins` (`id`),
  ADD CONSTRAINT `fk_cbh_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `departments`
--
ALTER TABLE `departments`
  ADD CONSTRAINT `fk_departments_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `documents`
--
ALTER TABLE `documents`
  ADD CONSTRAINT `fk_doc_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_doc_current_version` FOREIGN KEY (`current_version_id`) REFERENCES `document_versions` (`id`),
  ADD CONSTRAINT `fk_doc_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  ADD CONSTRAINT `fk_doc_folder` FOREIGN KEY (`folder_id`) REFERENCES `folders` (`id`),
  ADD CONSTRAINT `fk_doc_owner` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_doc_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  ADD CONSTRAINT `fk_doc_type` FOREIGN KEY (`document_type_id`) REFERENCES `document_types` (`id`),
  ADD CONSTRAINT `fk_documents_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_acl`
--
ALTER TABLE `document_acl`
  ADD CONSTRAINT `fk_acl_grantor` FOREIGN KEY (`granted_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_document_acl_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_custom_fields`
--
ALTER TABLE `document_custom_fields`
  ADD CONSTRAINT `fk_custom_field_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_document_custom_fields_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_encryption_keys`
--
ALTER TABLE `document_encryption_keys`
  ADD CONSTRAINT `fk_dek_kek` FOREIGN KEY (`key_encryption_key_id`) REFERENCES `key_encryption_keys` (`id`),
  ADD CONSTRAINT `fk_dek_version` FOREIGN KEY (`document_version_id`) REFERENCES `document_versions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_document_encryption_keys_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_storage_objects`
--
ALTER TABLE `document_storage_objects`
  ADD CONSTRAINT `fk_document_storage_objects_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_types`
--
ALTER TABLE `document_types`
  ADD CONSTRAINT `fk_document_types_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `document_versions`
--
ALTER TABLE `document_versions`
  ADD CONSTRAINT `fk_document_versions_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_ver_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_ver_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ver_storage` FOREIGN KEY (`storage_object_id`) REFERENCES `document_storage_objects` (`id`);

--
-- Constraints for table `document_workflow_instances`
--
ALTER TABLE `document_workflow_instances`
  ADD CONSTRAINT `fk_document_workflow_instances_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_dwi_document` FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_dwi_parent_instance` FOREIGN KEY (`parent_instance_id`) REFERENCES `document_workflow_instances` (`id`),
  ADD CONSTRAINT `fk_dwi_step` FOREIGN KEY (`current_step_id`) REFERENCES `workflow_steps` (`id`),
  ADD CONSTRAINT `fk_dwi_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`);

--
-- Constraints for table `folders`
--
ALTER TABLE `folders`
  ADD CONSTRAINT `fk_folder_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_folder_dept` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  ADD CONSTRAINT `fk_folder_parent` FOREIGN KEY (`parent_id`) REFERENCES `folders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_folder_retention` FOREIGN KEY (`retention_class_id`) REFERENCES `retention_classes` (`id`),
  ADD CONSTRAINT `fk_folders_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `groups`
--
ALTER TABLE `groups`
  ADD CONSTRAINT `fk_groups_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `group_members`
--
ALTER TABLE `group_members`
  ADD CONSTRAINT `fk_gm_group` FOREIGN KEY (`group_id`) REFERENCES `groups` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_gm_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_group_members_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `integrations`
--
ALTER TABLE `integrations`
  ADD CONSTRAINT `fk_integrations_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `key_encryption_keys`
--
ALTER TABLE `key_encryption_keys`
  ADD CONSTRAINT `fk_key_encryption_keys_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `licenses`
--
ALTER TABLE `licenses`
  ADD CONSTRAINT `fk_license_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_license_issuer` FOREIGN KEY (`issued_by`) REFERENCES `platform_admins` (`id`),
  ADD CONSTRAINT `fk_license_revoker` FOREIGN KEY (`revoked_by`) REFERENCES `platform_admins` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `license_validation_log`
--
ALTER TABLE `license_validation_log`
  ADD CONSTRAINT `fk_lvl_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_lvl_license` FOREIGN KEY (`license_id`) REFERENCES `licenses` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_notifications_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `otp_codes`
--
ALTER TABLE `otp_codes`
  ADD CONSTRAINT `fk_otp_codes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_otp_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `platform_admin_audit_log`
--
ALTER TABLE `platform_admin_audit_log`
  ADD CONSTRAINT `fk_paal_admin` FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_paal_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `platform_admin_sessions`
--
ALTER TABLE `platform_admin_sessions`
  ADD CONSTRAINT `fk_pasession_admin` FOREIGN KEY (`platform_admin_id`) REFERENCES `platform_admins` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `retention_classes`
--
ALTER TABLE `retention_classes`
  ADD CONSTRAINT `fk_retention_classes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `roles`
--
ALTER TABLE `roles`
  ADD CONSTRAINT `fk_roles_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `role_module_permissions`
--
ALTER TABLE `role_module_permissions`
  ADD CONSTRAINT `fk_rmp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_role_module_permissions_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD CONSTRAINT `fk_system_settings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `users`
--
ALTER TABLE `users`
  ADD CONSTRAINT `fk_users_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_users_department` FOREIGN KEY (`department_id`) REFERENCES `departments` (`id`),
  ADD CONSTRAINT `fk_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`);

--
-- Constraints for table `user_mfa_methods`
--
ALTER TABLE `user_mfa_methods`
  ADD CONSTRAINT `fk_mfa_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_mfa_methods_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `user_preferences`
--
ALTER TABLE `user_preferences`
  ADD CONSTRAINT `fk_prefs_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_preferences_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `user_sessions`
--
ALTER TABLE `user_sessions`
  ADD CONSTRAINT `fk_session_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_sessions_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `user_social_identities`
--
ALTER TABLE `user_social_identities`
  ADD CONSTRAINT `fk_social_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_social_identities_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `workflows`
--
ALTER TABLE `workflows`
  ADD CONSTRAINT `fk_wf_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_wf_doctype` FOREIGN KEY (`trigger_doc_type_id`) REFERENCES `document_types` (`id`),
  ADD CONSTRAINT `fk_wf_folder` FOREIGN KEY (`trigger_folder_id`) REFERENCES `folders` (`id`),
  ADD CONSTRAINT `fk_workflows_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `workflow_approvals`
--
ALTER TABLE `workflow_approvals`
  ADD CONSTRAINT `fk_appr_instance` FOREIGN KEY (`instance_id`) REFERENCES `document_workflow_instances` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_appr_step` FOREIGN KEY (`step_id`) REFERENCES `workflow_steps` (`id`),
  ADD CONSTRAINT `fk_appr_user` FOREIGN KEY (`approver_id`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_workflow_approvals_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);

--
-- Constraints for table `workflow_steps`
--
ALTER TABLE `workflow_steps`
  ADD CONSTRAINT `fk_wfs_esc_role` FOREIGN KEY (`escalation_role_id`) REFERENCES `roles` (`id`),
  ADD CONSTRAINT `fk_wfs_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  ADD CONSTRAINT `fk_wfs_subwf` FOREIGN KEY (`sub_workflow_id`) REFERENCES `workflows` (`id`),
  ADD CONSTRAINT `fk_wfs_workflow` FOREIGN KEY (`workflow_id`) REFERENCES `workflows` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_workflow_steps_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
