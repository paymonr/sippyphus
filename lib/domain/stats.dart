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

  @override
  bool operator ==(Object other) =>
      other is OverallStats &&
      other.totalMl == totalMl &&
      other.dailyAverageMl == dailyAverageMl &&
      other.goalMetFraction == goalMetFraction &&
      other.currentStreak == currentStreak &&
      other.bestStreak == bestStreak &&
      other.daysTracked == daysTracked;

  @override
  int get hashCode => Object.hash(totalMl, dailyAverageMl, goalMetFraction,
      currentStreak, bestStreak, daysTracked);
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
  return OverallStats(
    totalMl: totalMl,
    dailyAverageMl: (sum / days.length).round(),
    goalMetFraction: met / days.length,
    currentStreak: run,
    bestStreak: best,
    daysTracked: days.length,
  );
}
