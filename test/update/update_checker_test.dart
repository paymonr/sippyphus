import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sippyphus/update/update_checker.dart';
import 'package:sippyphus/update/version.dart';

final releaseJson = File('test/update/fixtures/release.json').readAsStringSync();

void main() {
  late http.Request? seen;

  UpdateChecker checker(String current, {int status = 200, String? body}) =>
      UpdateChecker(
        client: MockClient((req) async {
          seen = req;
          return http.Response(body ?? releaseJson, status);
        }),
        current: AppVersion.tryParse(current)!,
      );

  test('newer release returned', () async {
    final r = await checker('1.0.0').check();
    expect(r!.version.toString(), '1.2.0');
    expect(seen!.url.toString(), 'https://api.github.com/repos/paymonr/sippyphus/releases/latest');
    expect(seen!.headers['User-Agent'], 'Sippyphus/1.0.0');
    expect(seen!.headers['Accept'], 'application/vnd.github+json');
  });

  test('same or older → null', () async {
    expect(await checker('1.2.0').check(), isNull);
    expect(await checker('1.3.0').check(), isNull);
  });

  test('HTTP error throws', () async {
    expect(checker('1.0.0', status: 403).check(), throwsA(isA<UpdateCheckException>()));
    expect(checker('1.0.0', status: 404).check(), throwsA(isA<UpdateCheckException>()));
  });

  test('garbage body throws', () async {
    expect(checker('1.0.0', body: '<html>').check(), throwsA(isA<UpdateCheckException>()));
  });

  test('mistyped release JSON throws UpdateCheckException', () async {
    expect(checker('1.0.0', body: '{"tag_name":"v2.0.0","assets":"nope","body":5}').check(),
        throwsA(isA<UpdateCheckException>()));
  });

  test('network failure throws', () async {
    final c = UpdateChecker(
        client: MockClient((_) async => throw const SocketException('offline')),
        current: AppVersion.tryParse('1.0.0')!);
    expect(c.check(), throwsA(isA<UpdateCheckException>()));
  });

  group('shouldAutoCheck', () {
    final now = DateTime.utc(2026, 12, 10, 12);
    test('disabled', () => expect(shouldAutoCheck(enabled: false, lastCheckUtc: null, nowUtc: now), isFalse));
    test('never checked', () => expect(shouldAutoCheck(enabled: true, lastCheckUtc: null, nowUtc: now), isTrue));
    test('23 h ago', () => expect(shouldAutoCheck(enabled: true, lastCheckUtc: now.subtract(const Duration(hours: 23)), nowUtc: now), isFalse));
    test('24 h ago', () => expect(shouldAutoCheck(enabled: true, lastCheckUtc: now.subtract(const Duration(hours: 24)), nowUtc: now), isTrue));
  });
}
