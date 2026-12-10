import 'package:audioplayers/audioplayers.dart';

import '../domain/sounds.dart';

abstract class SoundPlayer {
  Future<void> play(AppSound sound);
}

class NoopSoundPlayer implements SoundPlayer {
  @override
  Future<void> play(AppSound sound) async {}
}

/// Plays the bundled sound files. Short sounds mix with whatever else is
/// playing and follow the phone's silent and vibrate modes.
class AudioplayersSoundPlayer implements SoundPlayer {
  final _player = AudioPlayer();

  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> play(AppSound sound) async {
    await _player.stop();
    await _player.play(AssetSource(sound.assetPath), ctx: _context);
  }
}
