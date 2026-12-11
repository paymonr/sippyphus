import 'package:material_ui/material_ui.dart';

import '../../domain/sounds.dart';

/// An inline list of [noneLabel] and the six sounds, each sound with a play
/// button. [onPick] gets the chosen sound, or null for [noneLabel].
class SoundList extends StatelessWidget {
  const SoundList({
    super.key,
    required this.noneLabel,
    required this.noneDescription,
    required this.current,
    required this.onPick,
    required this.onPlay,
  });

  final String noneLabel, noneDescription;
  final AppSound? current;
  final ValueChanged<AppSound?> onPick;
  final ValueChanged<AppSound> onPlay;

  static const _none = '';

  @override
  Widget build(BuildContext context) {
    return RadioGroup<String>(
      groupValue: current?.storageName ?? _none,
      onChanged: (v) => onPick(AppSound.fromStorageName(v)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RadioListTile<String>(value: _none, title: Text(noneLabel), subtitle: Text(noneDescription)),
        for (final s in AppSound.values)
          RadioListTile<String>(
            value: s.storageName,
            title: Text(s.displayName),
            secondary: IconButton(
              tooltip: 'Play ${s.displayName}',
              icon: const Icon(Icons.play_arrow_rounded),
              onPressed: () => onPlay(s),
            ),
          ),
      ]),
    );
  }
}
