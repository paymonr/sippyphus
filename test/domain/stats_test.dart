import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/stats.dart';

LocalDate d(int n) => LocalDate(2026, 12, n);
Entry e(int day, int ml) => Entry.at(DateTime(2026, 12, day, 12), ml);

void main() {
  final today = d(10);
  final goals = [GoalChange(d(1), 2000)];
  List<Entry> base() => [
        e(1, 2000),
        for (var i = 3; i <= 9; i++) e(i, 2000),
        e(10, 500),
      ];

  test('empty', () {
    expect(computeOverallStats([], goals, today), OverallStats.empty);
  });

  test('today not yet met excluded', () {
    final s = computeOverallStats(base(), goals, today);
    expect(s.daysTracked, 9);
    expect(s.goalMetFraction, closeTo(8 / 9, 1e-9));
    expect(s.currentStreak, 7);
    expect(s.bestStreak, 7);
    expect(s.totalMl, 16500);
    expect(s.dailyAverageMl, 1778);
  });

  test('today met included', () {
    final s = computeOverallStats([...base(), e(10, 1500)], goals, today);
    expect(s.daysTracked, 10);
    expect(s.currentStreak, 8);
    expect(s.bestStreak, 8);
    expect(s.goalMetFraction, closeTo(0.9, 1e-9));
  });

  test('goal raised judges each day by its own goal', () {
    final s = computeOverallStats(
        base(), [...goals, GoalChange(d(8), 3000)], today);
    expect(s.currentStreak, 0);
    expect(s.bestStreak, 5);
  });

  test('only today, not met', () {
    final s = computeOverallStats([e(10, 500)], goals, today);
    expect(s.daysTracked, 1);
    expect(s.dailyAverageMl, 500);
    expect(s.currentStreak, 0);
    expect(s.goalMetFraction, 0);
  });

  test('future-dated entry ignored for streaks', () {
    final s = computeOverallStats([...base(), e(12, 2000)], goals, today);
    expect(s.daysTracked, 9);
    expect(s.currentStreak, 7);
    expect(s.bestStreak, 7);
    expect(s.dailyAverageMl, 1778);
    expect(s.totalMl, 18500);
  });
}
