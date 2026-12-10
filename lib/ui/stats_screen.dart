import 'package:material_ui/material_ui.dart';

import '../domain/units.dart';
import '../state/app_state.dart';

String days(int n) => n == 1 ? '1 day' : '$n days';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state.stats;
    final unit = state.settings.unit;
    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: s.daysTracked == 0 && s.totalMl == 0
          ? const Center(child: Text('Log your first drink to see stats.'))
          : GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.all(12),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.4,
              children: [
                _Stat('total', Icons.water, 'All-time total', formatVolume(s.totalMl, unit)),
                _Stat('average', Icons.equalizer, 'Daily average',
                    formatVolume(s.dailyAverageMl, unit)),
                _Stat('goal', Icons.flag_outlined, 'Days goal met',
                    '${(s.goalMetFraction * 100).round()}%'),
                _Stat('current', Icons.local_fire_department_outlined,
                    'Current streak', days(s.currentStreak)),
                _Stat('best', Icons.emoji_events_outlined, 'Best streak',
                    days(s.bestStreak)),
                _Stat('tracked', Icons.calendar_today_outlined, 'Days tracked',
                    days(s.daysTracked)),
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.id, this.icon, this.label, this.value);

  final String id;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: ValueKey('stat-$id'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: scheme.primary),
            Text(value, style: t.headlineSmall),
            Text(label, style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
