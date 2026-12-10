// Regenerates the app's sound files. Run from the repo root:
//   dart run tool/make_sounds.dart
// Writes each sound as a Flutter asset (in-app playback) and as an Android
// raw resource (notification sounds). test/tool/sounds_test.dart checks that
// the committed files match this output.

import 'dart:io';

import 'sounds/synth.dart';

void main() {
  for (final name in soundNames) {
    final bytes = renderWav(name);
    for (final dir in ['assets/sounds', 'android/app/src/main/res/raw']) {
      File('$dir/$name.wav')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }
    stdout.writeln('$name: ${bytes.length} bytes');
  }
}
