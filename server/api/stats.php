<?php
// Read the counts: stats.php?key=YOUR-STATS-KEY
declare(strict_types=1);

require __DIR__ . '/db.php';

$config = wsearch_config();
$expected = (string) ($config['stats_key'] ?? '');
$sent = isset($_GET['key']) && is_string($_GET['key']) ? $_GET['key'] : '';
// No key set means nobody can read, not everybody.
if ($expected === '' || !hash_equals($expected, $sent)) {
    wsearch_json(401, ['ok' => false, 'error' => 'bad_key']);
}

$pdo = wsearch_db($config);
$totals = $pdo->query(
    'SELECT COUNT(*) AS devices, COALESCE(SUM(opens), 0) AS total_opens FROM wsearch_devices'
)->fetch();
$today = $pdo->prepare('SELECT COUNT(*) FROM wsearch_devices WHERE last_seen >= ?');
$today->execute([gmdate('Y-m-d 00:00:00')]);
$recent = $pdo->query(
    'SELECT device_id, platform, app_version, opens, first_seen, last_seen
     FROM wsearch_devices ORDER BY last_seen DESC LIMIT 20'
)->fetchAll();

// Everything below came through the public open.php, so it is always escaped.
$h = static function ($value): string {
    return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
};
// Stored as UTC, shown in Indian time.
$when = static function (string $utc): string {
    return (new DateTime($utc, new DateTimeZone('UTC')))
        ->setTimezone(new DateTimeZone('Asia/Kolkata'))
        ->format('j M Y, g:i a');
};

header('Content-Type: text/html; charset=utf-8');
header('Cache-Control: no-store');
// The key is in the address, so keep it out of referrers and search engines.
header('Referrer-Policy: no-referrer');
header('X-Robots-Tag: noindex, nofollow');
?>
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tamil Word Search: Stats</title>
<style>
  body { font-family: system-ui, sans-serif; margin: 0; padding: 20px; background: #fff3d6; color: #2b1b4e; }
  .cards { display: flex; flex-wrap: wrap; gap: 12px; }
  .card { background: #fff; border-radius: 14px; padding: 14px 22px; min-width: 130px; }
  .card b { display: block; font-size: 32px; }
  .scroll { overflow-x: auto; background: #fff; border-radius: 14px; }
  table { border-collapse: collapse; width: 100%; white-space: nowrap; }
  th, td { text-align: left; padding: 10px 14px; border-bottom: 1px solid #eee; }
</style>
</head>
<body>
<h1>Tamil Word Search</h1>
<div class="cards">
  <div class="card">Devices<b><?= $h($totals['devices']) ?></b></div>
  <div class="card">App opens<b><?= $h($totals['total_opens']) ?></b></div>
  <div class="card">Active today<b><?= $h($today->fetchColumn()) ?></b></div>
</div>
<h2>Last 20 devices</h2>
<div class="scroll">
<table>
  <tr><th>Device</th><th>Platform</th><th>Version</th><th>Opens</th><th>First seen</th><th>Last seen</th></tr>
<?php foreach ($recent as $row): ?>
  <tr>
    <td><?= $h(substr($row['device_id'], 0, 8)) ?></td>
    <td><?= $h($row['platform']) ?></td>
    <td><?= $h($row['app_version']) ?></td>
    <td><?= $h($row['opens']) ?></td>
    <td><?= $h($when($row['first_seen'])) ?></td>
    <td><?= $h($when($row['last_seen'])) ?></td>
  </tr>
<?php endforeach; ?>
<?php if (!$recent): ?>
  <tr><td colspan="6">No opens yet.</td></tr>
<?php endif; ?>
</table>
</div>
<p>Times are Indian time. "Active today" starts at 5:30 am.</p>
</body>
</html>
