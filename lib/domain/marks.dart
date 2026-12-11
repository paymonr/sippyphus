import 'units.dart';

const _maxMarks = 6;

/// Pool's level marks, in ml, strictly below [goalMl]: every 0.5 L, or every 16 fl oz,
/// with the step doubling until there are at most six.
List<int> poolMarksMl(int goalMl, VolumeUnit unit) {
  var step = switch (unit) {
    VolumeUnit.ml => 500.0,
    VolumeUnit.flOz => 16 * mlPerFlOz,
  };
  while ((goalMl - 1) ~/ step > _maxMarks) {
    step *= 2;
  }
  return [for (var i = 1; i * step < goalMl; i++) (i * step).round()];
}

/// A mark's short label: `0.5L` or `32 oz`.
String markLabel(int ml, VolumeUnit unit) => switch (unit) {
      VolumeUnit.ml => '${(ml / 1000).toStringAsFixed(1)}L',
      VolumeUnit.flOz => '${(ml / mlPerFlOz).round()} oz',
    };
