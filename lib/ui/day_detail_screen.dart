import 'package:material_ui/material_ui.dart';

import '../domain/local_date.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'widgets/amount_dialog.dart';
import 'widgets/entry_tile.dart';

class DayDetailScreen extends StatelessWidget {
  const DayDetailScreen({super.key, required this.state, required this.date});

  final AppState state;
  final LocalDate date;

  Future<void> _add(BuildContext context) async {
    final r = await showAmountDialog(context,
        unit: state.settings.unit,
        initialTime: date.toLocalDateTime(12),
        withTime: true);
    if (r != null) await state.addDrink(r.ml, atLocal: r.time);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = state.summaries(date, date).single;
        final unit = state.settings.unit;
        final entries = state.entriesOn(date);
        return Scaffold(
          appBar: AppBar(
            title: Text(MaterialLocalizations.of(context)
                .formatMediumDate(date.toLocalDateTime())),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('Add drink'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              ListTile(
                title: Text(
                    '${formatVolume(s.totalMl, unit)} / ${formatVolume(s.goalMl, unit)}',
                    style: Theme.of(context).textTheme.titleLarge),
                trailing: s.goalMet
                    ? Icon(Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
              ),
              const Divider(),
              if (entries.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No drinks logged this day.',
                        textAlign: TextAlign.center)),
              for (final e in entries) EntryTile(entry: e, state: state),
            ],
          ),
        );
      },
    );
  }
}
