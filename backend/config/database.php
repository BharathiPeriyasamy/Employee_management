<?php

date_default_timezone_set('Asia/Kolkata');

// Read from environment variables (Render / TiDB); fall back to local XAMPP values.
$servername = getenv('DB_HOST') ?: '127.0.0.1';
$port       = getenv('DB_PORT') ?: '3306';
$username   = getenv('DB_USER') ?: 'root';
$password   = getenv('DB_PASS') ?: '';
$db         = getenv('DB_NAME') ?: 'employee_management';

$options = [PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC];   // rows as ['name' => ...], no duplicate number keys

// TiDB Cloud requires TLS. Set DB_SSL=true on Render to turn it on.
if (getenv('DB_SSL') === 'true') {
    $sslCaAttr = class_exists('Pdo\Mysql') ? Pdo\Mysql::ATTR_SSL_CA : PDO::MYSQL_ATTR_SSL_CA;
    $options[$sslCaAttr] = getenv('DB_SSL_CA') ?: '/etc/ssl/certs/ca-certificates.crt';
}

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
        'status'  => 'error',
        'message' => 'Database connection failed.',
        // Set DB_DEBUG=true on Render to see the real reason; remove it afterwards.
        'detail'  => getenv('DB_DEBUG') === 'true' ? $e->getMessage() : null,
    ]);
    exit;
}
