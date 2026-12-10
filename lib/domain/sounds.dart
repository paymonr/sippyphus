/// The sounds Sippyphus ships, in the order they are listed everywhere.
enum AppSound {
  bloop('Bloop'),
  drip('Drip'),
  glug('Glug'),
  gulp('Gulp'),
  plip('Plip'),
  pop('Pop');

  const AppSound(this.displayName);

  final String displayName;

  String get storageName => name;

  /// Path under `assets/`, as audio asset sources expect it.
  String get assetPath => 'sounds/$name.wav';

  /// The sound stored as [s], or null when [s] names no sound.
  static AppSound? fromStorageName(String? s) {
    for (final v in values) {
      if (v.name == s) return v;
    }
    return null;
  }
}
