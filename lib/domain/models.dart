import 'local_date.dart';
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
  bool operator ==(Object o) =>
      o is Entry &&
      o.id == id &&
      o.loggedAtUtc == loggedAtUtc &&
      o.localDate == localDate &&
      o.utcOffsetMinutes == utcOffsetMinutes &&
      o.amountMl == amountMl;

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
  bool operator ==(Object o) =>
      o is GoalChange && o.effectiveDate == effectiveDate && o.goalMl == goalMl;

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
  bool operator ==(Object o) =>
      o is ReminderConfig &&
      o.enabled == enabled &&
      o.intervalHours == intervalHours &&
      o.startMinutes == startMinutes &&
      o.endMinutes == endMinutes;

  @override
  int get hashCode => Object.hash(enabled, intervalHours, startMinutes, endMinutes);
}

class AppSettings {
  const AppSettings({
    required this.unit,
    required this.quickAddMl,
    required this.reminders,
  });

  factory AppSettings.defaults() => const AppSettings(
        unit: VolumeUnit.ml,
        quickAddMl: [250, 500],
        reminders: ReminderConfig(),
      );

  final VolumeUnit unit;
  final List<int> quickAddMl;
  final ReminderConfig reminders;

  AppSettings copyWith(
          {VolumeUnit? unit, List<int>? quickAddMl, ReminderConfig? reminders}) =>
      AppSettings(
        unit: unit ?? this.unit,
        quickAddMl: quickAddMl ?? this.quickAddMl,
        reminders: reminders ?? this.reminders,
      );

  @override
  bool operator ==(Object o) =>
      o is AppSettings &&
      o.unit == unit &&
      o.reminders == reminders &&
      o.quickAddMl.length == quickAddMl.length &&
      Iterable.generate(quickAddMl.length)
          .every((i) => o.quickAddMl[i] == quickAddMl[i]);

  @override
  int get hashCode => Object.hash(unit, reminders, Object.hashAll(quickAddMl));
}
