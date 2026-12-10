import '../domain/models.dart';

/// A reminder that repeats daily at [minutesOfDay], first at [firstFireLocal].
class PlannedReminder {
  PlannedReminder(this.id, this.firstFireLocal, this.minutesOfDay);

  final int id;
  final DateTime firstFireLocal;
  final int minutesOfDay;

  @override
  String toString() => 'PlannedReminder($id, $firstFireLocal)';
}

const int reminderIdBase = 1000;

List<PlannedReminder> planReminders(ReminderConfig c,
    {required DateTime nowLocal, required bool goalMetToday}) {
  if (!c.enabled) return const [];
  final slots = <int>[c.startMinutes];
  final step = c.intervalHours * 60;
  for (var m = c.startMinutes + step; m <= c.endMinutes && m < 24 * 60; m += step) {
    slots.add(m);
  }
  final out = <PlannedReminder>[];
  for (var i = 0; i < slots.length; i++) {
    final m = slots[i];
    final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, m ~/ 60, m % 60);
    final fire = (!goalMetToday && today.isAfter(nowLocal))
        ? today
        : DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 1, m ~/ 60, m % 60);
    out.add(PlannedReminder(reminderIdBase + i, fire, m));
  }
  return out;
}
