import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('updater permissions are declared', () {
    expect(manifest, contains('android.permission.INTERNET'));
    expect(manifest, contains('android.permission.REQUEST_INSTALL_PACKAGES'));
    expect(manifest, contains('sk.fourq.otaupdate.OtaUpdateFileProvider'));
  });

  test('permissions the updater plugin declares but we never use are removed', () {
    for (final p in [
      'INSTALL_PACKAGES',
      'WRITE_EXTERNAL_STORAGE',
      'ACCESS_WIFI_STATE',
      'ACCESS_NETWORK_STATE',
      'READ_EXTERNAL_STORAGE',
    ]) {
      expect(
          RegExp('android.permission.$p"\\s+tools:node="remove"').hasMatch(manifest),
          isTrue,
          reason: p);
    }
  });

  test('reminders survive reboot', () {
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifest, contains('ScheduledNotificationBootReceiver'));
    expect(manifest, contains('ScheduledNotificationReceiver'));
  });

  test('no exact-alarm permissions', () {
    expect(manifest.contains('SCHEDULE_EXACT_ALARM'), isFalse);
    expect(manifest.contains('USE_EXACT_ALARM'), isFalse);
  });
}
