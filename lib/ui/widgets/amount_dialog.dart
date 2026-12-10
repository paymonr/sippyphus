import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/units.dart';
import '../format.dart';

typedef AmountResult = ({int ml, DateTime? time});

String amountRangeMessage(VolumeUnit unit) => unit == VolumeUnit.ml
    ? 'Enter an amount between 1 ml and 5 L'
    : 'Enter an amount up to ${formatVolume(AppSettings.maxAmountMl, unit)}';

String _initialText(int? ml, VolumeUnit unit) {
  if (ml == null) return '';
  if (unit == VolumeUnit.ml) return '$ml';
  return formatVolume(ml, unit).replaceAll(' fl oz', '');
}

const String pastTimeMessage = 'Pick a time that has already passed';

/// Asks for an amount (and optionally a time). Returns null if cancelled.
/// With [withDate] false only the time of day can change. With [now], a time
/// later than now is refused.
Future<AmountResult?> showAmountDialog(
  BuildContext context, {
  required VolumeUnit unit,
  String title = 'Add drink',
  int? initialMl,
  DateTime? initialTime,
  bool withTime = false,
  bool withDate = true,
  DateTime Function()? now,
  int minMl = AppSettings.minAmountMl,
  int maxMl = AppSettings.maxAmountMl,
  String? rangeMessage,
}) {
  return showDialog<AmountResult>(
    context: context,
    builder: (_) => _AmountDialog(
      unit: unit,
      title: title,
      initialMl: initialMl,
      initialTime: initialTime,
      withTime: withTime,
      withDate: withDate,
      now: now,
      minMl: minMl,
      maxMl: maxMl,
      rangeMessage: rangeMessage ?? amountRangeMessage(unit),
    ),
  );
}

class _AmountDialog extends StatefulWidget {
  const _AmountDialog({
    required this.unit,
    required this.title,
    required this.initialMl,
    required this.initialTime,
    required this.withTime,
    required this.withDate,
    required this.now,
    required this.minMl,
    required this.maxMl,
    required this.rangeMessage,
  });

  final VolumeUnit unit;
  final String title;
  final int? initialMl;
  final DateTime? initialTime;
  final bool withTime;
  final bool withDate;
  final DateTime Function()? now;
  final int minMl, maxMl;
  final String rangeMessage;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final TextEditingController _text =
      TextEditingController(text: _initialText(widget.initialMl, widget.unit));
  late DateTime? _time = widget.initialTime;
  String? _error;
  String? _timeError;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final ml = parseAmountInput(_text.text, widget.unit,
        minMl: widget.minMl, maxMl: widget.maxMl);
    if (ml == null) {
      setState(() => _error = widget.rangeMessage);
      return;
    }
    final now = widget.now;
    if (now != null && _time != null && _time!.isAfter(now())) {
      setState(() {
        _error = null;
        _timeError = pastTimeMessage;
      });
      return;
    }
    Navigator.of(context).pop((ml: ml, time: _time));
  }

  Future<void> _pickDate() async {
    final t = _time!;
    final picked = await showDatePicker(
      context: context,
      initialDate: t,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() =>
          _time = DateTime(picked.year, picked.month, picked.day, t.hour, t.minute));
    }
  }

  Future<void> _pickTime() async {
    final t = _time ?? DateTime.now();
    final picked = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(t));
    if (picked != null) {
      setState(() {
        _time = DateTime(t.year, t.month, t.day, picked.hour, picked.minute);
        _timeError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              suffixText: widget.unit == VolumeUnit.ml ? 'ml' : 'fl oz',
              errorText: _error,
              errorMaxLines: 2,
            ),
            onSubmitted: (_) => _save(),
          ),
          if (widget.withTime && _time != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.withDate)
                  OutlinedButton.icon(
                    key: const ValueKey('pick-date'),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(MaterialLocalizations.of(context).formatShortDate(_time!)),
                  ),
                OutlinedButton.icon(
                  key: const ValueKey('pick-time'),
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(formatTime(context, _time!)),
                ),
              ],
            ),
            if (_timeError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_timeError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
