import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/daily.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/stats.dart';

LocalDate d(int n) => LocalDate(2026, 12, n);
Entry e(int day, int ml, [int hour = 12]) => Entry.at(DateTime(2026, 12, day, hour), ml);

void main() {
  final today = d(10);
  final goals = [GoalChange(d(1), 2000)];

  test('best day is the largest daily total and its date', () {
    final s = computeOverallStats([e(2, 1000), e(4, 2500), e(4, 600), e(9, 3000), e(10, 200)], goals, today);
    expect(s.bestDayMl, 3100);
    expect(s.bestDay, d(4));
  });

  test('ties for best day go to the earlier day', () {
    final s = computeOverallStats([e(3, 2000), e(5, 2000)], goals, today);
    expect(s.bestDay, d(3));
    expect(s.bestDayMl, 2000);
  });

  test('best day can be today even before its goal is met', () {
    final s = computeOverallStats([e(9, 500), e(10, 1500)], goals, today);
    expect(s.bestDay, today);
  });

  test('drinks logged counts entries up to today', () {
    final s = computeOverallStats([e(9, 500), e(10, 250), e(10, 250), e(11, 900)], goals, today);
    expect(s.drinksLogged, 3);
  });

  test('most common size wins, ties go to the larger', () {
    expect(computeOverallStats([e(9, 250), e(9, 250), e(9, 500)], goals, today).mostCommonMl, 250);
    expect(computeOverallStats([e(9, 250), e(9, 500)], goals, today).mostCommonMl, 500);
    expect(OverallStats.empty.mostCommonMl, isNull);
  });

  test('last 30 days average covers the 30 days ending yesterday, or today once met', () {
    // 40 days of 1000 ml from Nov 1, then 2000 ml on each of the last ten days before today.
    final entries = [
      for (var i = 0; i < 30; i++) Entry.at(DateTime(2026, 11, 1 + i, 12), 1000),
      for (var day = 1; day <= 9; day++) e(day, 3000),
      e(10, 100),
    ];
    final s = computeOverallStats(entries, goals, today);
    // Window ending Dec 9: Nov 10..Nov 30 (21 days of 1000) and Dec 1..9 (9 days of 3000).
    expect(s.last30AverageMl, ((21 * 1000 + 9 * 3000) / 30).round());
    final met = computeOverallStats([...entries, e(10, 1900)], goals, today);
    // Window ending today: Nov 11..30 (20) + Dec 1..9 (9) + today 2000.
    expect(met.last30AverageMl, ((20 * 1000 + 9 * 3000 + 2000) / 30).round());
  });

  test('last 30 days average uses only tracked days when there are fewer', () {
    final s = computeOverallStats([e(8, 1000), e(9, 2000)], goals, today);
    expect(s.last30AverageMl, 1500);
  });

  test('bottlesOf counts 500 ml bottles, rounded', () {
    expect(bottlesOf(412500), 825);
    expect(bottlesOf(740), 1);
    expect(bottlesOf(0), 0);
  });

  test('range figures skip days after today', () {
    final days = [
      DaySummary(d(8), 2500, 2000),
      DaySummary(d(9), 1000, 2000),
      DaySummary(d(10), 2000, 2000),
      DaySummary(d(11), 0, 2000),
    ];
    final r = rangeFigures(days, today, firstDay: d(8));
    expect(r.days, 3);
    expect(r.metDays, 2);
    expect(r.averageMl, 1833);
  });

  test('range figures on an empty range are zero', () {
    final r = rangeFigures([], today, firstDay: null);
    expect([r.days, r.metDays, r.averageMl], [0, 0, 0]);
  });

  test('range figures skip days before the first drink, like Stats', () {
    final days = [for (var n = 4; n <= 10; n++) DaySummary(d(n), n >= 8 ? 2000 : 0, 2000)];
    final r = rangeFigures(days, today, firstDay: d(8));
    expect([r.days, r.metDays, r.averageMl], [3, 3, 2000]);
  });

  test('range figures leave out today until its goal is met, like Stats', () {
    final days = [DaySummary(d(8), 2000, 2000), DaySummary(d(9), 1000, 2000), DaySummary(d(10), 300, 2000)];
    final r = rangeFigures(days, today, firstDay: d(8));
    expect([r.days, r.metDays, r.averageMl], [2, 1, 1500]);
  });

  test('range figures count today when it is the only day', () {
    final r = rangeFigures([DaySummary(d(10), 300, 2000)], today, firstDay: d(10));
    expect([r.days, r.metDays, r.averageMl], [1, 0, 300]);
  });

  test('range figures with nothing logged are zero', () {
    final r = rangeFigures([DaySummary(d(9), 0, 2000), DaySummary(d(10), 0, 2000)], today, firstDay: null);
    expect([r.days, r.metDays, r.averageMl], [0, 0, 0]);
  });
}
