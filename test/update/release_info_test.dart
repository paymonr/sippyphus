import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/update/release_info.dart';

Map<String, dynamic> fixture() =>
    jsonDecode(File('test/update/fixtures/release.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('normal release', () {
    final r = parseLatestRelease(fixture())!;
    expect(r.version.toString(), '1.2.0');
    expect(r.apkUrl.toString(),
        'https://github.com/paymonr/sippyphus/releases/download/v1.2.0/sippyphus-v1.2.0.apk');
    expect(r.sha256, '3f2a7c0e9b1d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f');
    expect(r.notes, 'Better streaks.');
  });
  test('missing apk asset → null', () {
    final j = fixture()..['assets'] = [];
    expect(parseLatestRelease(j), isNull);
  });
  test('prerelease or draft → null', () {
    expect(parseLatestRelease(fixture()..['prerelease'] = true), isNull);
    expect(parseLatestRelease(fixture()..['draft'] = true), isNull);
  });
  test('bad tag → null', () {
    expect(parseLatestRelease(fixture()..['tag_name'] = 'latest'), isNull);
  });
  test('no sha line → null (unverifiable releases are never offered)', () {
    expect(parseLatestRelease(fixture()..['body'] = 'Just notes'), isNull);
  });
  test('uppercase sha accepted and lowercased', () {
    final r = parseLatestRelease(fixture()
      ..['body'] = 'SHA256: ${'AB' * 32}')!;
    expect(r.sha256, 'ab' * 32);
  });
  test('apk url must be https on github.com', () {
    final j = fixture();
    (j['assets'] as List)[1]['browser_download_url'] = 'http://evil.example/sippyphus-v1.2.0.apk';
    expect(parseLatestRelease(j), isNull);
  });

  test('oversized version number → null, not a crash', () {
    expect(parseLatestRelease(fixture()..['tag_name'] = 'v1.0.99999999999999999999'), isNull);
  });
}
