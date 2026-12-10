import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/reminders/reminder_planner.dart';

void main() {
  const on = ReminderConfig(enabled: true);
  final now = DateTime(2026, 12, 10, 13, 0);

  test('disabled → empty', () {
    expect(planReminders(const ReminderConfig(), nowLocal: now, goalMetToday: false), isEmpty);
  });

  test('08:00–21:00 every 2 h', () {
    final p = planReminders(on, nowLocal: now, goalMetToday: false);
    expect(p.map((r) => r.minutesOfDay), [480, 600, 720, 840, 960, 1080, 1200]);
    expect(p.map((r) => r.id), [1000, 1001, 1002, 1003, 1004, 1005, 1006]);
  });

  test('slot equal to end is included', () {
    final p = planReminders(on.copyWith(endMinutes: 1200), nowLocal: now, goalMetToday: false);
    expect(p.last.minutesOfDay, 1200);
  });

  test('goal not met: later slots today, earlier tomorrow', () {
    final p = planReminders(on, nowLocal: now, goalMetToday: false);
    expect(p[0].firstFireLocal, DateTime(2026, 12, 11, 8));
    expect(p[2].firstFireLocal, DateTime(2026, 12, 11, 12));
    expect(p[3].firstFireLocal, DateTime(2026, 12, 10, 14));
    expect(p[6].firstFireLocal, DateTime(2026, 12, 10, 20));
  });

  test('slot exactly now fires tomorrow', () {
    final p = planReminders(on, nowLocal: DateTime(2026, 12, 10, 14), goalMetToday: false);
    expect(p[3].firstFireLocal, DateTime(2026, 12, 11, 14));
  });

  test('goal met: everything tomorrow', () {
    final p = planReminders(on, nowLocal: now, goalMetToday: true);
    expect(p.every((r) => r.firstFireLocal.day == 11), isTrue);
  });

  test('end before start → one slot at start', () {
    final p = planReminders(on.copyWith(startMinutes: 480, endMinutes: 420), nowLocal: now, goalMetToday: false);
    expect(p.map((r) => r.minutesOfDay), [480]);
  });

  test('interval longer than window → one slot at start', () {
    final p = planReminders(on.copyWith(intervalHours: 6, startMinutes: 480, endMinutes: 600), nowLocal: now, goalMetToday: false);
    expect(p.map((r) => r.minutesOfDay), [480]);
  });

  test('month end rolls to next month', () {
    final p = planReminders(on, nowLocal: DateTime(2026, 12, 31, 22), goalMetToday: false);
    expect(p.first.firstFireLocal, DateTime(2027, 1, 1, 8));
  });
}
