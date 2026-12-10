/// Volume units. Storage is always integer millilitres; units are display only.
enum VolumeUnit {
  ml('ml'),
  flOz('floz');

  const VolumeUnit(this.storageName);

  final String storageName;

  static VolumeUnit fromStorageName(String name) => VolumeUnit.values.firstWhere(
        (u) => u.storageName == name,
        orElse: () => throw ArgumentError.value(name, 'name', 'Unknown unit'),
      );
}

/// US fluid ounce.
const double mlPerFlOz = 29.5735;

String _trim(String fixed) {
  if (!fixed.contains('.')) return fixed;
  var s = fixed.replaceFirst(RegExp(r'0+$'), '');
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}

String formatVolume(int ml, VolumeUnit unit) {
  switch (unit) {
    case VolumeUnit.ml:
      if (ml.abs() < 1000) return '$ml ml';
      return '${_trim((ml / 1000).toStringAsFixed(2))} L';
    case VolumeUnit.flOz:
      return '${_trim((ml / mlPerFlOz).toStringAsFixed(1))} fl oz';
  }
}

/// Parses user-typed amount in [unit]; returns whole ml, or null if the text
/// isn't a plain number or the result is outside [minMl]..[maxMl].
int? parseAmountInput(String text, VolumeUnit unit,
    {required int minMl, required int maxMl}) {
  final cleaned = text.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(cleaned)) return null;
  final value = double.parse(cleaned);
  if (!value.isFinite || value > 1e9) return null;
  final ml = switch (unit) {
    VolumeUnit.ml => value.round(),
    VolumeUnit.flOz => (value * mlPerFlOz).round(),
  };
  if (ml < minMl || ml > maxMl) return null;
  return ml;
}
