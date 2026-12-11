import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/marks.dart';
import 'package:sippyphus/domain/units.dart';

void main() {
  test('2500 ml goal gives 500, 1000, 1500, 2000', () {
    expect(poolMarksMl(2500, VolumeUnit.ml), [500, 1000, 1500, 2000]);
  });

  test('4000 ml goal doubles the step to 1000', () {
    expect(poolMarksMl(4000, VolumeUnit.ml), [1000, 2000, 3000]);
  });

  test('3500 ml goal keeps six marks', () {
    expect(poolMarksMl(3500, VolumeUnit.ml), [500, 1000, 1500, 2000, 2500, 3000]);
  });

  test('goal of 500 gives no marks', () {
    expect(poolMarksMl(500, VolumeUnit.ml), isEmpty);
  });

  test('fl oz goal of 2500 ml (84.5 oz) gives 16, 32, 48, 64, 80 oz in ml', () {
    expect(poolMarksMl(2500, VolumeUnit.flOz), [for (var n = 1; n <= 5; n++) (n * 16 * mlPerFlOz).round()]);
  });

  test('a 5000 ml goal never gives more than six marks', () {
    for (final unit in VolumeUnit.values) {
      expect(poolMarksMl(5000, unit).length, lessThanOrEqualTo(6));
    }
  });

  test('labels read 0.5L and 32 oz', () {
    expect(markLabel(500, VolumeUnit.ml), '0.5L');
    expect(markLabel(2000, VolumeUnit.ml), '2.0L');
    expect(markLabel((32 * mlPerFlOz).round(), VolumeUnit.flOz), '32 oz');
  });
}
