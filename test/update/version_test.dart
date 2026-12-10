import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/update/version.dart';

void main() {
  test('parses with and without v', () {
    expect(AppVersion.tryParse('v1.2.3').toString(), '1.2.3');
    expect(AppVersion.tryParse('1.2.3').toString(), '1.2.3');
  });
  test('ordering', () {
    expect(AppVersion.tryParse('v1.2.3')! > AppVersion.tryParse('1.2.2')!, isTrue);
    expect(AppVersion.tryParse('1.10.0')! > AppVersion.tryParse('1.9.9')!, isTrue);
    expect(AppVersion.tryParse('2.0.0')! > AppVersion.tryParse('1.99.99')!, isTrue);
    expect(AppVersion.tryParse('1.0.0') == AppVersion.tryParse('v1.0.0'), isTrue);
  });
  test('rejects anything else', () {
    for (final s in ['1.2', 'v1.2.3-beta', 'abc', '', '1.2.3.4', '1.0.99999999999999999999']) {
      expect(AppVersion.tryParse(s), isNull, reason: s);
    }
  });
}
