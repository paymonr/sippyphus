import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/units.dart';
import '../../state/app_state.dart';
import '../format.dart';
import 'amount_dialog.dart';

/// A logged drink: tap to edit amount/time, trash icon to delete.
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, required this.state});

  final Entry entry;
  final AppState state;

  Future<void> _edit(BuildContext context) async {
    final r = await showAmountDialog(context,
        unit: state.settings.unit,
        title: 'Edit drink',
        initialMl: entry.amountMl,
        initialTime: entry.localTime,
        withTime: true);
    if (r == null) return;
    await state.editEntry(entry,
        amountMl: r.ml, atLocal: r.time == entry.localTime ? null : r.time);
  }

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await state.deleteEntry(entry);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Deleted ${formatVolume(entry.amountMl, state.settings.unit)}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.reinsert(entry)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey('entry-${entry.id}'),
      leading: const Icon(Icons.water_drop_outlined),
      title: Text(formatVolume(entry.amountMl, state.settings.unit)),
      subtitle: Text(formatTime(context, entry.localTime)),
      onTap: () => _edit(context),
      trailing: IconButton(
        tooltip: 'Delete',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _delete(context),
      ),
    );
  }
}
