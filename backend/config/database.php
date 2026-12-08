<?php

date_default_timezone_set('Asia/Kolkata');

$servername = 'gateway01.us-west-2.prod.aws.tidbcloud.com';
$port       = '4000';
$username   = '3Bey1xrX2GHGMRv.root';
$password   = 'U9exWEC2b7VTL4RE';
$db         = 'employee_management';

$options = [
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::MYSQL_ATTR_SSL_CA => '/etc/ssl/certs/ca-certificates.crt',
    PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT => true
];

try {
    $con = new PDO(
        "mysql:host={$servername};port={$port};dbname={$db};charset=utf8mb4",
        $username,
        $password,
        $options
    );

} catch (PDOException $e) {
    error_log('Database connection failed: ' . $e->getMessage());

    http_response_code(500);

    echo json_encode([
        'status' => 'error',
        'message' => 'Database connection failed.'
    ]);

    exit;
}