// Synthesises Sippyphus's sounds as WAV files. Pure Dart, no Flutter.
//
// Bloop, Drip, Gulp and Plip are the redesign mockup's Web Audio recipes.
// Glug and Pop are ports of Gemini's "cooler glug" and "bubble pop".
// The party chime is the pool-party mockups' `playPartyChime()`: five rising
// plips (C5 E5 G5 B5 C6), played when a drink reaches the day's goal.
// Everything is generated from fixed seeds, so the output is reproducible.

import 'dart:math' as math;
import 'dart:typed_data';

const sampleRate = 44100;
const soundNames = ['bloop', 'drip', 'glug', 'gulp', 'plip', 'pop'];

/// The goal-reached chime: an in-app asset only, never a drink or reminder sound.
const partyChimeName = 'party';

const _twoPi = 2 * math.pi;

/// The named sound as a 44.1 kHz, 16-bit, mono WAV file, peaking at -3 dBFS.
Uint8List renderWav(String name) {
  final samples = switch (name) {
    'plip' => _plips(0.23, [(0.0, 650.0, 1500.0, 0.16, 0.4)]),
    'bloop' => _plips(0.29, [(0.0, 220.0, 620.0, 0.22, 0.45), (0.09, 380.0, 900.0, 0.14, 0.2)]),
    'gulp' => _plips(0.57, [(0.0, 300.0, 110.0, 0.16, 0.55), (0.34, 280.0, 100.0, 0.16, 0.5)]),
    'drip' => _plips(0.81, [
        (0.0, 900.0, 1700.0, 0.15, 0.35),
        (0.28, 750.0, 1450.0, 0.15, 0.32),
        (0.56, 600.0, 1200.0, 0.18, 0.3),
      ]),
    'glug' => _glug(math.Random(20260405)),
    'pop' => _pop(math.Random(20260402)),
    // 0.1 s of lead-in, so the chime lands just after the drink sound.
    partyChimeName => _plips(0.72, [
        for (final (i, f) in [523.0, 659.0, 784.0, 988.0, 1046.0].indexed) (0.1 + i * 0.075, f, f * 1.04, 0.2, 0.15),
      ]),
    _ => throw ArgumentError.value(name, 'name', 'not a Sippyphus sound'),
  };
  return _encodeWav(_finish(samples));
}

/// Sine "plips" as in the mockup: pitch glides exponentially from f0 to f1
/// over the first 35% of the note, gain rises in 8 ms then decays
/// exponentially. Notes start 20 ms in.
List<double> _plips(double seconds, List<(double, double, double, double, double)> notes) {
  final buf = List<double>.filled((seconds * sampleRate).round(), 0);
  for (final (at, f0, f1, len, vol) in notes) {
    final start = ((0.02 + at) * sampleRate).round();
    final end = math.min(buf.length, start + ((len + 0.03) * sampleRate).round());
    final glide = len * 0.35;
    var phase = 0.0;
    for (var i = start; i < end; i++) {
      final t = (i - start) / sampleRate;
      final f = t < glide ? f0 * math.pow(f1 / f0, t / glide) : f1;
      final g = t < 0.008
          ? 0.0001 * math.pow(vol / 0.0001, t / 0.008)
          : t < len
              ? vol * math.pow(0.0001 / vol, (t - 0.008) / (len - 0.008))
              : 0.0001;
      phase += _twoPi * f / sampleRate;
      buf[i] += g * math.sin(phase);
    }
  }
  return buf;
}

/// Three hollow glugs from a water-cooler jug (Gemini's "cooler glug").
List<double> _glug(math.Random rng) {
  final n = (1.2 * sampleRate).toInt();
  final buf = List<double>.filled(n, 0);
  for (final (t0, f0, amp) in [(0.04, 185.0, 0.85), (0.34, 205.0, 0.95), (0.64, 228.0, 1.00)]) {
    final start = (t0 * sampleRate).toInt();
    final jug = _Biquad.bandpass(f0 * 3.1, 3.0);
    var phase = 0.0;
    for (var i = start; i < math.min(n, start + (0.36 * sampleRate).toInt()); i++) {
      final dt = (i - start) / sampleRate;
      final dip = -0.15 * math.exp(-math.pow((dt - 0.032) / 0.022, 2));
      final rise = 0.38 * (1 - math.exp(-dt / 0.09));
      phase += _twoPi * f0 * (1 + dip + rise) / sampleRate;
      final env = (1 - math.exp(-dt / 0.009)) * math.exp(-dt / 0.082);
      final tone = math.sin(phase) +
          0.26 * math.sin(2 * phase) +
          0.08 * math.exp(-dt / 0.026) * math.sin(3.1 * phase);
      final thump = 0.14 * math.exp(-dt / 0.015) * jug.process(_noise(rng));
      buf[i] += amp * (env * tone + thump);
    }
  }
  return buf;
}

/// A bubble rising underwater and popping at the surface (Gemini's "bubble pop").
List<double> _pop(math.Random rng) {
  final n = (0.8 * sampleRate).toInt();
  final buf = List<double>.filled(n, 0);

  const riseDur = 0.34;
  final riseStart = (0.02 * sampleRate).toInt();
  var phase = 0.0;
  for (var i = riseStart; i < math.min(n, riseStart + (riseDur * sampleRate).toInt()); i++) {
    final dt = (i - riseStart) / sampleRate;
    final u = dt / riseDur;
    final wobble = 1 + 0.045 * math.sin(_twoPi * 16 * dt);
    phase += _twoPi * (230 + 530 * math.pow(u, 1.7)) * wobble / sampleRate;
    final env = math.pow(math.sin(math.pi * u), 0.7);
    buf[i] += 0.42 * env * (math.sin(phase) + 0.12 * math.sin(2 * phase));
  }

  for (final (t0, fStart, fSpan, fTau, ampTau, amp) in [
    (0.35, 680.0, 900.0, 0.016, 0.028, 1.00),
    (0.49, 920.0, 930.0, 0.012, 0.020, 0.42),
  ]) {
    final start = (t0 * sampleRate).toInt();
    var p = 0.0;
    for (var i = start; i < n; i++) {
      final dt = (i - start) / sampleRate;
      if (dt > 0.25) break;
      p += _twoPi * (fStart + fSpan * (1 - math.exp(-dt / fTau))) / sampleRate;
      final env = (1 - math.exp(-dt / 0.0015)) * math.exp(-dt / ampTau);
      buf[i] += amp * env * (math.sin(p) + 0.15 * math.sin(2 * p));
    }
  }

  final splash = _Biquad.bandpass(2400, 2.2);
  final sStart = (0.35 * sampleRate).toInt();
  for (var i = sStart; i < math.min(n, sStart + (0.08 * sampleRate).toInt()); i++) {
    final dt = (i - sStart) / sampleRate;
    buf[i] += 0.12 * math.exp(-dt / 0.014) * splash.process(_noise(rng));
  }
  return buf;
}

double _noise(math.Random rng) => rng.nextDouble() * 2 - 1;

/// Constant 0 dB peak gain bandpass biquad (direct form II transposed).
class _Biquad {
  _Biquad.bandpass(double freq, double q) {
    final w0 = _twoPi * freq / sampleRate;
    final alpha = math.sin(w0) / (2 * q);
    final a0 = 1 + alpha;
    b0 = alpha / a0;
    b2 = -alpha / a0;
    a1 = -2 * math.cos(w0) / a0;
    a2 = (1 - alpha) / a0;
  }

  late final double b0, b2, a1, a2;
  double _z1 = 0, _z2 = 0;

  double process(double x) {
    final y = b0 * x + _z1;
    _z1 = -a1 * y + _z2;
    _z2 = b2 * x - a2 * y;
    return y;
  }
}

/// Removes DC, fades in over 8 ms and out over 25 ms (raised cosine, so the
/// first and last samples are 0), then normalises the peak to -3 dBFS.
List<double> _finish(List<double> s) {
  final mean = s.fold(0.0, (a, b) => a + b) / s.length;
  final out = [for (final x in s) x - mean];
  final n = out.length;
  final fadeIn = math.min((0.008 * sampleRate).toInt(), n ~/ 2);
  final fadeOut = math.min((0.025 * sampleRate).toInt(), n ~/ 2);
  for (var i = 0; i < fadeIn; i++) {
    out[i] *= 0.5 * (1 - math.cos(math.pi * i / fadeIn));
  }
  for (var i = 0; i < fadeOut; i++) {
    out[n - 1 - i] *= 0.5 * (1 - math.cos(math.pi * i / fadeOut));
  }
  final peak = out.fold(0.0, (m, x) => math.max(m, x.abs()));
  final scale = math.pow(10, -3 / 20) / peak;
  return [for (final x in out) x * scale];
}

Uint8List _encodeWav(List<double> samples) {
  final dataBytes = samples.length * 2;
  final b = ByteData(44 + dataBytes);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    b.setInt16(44 + i * 2, (samples[i] * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  return b.buffer.asUint8List();
}
