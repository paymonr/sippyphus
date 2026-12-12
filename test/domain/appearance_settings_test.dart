import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/models.dart';

Map<String, Object?> v120Settings() => {
      'unit': 'ml',
      'quickAddMl': [250, 500],
      'reminders': {'enabled': false, 'intervalHours': 2, 'start': '09:00', 'end': '21:00'},
      'autoUpdateCheck': true,
      'drinkSound': 'plip',
      'reminderSound': 'default',
    };

void main() {
  test('defaults are deep, follow phone, ripple, 3, 3, colourful', () {
    final s = AppSettings.defaults();
    expect(s.look, Look.deep);
    expect(s.brightness, BrightnessPref.system);
    expect(s.waterEffect, WaterEffect.ripple);
    expect(s.swimmers, 3);
    expect(s.floaters, 3);
    expect(s.stringLights, StringLights.colourful);
  });

  test('toJson then fromJson keeps every appearance value', () {
    final s = AppSettings.defaults().copyWith(
        look: Look.pool,
        brightness: BrightnessPref.dark,
        waterEffect: WaterEffect.splash,
        swimmers: 0,
        floaters: 8,
        stringLights: StringLights.warmYellow);
    final back = AppSettings.fromJson(s.toJson());
    expect(back, s);
    expect(back.look, Look.pool);
    expect(back.stringLights, StringLights.warmYellow);
    expect(s.toJson()['theme'], 'pool');
    expect(s.toJson()['stringLights'], 'warmYellow');
  });

  test('a settings map without appearance keys restores with defaults', () {
    final s = AppSettings.fromJson(v120Settings());
    expect(s.look, Look.deep);
    expect(s.brightness, BrightnessPref.system);
    expect(s.waterEffect, WaterEffect.ripple);
    expect(s.swimmers, 3);
    expect(s.floaters, 3);
    expect(s.stringLights, StringLights.colourful);
  });

  test('unknown appearance values fall back to defaults', () {
    final s = AppSettings.fromJson({
      ...v120Settings(),
      'theme': 'lava',
      'brightness': 7,
      'waterEffect': null,
      'stringLights': 'disco',
    });
    expect(s.look, Look.deep);
    expect(s.brightness, BrightnessPref.system);
    expect(s.waterEffect, WaterEffect.ripple);
    expect(s.stringLights, StringLights.colourful);
  });

  test('people and fish counts outside 0 to 9 fall back to 3', () {
    for (final bad in [10, 40, -1, '3', 2.5]) {
      final s = AppSettings.fromJson({...v120Settings(), 'swimmers': bad, 'floaters': bad, 'fish': bad});
      expect(s.swimmers, 3, reason: '$bad');
      expect(s.floaters, 3, reason: '$bad');
      expect(s.fish, 3, reason: '$bad');
    }
  });

  test('9 of each is allowed; 10 is not', () {
    final nine = AppSettings.defaults().copyWith(swimmers: 9, floaters: 9, fish: 9);
    nine.validate();
    expect(AppSettings.fromJson(nine.toJson()), nine);
    expect(() => AppSettings.defaults().copyWith(swimmers: 10).validate(), throwsArgumentError);
    expect(() => AppSettings.defaults().copyWith(floaters: -1).validate(), throwsArgumentError);
    expect(() => AppSettings.defaults().copyWith(fish: 10).validate(), throwsArgumentError);
  });

  test('fish default to 3, are saved, and older backups without them get 3', () {
    expect(AppSettings.defaults().fish, 3);
    final s = AppSettings.defaults().copyWith(fish: 7);
    expect(s.toJson()['fish'], 7);
    expect(AppSettings.fromJson(s.toJson()).fish, 7);
    expect(AppSettings.fromJson(v120Settings()).fish, 3);
    expect(s.copyWith(swimmers: 1).fish, 7);
    expect(s == AppSettings.defaults(), isFalse);
  });

  test('copyWith changes only the given appearance field', () {
    final a = AppSettings.defaults();
    final b = a.copyWith(look: Look.hill);
    expect(b.look, Look.hill);
    expect(b.copyWith(look: Look.deep), a);
    expect(a.copyWith(floaters: 5).swimmers, 3);
  });

  test('Deep is shown as Beaker but still stored as deep, so saved choices keep working', () {
    expect(Look.deep.displayName, 'Beaker');
    expect(Look.deep.storageName, 'deep');
  });

  test('Wave pool is stored as wavePool', () {
    expect(WaterEffect.fromStorageName('wavePool', WaterEffect.ripple), WaterEffect.wavePool);
    expect(WaterEffect.wavePool.storageName, 'wavePool');
  });

  test('Ocean is stored as ocean, after Pool', () {
    expect(Look.ocean.storageName, 'ocean');
    expect(Look.fromStorageName('ocean', Look.deep), Look.ocean);
    expect(Look.values.indexOf(Look.ocean), Look.values.indexOf(Look.pool) + 1);
  });

  test('display names', () {
    expect(Look.values.map((l) => l.displayName), ['Beaker', 'Hill', 'Flask', 'Pool', 'Ocean']);
    expect(BrightnessPref.values.map((b) => b.displayName), ['Follow phone', 'Light', 'Dark']);
    expect(StringLights.values.map((s) => s.displayName), ['Colourful', 'Warm yellow', 'Off']);
    expect(WaterEffect.values.map((e) => e.displayName), ['Tide', 'Ripple', 'Bubbles', 'Splash', 'Wave pool', 'Still']);
  });
}
