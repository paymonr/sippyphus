import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/sounds.dart';

Map<String, dynamic> settingsJson([Map<String, dynamic> extra = const {}]) => {
      'unit': 'ml',
      'quickAddMl': [250, 500],
      'reminders': {'enabled': false, 'intervalHours': 2, 'start': '08:00', 'end': '21:00'},
      ...extra,
    };

void main() {
  test('the six sounds are listed alphabetically', () {
    expect(AppSound.values.map((s) => s.displayName),
        ['Bloop', 'Drip', 'Glug', 'Gulp', 'Plip', 'Pop']);
    expect(AppSound.values.map((s) => s.storageName),
        ['bloop', 'drip', 'glug', 'gulp', 'plip', 'pop']);
    expect(AppSound.glug.assetPath, 'sounds/glug.wav');
  });

  test('fromStorageName reads names and rejects anything else', () {
    expect(AppSound.fromStorageName('pop'), AppSound.pop);
    expect(AppSound.fromStorageName('kazoo'), isNull);
    expect(AppSound.fromStorageName(null), isNull);
  });

  test('defaults are Plip for drinks and the phone default for reminders', () {
    final d = AppSettings.defaults();
    expect(d.drinkSound, AppSound.plip);
    expect(d.reminderSound, isNull);
  });

  test('sound choices survive a JSON round trip', () {
    final s = AppSettings.defaults()
        .copyWith(clearDrinkSound: true, reminderSound: AppSound.glug);
    final json = s.toJson();
    expect(json['drinkSound'], 'off');
    expect(json['reminderSound'], 'glug');
    final back = AppSettings.fromJson(json);
    expect(back.drinkSound, isNull);
    expect(back.reminderSound, AppSound.glug);
    expect(back, s);
  });

  test('phone default is stored as "default"', () {
    expect(AppSettings.defaults().toJson()['reminderSound'], 'default');
    expect(AppSettings.defaults().toJson()['drinkSound'], 'plip');
  });

  test('missing sound keys fall back to the defaults', () {
    final s = AppSettings.fromJson(settingsJson());
    expect(s.drinkSound, AppSound.plip);
    expect(s.reminderSound, isNull);
  });

  test('unknown sound values fall back to the defaults', () {
    final s = AppSettings.fromJson(
        settingsJson({'drinkSound': 'kazoo', 'reminderSound': 42}));
    expect(s.drinkSound, AppSound.plip);
    expect(s.reminderSound, isNull);
  });

  test('equality covers both sound fields', () {
    final a = AppSettings.defaults();
    expect(a == a.copyWith(drinkSound: AppSound.pop), isFalse);
    expect(a == a.copyWith(reminderSound: AppSound.pop), isFalse);
    expect(a.copyWith(reminderSound: AppSound.pop).copyWith(clearReminderSound: true), a);
  });
}
