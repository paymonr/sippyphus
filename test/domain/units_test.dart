import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/units.dart';

void main() {
  group('formatVolume', () {
    test('ml under a litre', () => expect(formatVolume(250, VolumeUnit.ml), '250 ml'));
    test('whole litre', () => expect(formatVolume(1000, VolumeUnit.ml), '1 L'));
    test('two decimals', () => expect(formatVolume(1250, VolumeUnit.ml), '1.25 L'));
    test('trailing zero trimmed', () => expect(formatVolume(2500, VolumeUnit.ml), '2.5 L'));
    test('zero', () => expect(formatVolume(0, VolumeUnit.ml), '0 ml'));
    test('fl oz one decimal', () => expect(formatVolume(250, VolumeUnit.flOz), '8.5 fl oz'));
    test('fl oz whole', () => expect(formatVolume(2366, VolumeUnit.flOz), '80 fl oz'));
  });

  group('parseAmountInput', () {
    test('fl oz rounds to whole ml', () {
      expect(parseAmountInput('8', VolumeUnit.flOz, minMl: 1, maxMl: 5000), 237);
    });
    test('ml', () {
      expect(parseAmountInput('300', VolumeUnit.ml, minMl: 1, maxMl: 5000), 300);
    });
    test('comma decimal and whitespace accepted', () {
      expect(parseAmountInput(' 2,5 ', VolumeUnit.flOz, minMl: 1, maxMl: 5000), 74);
    });
    for (final bad in ['', 'abc', '0', '-5', '99999', '1e3x', '9' * 400]) {
      test('rejects "$bad"', () {
        expect(parseAmountInput(bad, VolumeUnit.ml, minMl: 1, maxMl: 5000), isNull);
      });
    }
  });

  test('storage names round-trip', () {
    expect(VolumeUnit.ml.storageName, 'ml');
    expect(VolumeUnit.flOz.storageName, 'floz');
    expect(VolumeUnit.fromStorageName('floz'), VolumeUnit.flOz);
    expect(() => VolumeUnit.fromStorageName('cups'), throwsArgumentError);
  });
}
