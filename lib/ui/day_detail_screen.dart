import 'package:material_ui/material_ui.dart';

import '../domain/local_date.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'theme/sip_theme.dart';
import 'widgets/amount_dialog.dart';
import 'widgets/entry_tile.dart';
import 'widgets/themed.dart';

/// One past (or today's) day: its total against its goal and every drink, each editable.
class DayDetailScreen extends StatelessWidget {
  const DayDetailScreen({super.key, required this.state, required this.date});

  final AppState state;
  final LocalDate date;

  Future<void> _add(BuildContext context) async {
    final r = await showAmountDialog(context,
        unit: state.settings.unit, initialTime: date.toLocalDateTime(12), withTime: true);
    if (r != null) await state.addDrink(r.ml, atLocal: r.time);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final t = SipTheme.of(context);
        final s = state.summaries(date, date).single;
        final unit = state.settings.unit;
        final entries = state.entriesOn(date);
        final fraction = s.goalMl > 0 ? s.totalMl / s.goalMl : 0.0;
        return ThemedPage(
          lights: const SizedBox.shrink(),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(MaterialLocalizations.of(context).formatMediumDate(date.toLocalDateTime()), style: t.display(22)),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _add(context),
            backgroundColor: t.primary,
            foregroundColor: t.onPrimary,
            icon: const Icon(Icons.add),
            label: Text('Add drink', style: t.body(14, weight: FontWeight.w700, color: t.onPrimary)),
          ),
          children: [
            SipCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Text('${formatVolume(s.totalMl, unit)} / ${formatVolume(s.goalMl, unit)}',
                        style: t.display(24).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                    if (s.goalMet)
                      SipChip(icon: Icons.check_rounded, text: 'Goal met', background: t.streakBg, foreground: t.streakFg),
                  ],
                ),
                const SizedBox(height: 10),
                ProgressBar(fraction: fraction, colour: s.goalMet ? t.chartMet : t.chartShort),
                const SizedBox(height: 6),
                Text('${(fraction * 100).round()}% of that day’s goal', style: t.body(13, color: t.muted)),
              ]),
            ),
            const SectionLabel('Drinks'),
            SipCard(
              padding: EdgeInsets.zero,
              child: entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('No drinks logged this day.', style: t.body(14, color: t.muted)),
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: t.cardBorder.withValues(alpha: .5)),
                        EntryTile(entry: entries[i], state: state),
                      ],
                    ]),
            ),
          ],
        );
      },
    );
  }
}
