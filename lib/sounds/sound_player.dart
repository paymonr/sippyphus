import 'package:audioplayers/audioplayers.dart';

import '../domain/sounds.dart';

abstract class SoundPlayer {
  Future<void> play(AppSound sound);

  /// The short chime when a drink reaches the day's goal. It plays alongside
  /// the drink sound rather than cutting it off.
  Future<void> playPartyChime();
}

class NoopSoundPlayer implements SoundPlayer {
  @override
  Future<void> play(AppSound sound) async {}

  @override
  Future<void> playPartyChime() async {}
}

/// Plays the bundled sound files. Short sounds mix with whatever else is
/// playing and follow the phone's silent and vibrate modes.
class AudioplayersSoundPlayer implements SoundPlayer {
  final _player = AudioPlayer();
  final _chime = AudioPlayer();

  /// The chime's asset path, under `assets/` (synthesised by tool/make_sounds.dart).
  static const partyChimePath = 'sounds/party.wav';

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

  @override
  Future<void> playPartyChime() async {
    await _chime.stop();
    await _chime.play(AssetSource(partyChimePath), ctx: _context);
  }
}
