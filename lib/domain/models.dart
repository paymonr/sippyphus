import 'appearance.dart';
import 'local_date.dart';
import 'sounds.dart';
import 'units.dart';

/// One logged drink. [localDate] is the calendar day where and when it was
/// logged and is what all per-day grouping uses.
class Entry {
  Entry({
    this.id,
    required this.loggedAtUtc,
    required this.localDate,
    required this.utcOffsetMinutes,
    required this.amountMl,
  });

  factory Entry.at(DateTime localDateTime, int amountMl, {int? id}) {
    final local = localDateTime.toLocal();
    return Entry(
      id: id,
      loggedAtUtc: local.toUtc(),
      localDate: LocalDate.fromDateTime(local),
      utcOffsetMinutes: local.timeZoneOffset.inMinutes,
      amountMl: amountMl,
    );
  }

  final int? id;
  final DateTime loggedAtUtc;
  final LocalDate localDate;
  final int utcOffsetMinutes;
  final int amountMl;

  /// Wall-clock time where the drink was logged, for display.
  DateTime get localTime {
    final w = loggedAtUtc.add(Duration(minutes: utcOffsetMinutes));
    return DateTime(w.year, w.month, w.day, w.hour, w.minute, w.second,
        w.millisecond);
  }

  Entry copyWith({int? id, int? amountMl}) => Entry(
        id: id ?? this.id,
        loggedAtUtc: loggedAtUtc,
        localDate: localDate,
        utcOffsetMinutes: utcOffsetMinutes,
        amountMl: amountMl ?? this.amountMl,
      );

  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.id == id &&
      other.loggedAtUtc == loggedAtUtc &&
      other.localDate == localDate &&
      other.utcOffsetMinutes == utcOffsetMinutes &&
      other.amountMl == amountMl;

  @override
  int get hashCode =>
      Object.hash(id, loggedAtUtc, localDate, utcOffsetMinutes, amountMl);

  @override
  String toString() => 'Entry($id, $localDate, ${amountMl}ml)';
}

class GoalChange {
  GoalChange(this.effectiveDate, this.goalMl);

  final LocalDate effectiveDate;
  final int goalMl;

  @override
  bool operator ==(Object other) =>
      other is GoalChange && other.effectiveDate == effectiveDate && other.goalMl == goalMl;

  @override
  int get hashCode => Object.hash(effectiveDate, goalMl);
}

class ReminderConfig {
  const ReminderConfig({
    this.enabled = false,
    this.intervalHours = 2,
    this.startMinutes = 8 * 60,
    this.endMinutes = 21 * 60,
  });

  final bool enabled;
  final int intervalHours;
  final int startMinutes;
  final int endMinutes;

  ReminderConfig copyWith(
          {bool? enabled, int? intervalHours, int? startMinutes, int? endMinutes}) =>
      ReminderConfig(
        enabled: enabled ?? this.enabled,
        intervalHours: intervalHours ?? this.intervalHours,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
      );

  @override
  bool operator ==(Object other) =>
      other is ReminderConfig &&
      other.enabled == enabled &&
      other.intervalHours == intervalHours &&
      other.startMinutes == startMinutes &&
      other.endMinutes == endMinutes;

  @override
  int get hashCode => Object.hash(enabled, intervalHours, startMinutes, endMinutes);
}

class AppSettings {
  const AppSettings({
    required this.unit,
    required this.quickAddMl,
    required this.reminders,
    this.autoUpdateCheck = true,
    this.drinkSound = AppSound.plip,
    this.reminderSound,
    this.look = Look.deep,
    this.brightness = BrightnessPref.system,
    this.waterEffect = WaterEffect.ripple,
    this.swimmers = defaultPeople,
    this.floaters = defaultPeople,
    this.fish = defaultPeople,
    this.stringLights = StringLights.colourful,
  });

  factory AppSettings.defaults() => const AppSettings(
        unit: VolumeUnit.ml,
        quickAddMl: [250, 500],
        reminders: ReminderConfig(),
      );

  final VolumeUnit unit;
  final List<int> quickAddMl;
  final ReminderConfig reminders;

  /// Check GitHub for a newer version at most once a day.
  final bool autoUpdateCheck;

  /// Played when a drink is logged; null means off.
  final AppSound? drinkSound;

  /// Used for reminder notifications; null means the phone's default sound.
  final AppSound? reminderSound;

  final Look look;
  final BrightnessPref brightness;
  final WaterEffect waterEffect;

  /// How many people swim laps and float in the water, [minPeople] to [maxPeople].
  final int swimmers, floaters;

  /// How many fish swim under the surface, [minPeople] to [maxPeople].
  final int fish;
  final StringLights stringLights;

  static const minAmountMl = 1, maxAmountMl = 5000;
  static const minQuickAdd = 1, maxQuickAdd = 4;
  static const minIntervalHours = 1, maxIntervalHours = 6;
  static const minPeople = 0, maxPeople = 9, defaultPeople = 3;

  /// Throws [ArgumentError] when any value is outside the allowed bounds.
  void validate() {
    if (quickAddMl.length < minQuickAdd || quickAddMl.length > maxQuickAdd) {
      throw ArgumentError('Between 1 and 4 quick-add buttons');
    }
    for (final a in quickAddMl) {
      if (a < minAmountMl || a > maxAmountMl) {
        throw ArgumentError('Quick-add amount out of range: $a');
      }
    }
    final r = reminders;
    if (r.intervalHours < minIntervalHours || r.intervalHours > maxIntervalHours) {
      throw ArgumentError('Reminder interval out of range');
    }
    for (final m in [r.startMinutes, r.endMinutes]) {
      if (m < 0 || m >= 24 * 60) throw ArgumentError('Reminder time out of range');
    }
    for (final n in [swimmers, floaters, fish]) {
      if (n < minPeople || n > maxPeople) throw ArgumentError('People count out of range: $n');
    }
  }

  Map<String, Object?> toJson() => {
        'unit': unit.storageName,
        'quickAddMl': quickAddMl,
        'reminders': {
          'enabled': reminders.enabled,
          'intervalHours': reminders.intervalHours,
          'start': _hhmm(reminders.startMinutes),
          'end': _hhmm(reminders.endMinutes),
        },
        'autoUpdateCheck': autoUpdateCheck,
        'drinkSound': drinkSound?.storageName ?? 'off',
        'reminderSound': reminderSound?.storageName ?? 'default',
        'theme': look.storageName,
        'brightness': brightness.storageName,
        'waterEffect': waterEffect.storageName,
        'swimmers': swimmers,
        'floaters': floaters,
        'fish': fish,
        'stringLights': stringLights.storageName,
      };

  /// Throws [FormatException] on missing, mistyped or out-of-range values.
  factory AppSettings.fromJson(Object? json) {
    try {
      final m = json as Map<String, dynamic>;
      final r = m['reminders'] as Map<String, dynamic>;
      final s = AppSettings(
        unit: VolumeUnit.fromStorageName(m['unit'] as String),
        quickAddMl: [for (final a in m['quickAddMl'] as List) a as int],
        reminders: ReminderConfig(
          enabled: r['enabled'] as bool,
          intervalHours: r['intervalHours'] as int,
          startMinutes: _parseHhmm(r['start'] as String),
          endMinutes: _parseHhmm(r['end'] as String),
        ),
        autoUpdateCheck: (m['autoUpdateCheck'] as bool?) ?? true,
        drinkSound: _drinkSoundFromJson(m['drinkSound']),
        reminderSound: AppSound.fromStorageName(_string(m['reminderSound'])),
        // Appearance never fails a restore: anything missing or unknown is the default.
        look: Look.fromStorageName(m['theme'], Look.deep),
        brightness: BrightnessPref.fromStorageName(m['brightness'], BrightnessPref.system),
        waterEffect: WaterEffect.fromStorageName(m['waterEffect'], WaterEffect.ripple),
        swimmers: _people(m['swimmers']),
        floaters: _people(m['floaters']),
        fish: _people(m['fish']),
        stringLights: StringLights.fromStorageName(m['stringLights'], StringLights.colourful),
      );
      s.validate();
      return s;
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Invalid settings: $e');
    }
  }

  AppSettings copyWith(
          {VolumeUnit? unit,
          List<int>? quickAddMl,
          ReminderConfig? reminders,
          bool? autoUpdateCheck,
          AppSound? drinkSound,
          bool clearDrinkSound = false,
          AppSound? reminderSound,
          bool clearReminderSound = false,
          Look? look,
          BrightnessPref? brightness,
          WaterEffect? waterEffect,
          int? swimmers,
          int? floaters,
          int? fish,
          StringLights? stringLights}) =>
      AppSettings(
        unit: unit ?? this.unit,
        quickAddMl: quickAddMl ?? this.quickAddMl,
        reminders: reminders ?? this.reminders,
        autoUpdateCheck: autoUpdateCheck ?? this.autoUpdateCheck,
        drinkSound: clearDrinkSound ? null : drinkSound ?? this.drinkSound,
        reminderSound:
            clearReminderSound ? null : reminderSound ?? this.reminderSound,
        look: look ?? this.look,
        brightness: brightness ?? this.brightness,
        waterEffect: waterEffect ?? this.waterEffect,
        swimmers: swimmers ?? this.swimmers,
        floaters: floaters ?? this.floaters,
        fish: fish ?? this.fish,
        stringLights: stringLights ?? this.stringLights,
      );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.unit == unit &&
      other.reminders == reminders &&
      other.autoUpdateCheck == autoUpdateCheck &&
      other.drinkSound == drinkSound &&
      other.reminderSound == reminderSound &&
      other.look == look &&
      other.brightness == brightness &&
      other.waterEffect == waterEffect &&
      other.swimmers == swimmers &&
      other.floaters == floaters &&
      other.fish == fish &&
      other.stringLights == stringLights &&
      other.quickAddMl.length == quickAddMl.length &&
      Iterable.generate(quickAddMl.length)
          .every((i) => other.quickAddMl[i] == quickAddMl[i]);

  @override
  int get hashCode =>
      Object.hash(unit, reminders, autoUpdateCheck, drinkSound, reminderSound,
          Object.hashAll(quickAddMl), look, brightness, waterEffect, swimmers, floaters, fish, stringLights);
}

String? _string(Object? v) => v is String ? v : null;

int _people(Object? v) => v is int && v >= AppSettings.minPeople && v <= AppSettings.maxPeople
    ? v
    : AppSettings.defaultPeople;

/// 'off' turns the drink sound off; a missing or unknown value means Plip.
AppSound? _drinkSoundFromJson(Object? v) =>
    v == 'off' ? null : AppSound.fromStorageName(_string(v)) ?? AppSound.plip;

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

int _parseHhmm(String s) {
  final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(s);
  if (m == null) throw FormatException('Bad time', s);
  final h = int.parse(m[1]!), mi = int.parse(m[2]!);
  if (h > 23 || mi > 59) throw FormatException('Bad time', s);
  return h * 60 + mi;
}
