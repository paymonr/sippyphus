import 'package:material_ui/material_ui.dart';

import '../domain/stats.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'scene/string_lights.dart';
import 'theme/sip_theme.dart';
import 'widgets/themed.dart';

String days(int n) => n == 1 ? '1 day' : '$n days';

const statsQuote = '“One must imagine Sisyphus hydrated.”';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final loc = MaterialLocalizations.of(context);
    final s = state.stats;
    final unit = state.settings.unit;
    final metDays = (s.goalMetFraction * s.daysTracked).round();
    final first = state.firstDay;
    final empty = s.daysTracked == 0 && s.totalMl == 0;
    final tiles = [
      _Tile('total', Icons.water_drop_outlined, 'Total', formatVolume(s.totalMl, unit),
          'About ${loc.formatDecimal(bottlesOf(s.totalMl))} bottles'),
      _Tile('average', Icons.equalizer, 'Daily average', formatVolume(s.dailyAverageMl, unit),
          'Last 30 days: ${formatVolume(s.last30AverageMl, unit)}'),
      _Tile('goal', Icons.flag_outlined, 'Goal met', '${(s.goalMetFraction * 100).round()}%',
          '$metDays of ${s.daysTracked} days',
          bar: s.goalMetFraction),
      _Tile('bestday', Icons.emoji_events_outlined, 'Best day', formatVolume(s.bestDayMl, unit),
          s.bestDay == null ? '—' : loc.formatMediumDate(s.bestDay!.toLocalDateTime())),
      _Tile('tracked', Icons.calendar_today_outlined, 'Days tracked', loc.formatDecimal(s.daysTracked),
          first == null ? 'Nothing yet' : 'Since ${loc.formatShortMonthDay(first.toLocalDateTime())}'),
      _Tile('drinks', Icons.local_drink_outlined, 'Drinks logged', loc.formatDecimal(s.drinksLogged),
          'Most often ${s.mostCommonMl == null ? '—' : formatVolume(s.mostCommonMl!, unit)}'),
    ];
    return ThemedPage(
      lights: StringLightsBar(setting: state.settings.stringLights, brightness: t.brightness),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Text('Stats', style: t.display(28)),
            const SipChip(text: 'All time'),
          ],
        ),
        if (empty) Text('Log your first drink to see stats.', style: t.body(14, color: t.muted)),
        _StreakCard(current: s.currentStreak, best: s.bestStreak),
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 10),
              Expanded(child: tiles[i + 1]),
            ]),
          ),
        SipCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(statsQuote, style: t.display(20, weight: FontWeight.w600).copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 6),
            Text('Not quite Camus', style: t.body(12, color: t.muted)),
          ]),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.current, required this.best});
  final int current, best;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Container(
      key: const ValueKey('stat-current'),
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(t.cardRadius + 4),
        border: Border.all(color: t.streakFg.withValues(alpha: .38), width: t.borderWidth),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [t.streakBg, Color.lerp(t.streakBg, t.card, .7)!],
        ),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('CURRENT STREAK',
                style: t.body(11, weight: FontWeight.w600, color: t.streakFg).copyWith(letterSpacing: 1)),
            const SizedBox(height: 6),
            Text(days(current),
                style: t.display(44, color: t.streakFg).copyWith(height: 1, fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 8),
            Container(
              key: const ValueKey('stat-best'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: t.streakFg.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: t.streakFg.withValues(alpha: .28)),
              ),
              child: Text('Best: ${days(best)}', style: t.body(12, weight: FontWeight.w600, color: t.streakFg)),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        Icon(Icons.local_fire_department_rounded, size: 56, color: t.streakFg.withValues(alpha: .85)),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.id, this.icon, this.label, this.value, this.sub, {this.bar});

  final String id;
  final IconData icon;
  final String label, value, sub;
  final double? bar;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return SipCard(
      key: ValueKey('stat-$id'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(label, style: t.body(12, weight: FontWeight.w500, color: t.muted))),
          Icon(icon, size: 16, color: t.accent),
        ]),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: t.display(26, color: bar == null ? t.text : t.accent)
                  .copyWith(height: 1.1, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        if (bar != null) ...[
          const SizedBox(height: 5),
          ProgressBar(fraction: bar!, colour: t.accent, height: 4),
        ],
        const SizedBox(height: 4),
        Text(sub, style: t.body(12, color: t.muted)),
      ]),
    );
  }
}
