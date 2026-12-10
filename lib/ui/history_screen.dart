import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/daily.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'day_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final today = state.today;
    final first = state.firstDay;
    final start = (first == null || first > today) ? today : first;
    final all = state.summaries(start, today).reversed.toList();
    final chart = state.summaries(today.addDays(1 - _days), today);
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView.builder(
        itemCount: all.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) return _chartSection(context, chart);
          return _DayTile(state: state, summary: all[i - 1]);
        },
      ),
    );
  }

  Widget _chartSection(BuildContext context, List<DaySummary> days) {
    final scheme = Theme.of(context).colorScheme;
    final loc = MaterialLocalizations.of(context);
    final maxY = days
        .map((d) => d.totalMl > d.goalMl ? d.totalMl : d.goalMl)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 days')),
              ButtonSegment(value: 30, label: Text('30 days')),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
          const SizedBox(height: 16),
          SizedBox(
            key: const ValueKey('history-chart'),
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.05,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: const BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, meta) {
                        final d = days[v.toInt()];
                        final label = _days == 7
                            ? loc.narrowWeekdays[d.date.toLocalDateTime().weekday % 7]
                            : (d.date.day % 5 == 0 ? '${d.date.day}' : '');
                        return SideTitleWidget(meta: meta, child: Text(label));
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < days.length; i++)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: days[i].totalMl.toDouble(),
                        width: _days == 7 ? 18 : 6,
                        color: days[i].goalMet
                            ? scheme.primary
                            : scheme.primary.withValues(alpha: 0.5),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: days[i].goalMl.toDouble(),
                          color: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.state, required this.summary});

  final AppState state;
  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    final unit = state.settings.unit;
    final s = summary;
    return ListTile(
      key: ValueKey('day-${s.date.toIso()}'),
      title: Text(MaterialLocalizations.of(context)
          .formatMediumDate(s.date.toLocalDateTime())),
      subtitle: Text(
          '${formatVolume(s.totalMl, unit)} / ${formatVolume(s.goalMl, unit)}'),
      trailing: s.goalMet
          ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary)
          : const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => DayDetailScreen(state: state, date: s.date))),
    );
  }
}
