import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/sounds.dart';

import '../../tool/sounds/synth.dart';

class Wav {
  Wav(Uint8List bytes) : data = ByteData.sublistView(bytes) {
    String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
    riff = tag(0);
    wave = tag(8);
    format = data.getUint16(20, Endian.little);
    channels = data.getUint16(22, Endian.little);
    rate = data.getUint32(24, Endian.little);
    bits = data.getUint16(34, Endian.little);
    final dataTag = tag(36);
    final size = data.getUint32(40, Endian.little);
    samples = [
      for (var i = 0; i < size ~/ 2; i++) data.getInt16(44 + i * 2, Endian.little)
    ];
    hasDataChunk = dataTag == 'data' && 44 + size == bytes.length;
  }

  final ByteData data;
  late final String riff, wave;
  late final int format, channels, rate, bits;
  late final List<int> samples;
  late final bool hasDataChunk;

  double get seconds => samples.length / rate;
  int get peak => samples.fold(0, (m, s) => s.abs() > m ? s.abs() : m);
}

void main() {
  test('the generator knows exactly the six app sounds', () {
    expect(soundNames, AppSound.values.map((s) => s.storageName).toList());
  });

  for (final name in soundNames) {
    group(name, () {
      late Wav w;
      setUpAll(() => w = Wav(renderWav(name)));

      test('is 44.1 kHz 16-bit mono PCM WAV', () {
        expect(w.riff, 'RIFF');
        expect(w.wave, 'WAVE');
        expect(w.format, 1);
        expect(w.channels, 1);
        expect(w.rate, 44100);
        expect(w.bits, 16);
        expect(w.hasDataChunk, isTrue);
      });

      test('is between 0.15 and 2.5 seconds', () {
        expect(w.seconds, inInclusiveRange(0.15, 2.5));
      });

      test('peaks at -3 dBFS', () {
        expect(w.peak, inInclusiveRange(23196, 23198));
      });

      test('starts and ends silent, so it does not click', () {
        expect(w.samples.first, 0);
        expect(w.samples.last, 0);
      });

      test('renders the same bytes every time', () {
        expect(renderWav(name), renderWav(name));
      });

      test('committed asset and Android raw resource match the generator', () {
        final asset = File('assets/sounds/$name.wav').readAsBytesSync();
        final raw = File('android/app/src/main/res/raw/$name.wav').readAsBytesSync();
        expect(asset, renderWav(name));
        expect(raw, asset);
      });
    });
  }

  group('party chime', () {
    late Wav w;
    setUpAll(() => w = Wav(renderWav(partyChimeName)));

    test('is 44.1 kHz 16-bit mono PCM WAV, short, peaking at -3 dBFS', () {
      expect(w.format, 1);
      expect(w.channels, 1);
      expect(w.rate, 44100);
      expect(w.bits, 16);
      expect(w.hasDataChunk, isTrue);
      expect(w.seconds, inInclusiveRange(0.4, 1.2));
      expect(w.peak, inInclusiveRange(23196, 23198));
    });

    test('starts and ends silent', () {
      expect(w.samples.first, 0);
      expect(w.samples.last, 0);
    });

    test('is not one of the drink or reminder sounds', () {
      expect(soundNames, isNot(contains(partyChimeName)));
    });

    test('committed asset matches the generator', () {
      expect(File('assets/sounds/$partyChimeName.wav').readAsBytesSync(), renderWav(partyChimeName));
    });
  });

  test('an unknown sound name is refused', () {
    expect(() => renderWav('kazoo'), throwsArgumentError);
  });

  test('release builds keep the raw sound resources', () {
    final keep = File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    expect(keep, contains('@raw/*'));
  });

  test('the sound assets are bundled', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/sounds/'));
  });
}
