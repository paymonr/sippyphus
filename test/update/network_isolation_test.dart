import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only lib/update/ may import networking packages', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.startsWith('lib/update/')) continue;
      final src = f.readAsStringSync();
      if (RegExp(r'''import\s+['"](package:http/|package:ota_update/|dart:io)''').hasMatch(src)) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
