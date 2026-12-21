<?php
// The app posts here when it is opened. Opens made while offline arrive
// together, as a count.
declare(strict_types=1);

require __DIR__ . '/db.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    wsearch_json(405, ['ok' => false, 'error' => 'post_only']);
}

$raw = file_get_contents('php://input', false, null, 0, 2048);
$body = json_decode((string) $raw, true);
$id = is_array($body) ? ($body['device_id'] ?? null) : null;
if (!is_string($id) || !preg_match('/^[a-f0-9]{32}$/', $id)) {
    wsearch_json(400, ['ok' => false, 'error' => 'bad_request']);
}

$short = static function ($value, int $max): ?string {
    return is_string($value) && $value !== '' ? substr($value, 0, $max) : null;
};
$opens = max(1, min(1000, (int) ($body['opens'] ?? 1)));
$now = gmdate('Y-m-d H:i:s');

$pdo = wsearch_db(wsearch_config());
$pdo->prepare(
    'INSERT INTO wsearch_devices
        (device_id, platform, app_version, opens, first_seen, last_seen)
     VALUES (?, ?, ?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE
        platform    = VALUES(platform),
        app_version = VALUES(app_version),
        opens       = opens + VALUES(opens),
        last_seen   = VALUES(last_seen)'
)->execute([
    $id,
    $short($body['platform'] ?? null, 16),
    $short($body['app_version'] ?? null, 32),
    $opens,
    $now,
    $now,
]);

wsearch_json(200, ['ok' => true]);
