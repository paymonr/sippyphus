import 'daily.dart';
import 'local_date.dart';
import 'models.dart';

class OverallStats {
  const OverallStats({
    required this.totalMl,
    required this.dailyAverageMl,
    required this.goalMetFraction,
    required this.currentStreak,
    required this.bestStreak,
    required this.daysTracked,
    this.bestDayMl = 0,
    this.bestDay,
    this.drinksLogged = 0,
    this.mostCommonMl,
    this.last30AverageMl = 0,
  });

  static const empty = OverallStats(
      totalMl: 0,
      dailyAverageMl: 0,
      goalMetFraction: 0,
      currentStreak: 0,
      bestStreak: 0,
      daysTracked: 0);

  final int totalMl;
  final int dailyAverageMl;
  final double goalMetFraction;
  final int currentStreak;
  final int bestStreak;
  final int daysTracked;

  /// The largest daily total up to today, and its day (the earlier one on a tie).
  final int bestDayMl;
  final LocalDate? bestDay;

  /// Drinks logged up to today.
  final int drinksLogged;

  /// The most frequent drink size (the larger on a tie); null with no drinks.
  final int? mostCommonMl;

  /// Average over the last 30 tracked days of the same window as [dailyAverageMl].
  final int last30AverageMl;

  @override
  bool operator ==(Object other) =>
      other is OverallStats &&
      other.totalMl == totalMl &&
      other.dailyAverageMl == dailyAverageMl &&
      other.goalMetFraction == goalMetFraction &&
      other.currentStreak == currentStreak &&
      other.bestStreak == bestStreak &&
      other.daysTracked == daysTracked &&
      other.bestDayMl == bestDayMl &&
      other.bestDay == bestDay &&
      other.drinksLogged == drinksLogged &&
      other.mostCommonMl == mostCommonMl &&
      other.last30AverageMl == last30AverageMl;

  @override
  int get hashCode => Object.hash(totalMl, dailyAverageMl, goalMetFraction,
      currentStreak, bestStreak, daysTracked, bestDayMl, bestDay, drinksLogged,
      mostCommonMl, last30AverageMl);
}

/// Range is first entry's date through today; today counts only once its
/// goal is met, or when it is the only day. Future-dated entries count
/// toward [OverallStats.totalMl] only.
OverallStats computeOverallStats(
    List<Entry> entries, List<GoalChange> goals, LocalDate today) {
  if (entries.isEmpty) return OverallStats.empty;
  final totalMl = entries.fold<int>(0, (s, e) => s + e.amountMl);
  final past = entries.where((e) => e.localDate <= today).toList();
  if (past.isEmpty) {
    return OverallStats(
        totalMl: totalMl,
        dailyAverageMl: 0,
        goalMetFraction: 0,
        currentStreak: 0,
        bestStreak: 0,
        daysTracked: 0);
  }
  final first =
      past.map((e) => e.localDate).reduce((a, b) => a < b ? a : b);
  final todaySummary = dailySummaries(past, goals, today, today).single;
  final end =
      (todaySummary.goalMet || first == today) ? today : today.addDays(-1);
  final days = dailySummaries(past, goals, first, end);

  var best = 0, run = 0, met = 0, sum = 0;
  for (final day in days) {
    sum += day.totalMl;
    if (day.goalMet) {
      met++;
      run++;
      if (run > best) best = run;
    } else {
      run = 0;
    }
  }
  LocalDate? bestDay;
  var bestDayMl = 0;
  final byDay = totalsByDay(past).entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  for (final d in byDay) {
    if (d.value > bestDayMl) {
      bestDayMl = d.value;
      bestDay = d.key;
    }
  }
  final counts = <int, int>{};
  for (final e in past) {
    counts[e.amountMl] = (counts[e.amountMl] ?? 0) + 1;
  }
  int? mostCommon;
  counts.forEach((ml, n) {
    final m = mostCommon;
    if (m == null || n > counts[m]! || (n == counts[m]! && ml > m)) mostCommon = ml;
  });
  final last30 = days.length > 30 ? days.sublist(days.length - 30) : days;
  return OverallStats(
    totalMl: totalMl,
    dailyAverageMl: (sum / days.length).round(),
    goalMetFraction: met / days.length,
    currentStreak: run,
    bestStreak: best,
    daysTracked: days.length,
    bestDayMl: bestDayMl,
    bestDay: bestDay,
    drinksLogged: past.length,
    mostCommonMl: mostCommon,
    last30AverageMl: (last30.fold<int>(0, (s, d) => s + d.totalMl) / last30.length).round(),
  );
}

/// Total drunk, counted in 500 ml bottles.
int bottlesOf(int totalMl) => (totalMl / 500).round();

/// The History header's figures for the days shown.
class RangeFigures {
  const RangeFigures({required this.averageMl, required this.metDays, required this.days});

  final int averageMl;
  final int metDays;
  final int days;
}

/// Figures over [days], counted the way Stats counts: from [firstDay] (the
/// first drink; null means nothing logged) up to [today], and today only once
/// its goal is met or when it is the only day.
RangeFigures rangeFigures(List<DaySummary> days, LocalDate today, {required LocalDate? firstDay}) {
  if (firstDay == null) return const RangeFigures(averageMl: 0, metDays: 0, days: 0);
  final shown = days
      .where((d) => d.date >= firstDay && d.date <= today && (d.date < today || d.goalMet || firstDay == today))
      .toList();
  if (shown.isEmpty) return const RangeFigures(averageMl: 0, metDays: 0, days: 0);
  return RangeFigures(
    averageMl: (shown.fold<int>(0, (s, d) => s + d.totalMl) / shown.length).round(),
    metDays: shown.where((d) => d.goalMet).length,
    days: shown.length,
  );
}
