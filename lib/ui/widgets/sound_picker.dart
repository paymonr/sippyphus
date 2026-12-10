import 'package:material_ui/material_ui.dart';

import '../../domain/sounds.dart';

/// Result of [showSoundPicker]: the chosen sound, or null for [noneLabel].
class SoundChoice {
  const SoundChoice(this.sound);
  final AppSound? sound;
}

/// A list of [noneLabel] and the six sounds, each sound with a play button.
/// Returns the choice, or null if the dialog was dismissed.
Future<SoundChoice?> showSoundPicker(
  BuildContext context, {
  required String title,
  required String noneLabel,
  required AppSound? current,
  required void Function(AppSound) onPlay,
}) {
  const none = '';
  return showDialog<SoundChoice>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SingleChildScrollView(
        child: RadioGroup<String>(
          groupValue: current?.storageName ?? none,
          onChanged: (v) =>
              Navigator.pop(c, SoundChoice(AppSound.fromStorageName(v))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(value: none, title: Text(noneLabel)),
              for (final s in AppSound.values)
                RadioListTile<String>(
                  value: s.storageName,
                  title: Text(s.displayName),
                  secondary: IconButton(
                    tooltip: 'Play ${s.displayName}',
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () => onPlay(s),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
      ],
    ),
  );
}
