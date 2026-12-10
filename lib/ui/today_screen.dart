import 'package:material_ui/material_ui.dart';

import '../domain/units.dart';
import '../state/app_state.dart';
import 'widgets/amount_dialog.dart';
import 'widgets/entry_tile.dart';
import 'widgets/progress_ring.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.state});

  final AppState state;

  Future<void> _add(BuildContext context, int ml, {DateTime? atLocal}) async {
    final messenger = ScaffoldMessenger.of(context);
    final entry = await state.addDrink(ml, atLocal: atLocal);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Added ${formatVolume(ml, state.settings.unit)}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.undo(entry)),
      ));
  }

  Future<void> _custom(BuildContext context) async {
    // Starts at now; the time of day can be moved back to log a drink from earlier today.
    final r = await showAmountDialog(context,
        unit: state.settings.unit,
        initialTime: state.now(),
        withTime: true,
        withDate: false,
        now: state.now);
    if (r != null && context.mounted) {
      await _add(context, r.ml, atLocal: r.time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = state.settings.unit;
    final total = state.todayTotalMl, goal = state.todayGoalMl;
    final entries = state.todayEntries;
    final pct = (total * 100 / goal).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(height: 16),
          Center(
            child: ProgressRing(
              fraction: total / goal,
              label: '${formatVolume(total, unit)} / ${formatVolume(goal, unit)}',
              sublabel: total >= goal ? 'Goal reached · $pct%' : '$pct%',
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ml in state.settings.quickAddMl)
                  FilledButton.tonal(
                    onPressed: () => _add(context, ml),
                    child: Text('+${formatVolume(ml, unit)}'),
                  ),
                OutlinedButton(
                    onPressed: () => _custom(context), child: const Text('Custom')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Nothing logged yet today.', textAlign: TextAlign.center),
            )
          else
            for (final e in entries) EntryTile(entry: e, state: state),
        ],
      ),
    );
  }
}
