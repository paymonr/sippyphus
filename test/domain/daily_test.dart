import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/daily.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';

LocalDate d(int n) => LocalDate(2026, 12, n);

void main() {
  final goals = [GoalChange(d(5), 3000), GoalChange(d(1), 2000)];

  test('Entry.at keeps the day where it was logged', () {
    final e = Entry.at(DateTime(2026, 12, 10, 23, 30), 250);
    expect(e.localDate, d(10));
    expect(e.amountMl, 250);
    expect(e.localTime, DateTime(2026, 12, 10, 23, 30));
  });

  group('goalForDay', () {
    test('before first change uses earliest', () {
      expect(goalForDay(LocalDate(2026, 11, 20), goals), 2000);
    });
    test('day before a change', () => expect(goalForDay(d(4), goals), 2000));
    test('day of a change', () => expect(goalForDay(d(5), goals), 3000));
    test('after last change', () => expect(goalForDay(d(30), goals), 3000));
  });

  test('dailySummaries per day including empty days', () {
    final s = dailySummaries([
      Entry.at(DateTime(2026, 12, 1, 9), 1500),
      Entry.at(DateTime(2026, 12, 1, 15), 600),
      Entry.at(DateTime(2026, 12, 3, 9), 500),
    ], goals, d(1), d(3));
    expect(s.map((x) => x.date), [d(1), d(2), d(3)]);
    expect(s.map((x) => x.totalMl), [2100, 0, 500]);
    expect(s.map((x) => x.goalMl), [2000, 2000, 2000]);
    expect(s.map((x) => x.goalMet), [true, false, false]);
  });

  test('dailySummaries uses stored localDate, not re-projected UTC time', () {
    // Logged at 23:30 in UTC-8: UTC instant is next day 07:30.
    final e = Entry(
      loggedAtUtc: DateTime.utc(2026, 12, 11, 7, 30),
      localDate: d(10),
      utcOffsetMinutes: -480,
      amountMl: 400,
    );
    final s = dailySummaries([e], goals, d(10), d(11));
    expect(s.map((x) => x.totalMl), [400, 0]);
    expect(e.localTime, DateTime(2026, 12, 10, 23, 30));
  });

  test('AppSettings defaults', () {
    final s = AppSettings.defaults();
    expect(s.quickAddMl, [250, 500]);
    expect(s.reminders.enabled, isFalse);
    expect(s.reminders.intervalHours, 2);
    expect(s.reminders.startMinutes, 8 * 60);
    expect(s.reminders.endMinutes, 21 * 60);
  });
}
