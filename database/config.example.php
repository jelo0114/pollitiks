<?php
/**
 * Pollitiks Database Configuration
 * Copy to config.php and update credentials.
 *
 * XAMPP default:
 *   DB_HOST = localhost
 *   DB_NAME = pollitiks_db
 *   DB_USER = root
 *   DB_PASS = '' (empty)
 *
 * InfinityFree:
 *   DB_HOST = sqlXXX.infinityfree.com (from control panel)
 *   DB_NAME = if0_XXXXXX_pollitiks
 *   DB_USER = if0_XXXXXX
 *   DB_PASS = (your MySQL password)
 */

define('DB_HOST', 'localhost');
define('DB_NAME', 'pollitiks_db');
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_CHARSET', 'utf8mb4');

function getDBConnection() {
    $dsn = 'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=' . DB_CHARSET;
    $options = [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ];
    return new PDO($dsn, DB_USER, DB_PASS, $options);
}
