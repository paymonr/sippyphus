import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/units.dart';
import '../../state/app_state.dart';
import '../format.dart';
import '../theme/sip_theme.dart';
import 'amount_dialog.dart';

/// A logged drink: its time and amount. Tap to edit; the bin deletes it (with undo).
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
        // A banner with an action stays up by default; give Undo a moment, then go.
        persist: false,
        content: Text('Deleted ${formatVolume(entry.amountMl, state.settings.unit)}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.reinsert(entry)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return InkWell(
      key: ValueKey('entry-${entry.id}'),
      onTap: () => _edit(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: t.accent)),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 64),
              child: Text(formatTime(context, entry.localTime), style: t.body(13, color: t.muted)),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(formatVolume(entry.amountMl, state.settings.unit),
                  style: t.body(15, weight: FontWeight.w600).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ),
            IconButton(
              tooltip: 'Delete',
              color: t.muted,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context),
            ),
          ]),
        ),
      ),
    );
  }
}
