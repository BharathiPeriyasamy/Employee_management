<?php

date_default_timezone_set('Asia/Kolkata');

$servername =  '127.0.0.1';
$port       =  '3306';
$username   =  'root';
$password   =  '';
$db         =  'employee_management';

try {
    $con = new PDO(
        "mysql:host={$servername};port={$port};dbname={$db};charset=utf8mb4",
        $username,
        $password,
        [PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]   // rows as ['name' => ...], no duplicate number keys
    );
} catch (PDOException $e) {
    error_log('Database connection failed: ' . $e->getMessage());
    exit;
}
