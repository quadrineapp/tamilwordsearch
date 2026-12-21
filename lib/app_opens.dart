// Counts app opens on our own server. Sends a random ID made on this device,
// the platform, the app version and the number of opens. Nothing else.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Keep in step with `version` in pubspec.yaml; a test checks it.
const kAppVersion = '1.0.0';

final _url = Uri.https('tamilnaduquiz.com', '/tamilwordsearch/api/open.php');

const _idKey = 'device_id';
const _pendingKey = 'pending_opens';

/// Sends [body] and reports whether the server took it.
typedef OpenSender = Future<bool> Function(Map<String, Object> body);

/// The ID this device is counted under, made on first use.
Future<String> deviceId() async {
  final prefs = await SharedPreferences.getInstance();
  var id = prefs.getString(_idKey);
  if (id == null) {
    final random = Random.secure();
    id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await prefs.setString(_idKey, id);
  }
  return id;
}

/// Counts this open. Without a connection it is kept and sent another time.
Future<void> recordOpen({OpenSender send = _post}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final opens = (prefs.getInt(_pendingKey) ?? 0) + 1;
    await prefs.setInt(_pendingKey, opens);
    final sent = await send({
      'device_id': await deviceId(),
      'platform': Platform.operatingSystem,
      'app_version': kAppVersion,
      'opens': opens,
    });
    if (sent) await prefs.remove(_pendingKey);
  } catch (_) {
    // Counting must never get in the way of the game.
  }
}

Future<bool> _post(Map<String, Object> body) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.postUrl(_url);
    request.headers.contentType = ContentType.json;
    request.add(utf8.encode(jsonEncode(body)));
    final response = await request.close().timeout(const Duration(seconds: 10));
    await response.drain<void>();
    return response.statusCode == HttpStatus.ok;
  } finally {
    client.close(force: true);
  }
}
