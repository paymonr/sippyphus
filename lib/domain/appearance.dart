/// The looks the app can wear. Deep is shown as Beaker; its stored name stays 'deep'.
enum Look {
  deep('deep', 'Beaker'),
  hill('hill', 'Hill'),
  clear('clear', 'Flask'),
  pool('pool', 'Pool'),
  ocean('ocean', 'Ocean');

  const Look(this.storageName, this.displayName);

  final String storageName;
  final String displayName;

  static Look fromStorageName(Object? s, Look fallback) => _find(values, s, fallback, (v) => v.storageName);
}

/// Whether the look is drawn light, dark, or as the phone is set.
enum BrightnessPref {
  system('system', 'Follow phone'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const BrightnessPref(this.storageName, this.displayName);

  final String storageName;
  final String displayName;

  static BrightnessPref fromStorageName(Object? s, BrightnessPref fallback) =>
      _find(values, s, fallback, (v) => v.storageName);
}

/// What the water does when a drink is logged.
enum WaterEffect {
  tide('tide', 'Tide'),
  ripple('ripple', 'Ripple'),
  bubbles('bubbles', 'Bubbles'),
  splash('splash', 'Splash'),
  wavePool('wavePool', 'Wave pool'),
  still('still', 'Still');

  const WaterEffect(this.storageName, this.displayName);

  final String storageName;
  final String displayName;

  static WaterEffect fromStorageName(Object? s, WaterEffect fallback) =>
      _find(values, s, fallback, (v) => v.storageName);
}

/// The strand of lights along the top of the screen.
enum StringLights {
  colourful('colourful', 'Colourful'),
  warmYellow('warmYellow', 'Warm yellow'),
  off('off', 'Off');

  const StringLights(this.storageName, this.displayName);

  final String storageName;
  final String displayName;

  static StringLights fromStorageName(Object? s, StringLights fallback) =>
      _find(values, s, fallback, (v) => v.storageName);
}

T _find<T>(List<T> values, Object? s, T fallback, String Function(T) name) {
  for (final v in values) {
    if (name(v) == s) return v;
  }
  return fallback;
}
