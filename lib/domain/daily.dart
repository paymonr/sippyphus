import 'local_date.dart';
import 'models.dart';

/// Goal in effect on [day]: the latest change on or before it, or the
/// earliest change for days before any change. [changes] must be non-empty.
int goalForDay(LocalDate day, List<GoalChange> changes) {
  final sorted = [...changes]
    ..sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
  var goal = sorted.first.goalMl;
  for (final c in sorted) {
    if (c.effectiveDate > day) break;
    goal = c.goalMl;
  }
  return goal;
}

class DaySummary {
  DaySummary(this.date, this.totalMl, this.goalMl);

  final LocalDate date;
  final int totalMl;
  final int goalMl;

  bool get goalMet => totalMl >= goalMl;
}

Map<LocalDate, int> totalsByDay(Iterable<Entry> entries) {
  final totals = <LocalDate, int>{};
  for (final e in entries) {
    totals[e.localDate] = (totals[e.localDate] ?? 0) + e.amountMl;
  }
  return totals;
}

/// One summary per day from [from] to [to] inclusive, ascending.
List<DaySummary> dailySummaries(List<Entry> entries, List<GoalChange> goals,
    LocalDate from, LocalDate to) {
  final totals = totalsByDay(entries);
  final out = <DaySummary>[];
  for (var day = from; day <= to; day = day.addDays(1)) {
    out.add(DaySummary(day, totals[day] ?? 0, goalForDay(day, goals)));
  }
  return out;
}
