import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamilwordsearch/app_opens.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('offline opens are kept and sent together, under one ID', () async {
    final sent = <Map<String, Object>>[];
    Future<bool> offline(Map<String, Object> body) async =>
        throw const SocketException('offline');
    Future<bool> online(Map<String, Object> body) async {
      sent.add(body);
      return true;
    }

    await recordOpen(send: offline);
    await recordOpen(send: offline);
    await recordOpen(send: online);
    await recordOpen(send: online);

    expect(sent.map((b) => b['opens']), [3, 1]);
    expect(sent[0]['device_id'], matches(RegExp(r'^[a-f0-9]{32}$')));
    expect(sent[1]['device_id'], sent[0]['device_id']);
  });

  test('the version sent matches pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $kAppVersion+'),
    );
  });
}
