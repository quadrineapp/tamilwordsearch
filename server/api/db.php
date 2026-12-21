<?php
declare(strict_types=1);

function wsearch_json(int $status, array $body): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode($body);
    exit;
}

function wsearch_config(): array
{
    $path = __DIR__ . '/config.php';
    if (!is_file($path)) {
        wsearch_json(500, ['ok' => false, 'error' => 'config_missing']);
    }
    return require $path;
}

/// Connects, and creates the tables the first time.
function wsearch_db(array $config): PDO
{
    try {
        $pdo = new PDO(
            sprintf('mysql:host=%s;dbname=%s;charset=utf8mb4', $config['host'], $config['database']),
            $config['username'],
            $config['password'],
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
            ]
        );
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS wsearch_devices (
                device_id   VARCHAR(64) NOT NULL PRIMARY KEY,
                platform    VARCHAR(16) NULL,
                app_version VARCHAR(32) NULL,
                opens       INT         NOT NULL DEFAULT 0,
                first_seen  DATETIME    NOT NULL,
                last_seen   DATETIME    NOT NULL,
                INDEX idx_wsearch_last_seen (last_seen)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4'
        );
    } catch (PDOException $e) {
        // The message can carry credentials, so it never reaches the client.
        error_log('wsearch db failed: ' . $e->getMessage());
        wsearch_json(500, ['ok' => false, 'error' => 'db_unavailable']);
    }
    return $pdo;
}
