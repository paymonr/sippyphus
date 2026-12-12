import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/fonts.dart';

const families = ['Inter', 'SpaceGrotesk', 'Fraunces', 'PlusJakartaSans', 'BricolageGrotesque', 'ZillaSlab'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pubspec declares the six font families and every listed file exists', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final f in families) {
      expect(pubspec, contains('- family: $f'), reason: f);
    }
    final assets = RegExp(r'- asset: (assets/fonts/\S+)').allMatches(pubspec).map((m) => m[1]!).toList();
    expect(assets, isNotEmpty);
    for (final a in assets) {
      expect(File(a).existsSync(), isTrue, reason: a);
    }
    for (final f in families) {
      expect(File('assets/fonts/$f/OFL.txt').existsSync(), isTrue, reason: f);
    }
  });

  test('font licences are registered', () async {
    registerFontLicences();
    final packages = <String>{};
    await for (final l in LicenseRegistry.licenses) {
      packages.addAll(l.packages);
    }
    for (final f in families) {
      expect(packages, contains(fontLicenceName[f]), reason: f);
    }
  });
}
