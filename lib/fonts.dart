import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Names shown on the licence page for each bundled font family.
const fontLicenceName = {
  'Inter': 'Inter font',
  'SpaceGrotesk': 'Space Grotesk font',
  'Fraunces': 'Fraunces font',
  'PlusJakartaSans': 'Plus Jakarta Sans font',
  'BricolageGrotesque': 'Bricolage Grotesque font',
  'ZillaSlab': 'Zilla Slab font',
};

/// Adds each bundled font's SIL Open Font License to the app's licence page.
void registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final e in fontLicenceName.entries) {
      final text = await rootBundle.loadString('assets/fonts/${e.key}/OFL.txt');
      yield LicenseEntryWithLineBreaks([e.value], text);
    }
  });
}
