import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Matches import or export directives that pull in networking.
final _network = RegExp(
  r'''^\s*(import|export)\s+['"](package:http/|package:ota_update/|dart:io['"])''',
  multiLine: true,
);

bool usesNetwork(String source) => _network.hasMatch(source);

void main() {
  test('detects networking imports and re-exports', () {
    expect(usesNetwork("import 'package:http/http.dart' as http;"), isTrue);
    expect(usesNetwork("import 'dart:io';"), isTrue);
    expect(usesNetwork("export 'package:ota_update/ota_update.dart';"), isTrue);
    expect(usesNetwork("export 'dart:io' show HttpClient;"), isTrue);
    expect(usesNetwork("import 'package:path/path.dart';"), isFalse);
    expect(
      usesNetwork("import 'package:http_parser/http_parser.dart';"),
      isFalse,
    );
  });

  test('only lib/update/ may import or export networking packages', () {
    final offenders = <String>[];
    for (final f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.startsWith('lib/update/')) {
        continue;
      }
      if (usesNetwork(f.readAsStringSync())) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });
}
