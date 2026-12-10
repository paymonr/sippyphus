import 'package:material_ui/material_ui.dart';

import '../update/release_info.dart';
import '../update/update_controller.dart';

Future<void> showUpdateDialog(
    BuildContext context, UpdateController c, ReleaseInfo r) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(controller: c, release: r),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.controller, required this.release});

  final UpdateController controller;
  final ReleaseInfo release;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _busy = false;
  double? _progress;
  String? _error;

  Future<void> _update() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.install(widget.release,
          onProgress: (p) => mounted ? setState(() => _progress = p) : null);
      if (mounted) Navigator.of(context).pop();
    } on UpdateInstallException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.userMessage;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.release;
    return AlertDialog(
      title: Text('Sippyphus ${r.version} is available'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.notes.isNotEmpty) Text(r.notes),
            if (_busy) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(_progress == null
                  ? 'Downloading…'
                  : 'Downloading… ${(_progress! * 100).round()}%'),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () {
                  widget.controller.dismiss();
                  Navigator.of(context).pop();
                },
          child: const Text('Later'),
        ),
        FilledButton(
            onPressed: _busy ? null : _update,
            child: Text(_error == null ? 'Update' : 'Try again')),
      ],
    );
  }
}
