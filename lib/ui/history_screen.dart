import 'package:material_ui/material_ui.dart';

import '../domain/daily.dart';
import '../domain/stats.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'charts/history_chart.dart';
import 'day_detail_screen.dart';
import 'scene/string_lights.dart';
import 'theme/sip_theme.dart';
import 'widgets/themed.dart';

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
    final t = SipTheme.of(context);
    final state = widget.state;
    final unit = state.settings.unit;
    final today = state.today;
    final first = state.firstDay;
    final start = (first == null || first > today) ? today : first;
    final all = state.summaries(start, today).reversed.toList();
    final shown = state.summaries(today.addDays(1 - _days), today);
    final figures = rangeFigures(shown, today, firstDay: first);
    return ThemedPage(
      lights: StringLightsBar(setting: state.settings.stringLights, brightness: t.brightness),
      // Built as they scroll into view: two years of history is 730 rows.
      after: DecoratedSliver(
        decoration: SipCard.decoration(t),
        sliver: SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          sliver: SliverList.separated(
            itemCount: all.length,
            itemBuilder: (context, i) =>
                Material(type: MaterialType.transparency, child: _DayTile(state: state, summary: all[i])),
            separatorBuilder: (context, i) => Divider(height: 1, color: t.cardBorder.withValues(alpha: .5)),
          ),
        ),
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Text('History', style: t.display(28)),
            RangeSwitch(
              options: const [7, 30],
              label: (d) => '$d days',
              selected: _days,
              onChanged: (d) => setState(() => _days = d),
            ),
          ],
        ),
        SipCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 10,
              runSpacing: 8,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('Daily average', style: t.body(12, weight: FontWeight.w500, color: t.muted)),
                  const SizedBox(height: 2),
                  Text(formatVolume(figures.averageMl, unit),
                      style: t.display(30).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
                SipChip(icon: Icons.check_rounded, text: 'Goal met ${figures.metDays} of ${figures.days} days'),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              label: 'Daily totals for the last $_days days against each day’s goal',
              child: ExcludeSemantics(
                child: HistoryChart(key: const ValueKey('history-chart'), days: shown, unit: unit, today: today),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 14, runSpacing: 6, children: [
              _Legend(colour: t.chartMet, text: 'Goal met'),
              _Legend(colour: t.chartShort, text: 'Short of goal'),
              _Legend(colour: t.chip, text: 'That day’s goal', topLine: t.muted),
            ]),
          ]),
        ),
        SectionLabel('Days'),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.colour, required this.text, this.topLine});
  final Color colour;
  final String text;
  final Color? topLine;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: colour,
          borderRadius: BorderRadius.circular(3),
          border: topLine == null ? null : Border(top: BorderSide(color: topLine!, width: 2)),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(child: Text(text, style: t.body(12, color: t.muted))),
    ]);
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.state, required this.summary});

  final AppState state;
  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final unit = state.settings.unit;
    final s = summary;
    final fraction = s.goalMl > 0 ? (s.totalMl / s.goalMl).clamp(0.0, 1.0) : 0.0;
    return InkWell(
      key: ValueKey('day-${s.date.toIso()}'),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => DayDetailScreen(state: state, date: s.date))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
                Text(MaterialLocalizations.of(context).formatMediumDate(s.date.toLocalDateTime()),
                    style: t.body(14, weight: FontWeight.w600)),
                Text('${formatVolume(s.totalMl, unit)} / ${formatVolume(s.goalMl, unit)}',
                    style: t.body(13, color: t.muted).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: 6),
              ProgressBar(fraction: fraction, colour: s.goalMet ? t.chartMet : t.chartShort, height: 5),
            ]),
          ),
          const SizedBox(width: 12),
          s.goalMet
              ? Icon(Icons.check_circle, color: t.accent, size: 26, semanticLabel: 'Goal met')
              : ExcludeSemantics(
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, border: Border.all(color: t.muted.withValues(alpha: .4))),
                    child: Container(width: 6, height: 2, color: t.muted.withValues(alpha: .5)),
                  ),
                ),
        ]),
      ),
    );
  }
}
