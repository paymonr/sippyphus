import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('main manifest does not request INTERNET', () {
    expect(manifest.contains('android.permission.INTERNET'), isFalse);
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
