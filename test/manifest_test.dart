import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('main manifest does not request INTERNET', () {
    expect(manifest.contains('android.permission.INTERNET'), isFalse);
  });
}
