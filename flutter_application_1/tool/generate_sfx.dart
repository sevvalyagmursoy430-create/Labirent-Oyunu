import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sampleRate = 44100;

void main() {
  final appSfxDir = Directory('assets/sesler');
  final rootSfxDir = Directory('../../sesler');

  if (!appSfxDir.existsSync()) {
    appSfxDir.createSync(recursive: true);
  }

  final files = <String, List<double>>{
    'elmas_kazan.wav': _buildDiamondChime(),
    'tuzak_hasar.wav': _buildTrapDamage(),
    'bolum_bitti.wav': _buildVictoryFanfare(),
  };

  for (final entry in files.entries) {
    final wavBytes = _encodeWav16BitMono(entry.value);
    final appFile = File('${appSfxDir.path}/${entry.key}');
    appFile.writeAsBytesSync(wavBytes);
    stdout.writeln(
      'Generated ${appFile.path} (${wavBytes.length} bytes, '
      '${(entry.value.length / sampleRate).toStringAsFixed(2)}s)',
    );

    if (rootSfxDir.existsSync()) {
      final rootFile = File('${rootSfxDir.path}/${entry.key}');
      rootFile.writeAsBytesSync(wavBytes);
      stdout.writeln('Mirrored ${rootFile.path}');
    }
  }
}

/// 1. Elmas Toplama Sesi: Kristal çınlaması ve peri parıltısı.
List<double> _buildDiamondChime() {
  const duration = 0.62;
  final totalSamples = (sampleRate * duration).round();
  final buffer = List<double>.filled(totalSamples, 0.0);

  const notes = <(double start, double freq, double amp, double decay)>[
    (0.00, 1318.51, 0.42, 0.24), // E6
    (0.055, 1661.22, 0.44, 0.26), // G#6
    (0.110, 1975.53, 0.46, 0.30), // B6
    (0.165, 2637.02, 0.50, 0.36), // E7
    (0.220, 3322.44, 0.22, 0.32), // G#7 sparkle overtone
  ];

  for (final note in notes) {
    final startIdx = (note.$1 * sampleRate).round();
    for (int i = startIdx; i < totalSamples; i++) {
      final t = (i - startIdx) / sampleRate;
      final attack = math.min(1.0, t / 0.005);
      final env = attack * math.exp(-t / note.$4);
      final w = 2.0 * math.pi * note.$2 * t;
      // Glassy celesta/crystal partial blend
      final sample =
          math.sin(w) * 0.68 +
          math.sin(w * 2.0) * 0.22 * math.exp(-t / (note.$4 * 0.6)) +
          math.sin(w * 2.756) * 0.14 * math.exp(-t / (note.$4 * 0.35)) +
          math.sin(w * 4.0) * 0.08 * math.exp(-t / (note.$4 * 0.25));
      buffer[i] += sample * env * note.$3;
    }
  }

  // Gentle fairy shimmer tail
  for (int i = 0; i < totalSamples; i++) {
    final t = i / sampleRate;
    final shimmerEnv =
        math.sin(math.min(1.0, t / 0.18) * math.pi / 2) *
        math.exp(-math.max(0.0, t - 0.12) / 0.20);
    final tremolo = 0.65 + 0.35 * math.sin(2.0 * math.pi * 24.0 * t);
    buffer[i] +=
        (math.sin(2.0 * math.pi * 3951.07 * t) * 0.05 +
            math.sin(2.0 * math.pi * 5274.04 * t) * 0.03) *
        shimmerEnv *
        tremolo;
  }

  return _normalizeAndFade(buffer, targetPeak: 0.88);
}

/// 2. Tuzağa Takılma / Hasar Sesi: Belirgin, hafif dramatik çarpma & uyarı.
List<double> _buildTrapDamage() {
  const duration = 0.48;
  final totalSamples = (sampleRate * duration).round();
  final buffer = List<double>.filled(totalSamples, 0.0);
  final rng = math.Random(4242);

  double phaseLow = 0.0;
  double phaseStingA = 0.0;
  double phaseStingB = 0.0;
  double lpNoise = 0.0;

  for (int i = 0; i < totalSamples; i++) {
    final t = i / sampleRate;

    // 1) Low impact thud (175 Hz -> 46 Hz)
    final lowFreq = 46.0 + 129.0 * math.exp(-t / 0.075);
    phaseLow += 2.0 * math.pi * lowFreq / sampleRate;
    final lowEnv = math.min(1.0, t / 0.004) * math.exp(-t / 0.13);
    final lowPunch = math.sin(phaseLow) * 0.75 + math.sin(phaseLow * 2.0) * 0.25;

    // 2) Dramatic minor/tritone warning descend
    final stingFreqA = 311.13 * (1.0 - 0.26 * (t / duration)); // Eb4 falling
    final stingFreqB = 220.00 * (1.0 - 0.28 * (t / duration)); // A3 falling
    phaseStingA += 2.0 * math.pi * stingFreqA / sampleRate;
    phaseStingB += 2.0 * math.pi * stingFreqB / sampleRate;
    final stingEnv = math.min(1.0, t / 0.008) * math.exp(-t / 0.18);

    double triangle(double ph) => (2.0 / math.pi) * math.asin(math.sin(ph));
    final stingWave =
        (triangle(phaseStingA) * 0.55 +
            math.sin(phaseStingA * 2.0) * 0.20 +
            triangle(phaseStingB) * 0.45);

    // 3) Filtered trap-snap noise burst
    final rawNoise = rng.nextDouble() * 2.0 - 1.0;
    lpNoise = lpNoise * 0.80 + rawNoise * 0.20;
    final snapEnv = math.min(1.0, t / 0.003) * math.exp(-t / 0.045);

    buffer[i] =
        lowPunch * lowEnv * 0.72 +
        stingWave * stingEnv * 0.48 +
        lpNoise * snapEnv * 0.42;
  }

  return _normalizeAndFade(buffer, targetPeak: 0.90);
}

/// 3. Bölüm Bitirme / Kazanma Sesi: Coşkulu, çok notalı masalsı zafer fanfarı.
List<double> _buildVictoryFanfare() {
  const duration = 2.15;
  final totalSamples = (sampleRate * duration).round();
  final buffer = List<double>.filled(totalSamples, 0.0);

  // Celebratory fairy-tale melody notes: (start, length, freq, amp)
  const melody = <(double start, double length, double freq, double amp)>[
    (0.00, 0.16, 523.25, 0.40), // C5
    (0.13, 0.16, 659.25, 0.42), // E5
    (0.26, 0.18, 783.99, 0.44), // G5
    (0.41, 0.24, 1046.50, 0.48), // C6
    (0.62, 0.16, 987.77, 0.40), // B5
    (0.76, 0.16, 880.00, 0.42), // A5
    (0.90, 0.18, 987.77, 0.44), // B5
    (1.05, 0.95, 1046.50, 0.52), // C6 grand finish
  ];

  for (final note in melody) {
    final startIdx = (note.$1 * sampleRate).round();
    final endIdx = math.min(
      totalSamples,
      ((note.$1 + note.$2 + 0.35) * sampleRate).round(),
    );
    for (int i = startIdx; i < endIdx; i++) {
      final t = (i - startIdx) / sampleRate;
      final attack = math.min(1.0, t / 0.012);
      final decayTau = note.$2 * 0.75 + 0.18;
      final env = attack * math.exp(-t / decayTau);
      final vibrato = 1.0 + 0.004 * math.sin(2.0 * math.pi * 5.8 * t);
      final w = 2.0 * math.pi * note.$3 * vibrato * t;
      // Warm orchestral chime + horn timbre
      final wave =
          math.sin(w) * 0.62 +
          math.sin(w * 2.0) * 0.26 +
          math.sin(w * 3.0) * 0.11 * math.exp(-t / 0.25) +
          math.sin(w * 4.0) * 0.06 * math.exp(-t / 0.15);
      buffer[i] += wave * env * note.$4;
    }
  }

  // Warm harp chord accompaniment (C major -> G major -> C major)
  const chords = <(double start, List<double> freqs, double decay, double amp)>[
    (0.00, [261.63, 329.63, 392.00], 0.45, 0.18), // C4 E4 G4
    (0.41, [349.23, 440.00, 523.25], 0.45, 0.17), // F4 A4 C5
    (0.76, [392.00, 493.88, 587.33], 0.38, 0.16), // G4 B4 D5
    (1.05, [261.63, 329.63, 392.00, 523.25, 659.25], 0.85, 0.20), // Grand C
  ];

  for (final chord in chords) {
    for (int n = 0; n < chord.$2.length; n++) {
      final harpStart = chord.$1 + n * 0.018;
      final startIdx = (harpStart * sampleRate).round();
      final freq = chord.$2[n];
      for (int i = startIdx; i < totalSamples; i++) {
        final t = (i - startIdx) / sampleRate;
        final attack = math.min(1.0, t / 0.010);
        final env = attack * math.exp(-t / chord.$3);
        final w = 2.0 * math.pi * freq * t;
        final harp = math.sin(w) * 0.78 + math.sin(w * 2.0) * 0.22;
        buffer[i] += harp * env * chord.$4;
      }
    }
  }

  // Final sparkling fairy bell cascade over grand chord
  const sparkles = <(double start, double freq)>[
    (1.08, 1318.51), // E6
    (1.15, 1567.98), // G6
    (1.22, 2093.00), // C7
    (1.30, 2637.02), // E7
  ];
  for (final sp in sparkles) {
    final startIdx = (sp.$1 * sampleRate).round();
    for (int i = startIdx; i < totalSamples; i++) {
      final t = (i - startIdx) / sampleRate;
      final env = math.min(1.0, t / 0.006) * math.exp(-t / 0.42);
      final w = 2.0 * math.pi * sp.$2 * t;
      buffer[i] += (math.sin(w) * 0.75 + math.sin(w * 2.0) * 0.25) * env * 0.16;
    }
  }

  return _normalizeAndFade(buffer, targetPeak: 0.90);
}

List<double> _normalizeAndFade(
  List<double> samples, {
  double targetPeak = 0.88,
}) {
  double maxAbs = 0.0001;
  for (final s in samples) {
    final absVal = s.abs();
    if (absVal > maxAbs) maxAbs = absVal;
  }

  final gain = targetPeak / maxAbs;
  final fadeOutSamples = math.min(samples.length, (sampleRate * 0.04).round());

  for (int i = 0; i < samples.length; i++) {
    double v = samples[i] * gain;
    // Soft saturation prevents harsh digital clipping
    v = math.atan(v * 1.15) / math.atan(1.15);
    if (i >= samples.length - fadeOutSamples) {
      final rem = (samples.length - 1 - i) / fadeOutSamples;
      v *= rem;
    }
    samples[i] = v.clamp(-1.0, 1.0);
  }
  return samples;
}

Uint8List _encodeWav16BitMono(List<double> samples) {
  final numSamples = samples.length;
  final dataByteLength = numSamples * 2;
  final byteData = ByteData(44 + dataByteLength);

  void writeAscii(int offset, String text) {
    for (int i = 0; i < text.length; i++) {
      byteData.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  byteData.setUint32(4, 36 + dataByteLength, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  byteData.setUint32(16, 16, Endian.little); // PCM header size
  byteData.setUint16(20, 1, Endian.little); // PCM format
  byteData.setUint16(22, 1, Endian.little); // Mono
  byteData.setUint32(24, sampleRate, Endian.little);
  byteData.setUint32(28, sampleRate * 2, Endian.little); // Byte rate
  byteData.setUint16(32, 2, Endian.little); // Block align
  byteData.setUint16(34, 16, Endian.little); // Bits per sample
  writeAscii(36, 'data');
  byteData.setUint32(40, dataByteLength, Endian.little);

  for (int i = 0; i < numSamples; i++) {
    final pcm = (samples[i] * 32767.0).round().clamp(-32768, 32767);
    byteData.setInt16(44 + i * 2, pcm, Endian.little);
  }

  return byteData.buffer.asUint8List();
}
