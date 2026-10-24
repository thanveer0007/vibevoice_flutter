import 'dart:math' as math;
import 'dart:typed_data';

class AudioFeatures {
  const AudioFeatures({
    required this.duration,
    required this.sampleRate,
    required this.rms,
    required this.loudnessDbfs,
    required this.meanPitchHz,
    required this.voicedFrameRatio,
  });

  final Duration duration;
  final int sampleRate;
  final double rms;
  final double loudnessDbfs;
  final double? meanPitchHz;
  final double voicedFrameRatio;

  bool get isLikelySilence => rms < 0.008;
}

class AudioFeatureAnalyzer {
  static AudioFeatures analyzeWav(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 44 ||
        _readString(bytes, 0, 4) != 'RIFF' ||
        _readString(bytes, 8, 4) != 'WAVE') {
      throw const FormatException('The recording is not a valid WAV file.');
    }

    int? sampleRate;
    int? channels;
    int? bitsPerSample;
    int? audioFormat;
    int? samplesOffset;
    int? samplesLength;

    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final chunkId = _readString(bytes, offset, 4);
      final chunkLength = data.getUint32(offset + 4, Endian.little);
      final chunkDataOffset = offset + 8;
      final chunkEnd = chunkDataOffset + chunkLength;
      if (chunkEnd > bytes.length) {
        throw const FormatException(
            'The recording contains a truncated WAV chunk.');
      }

      if (chunkId == 'fmt ') {
        if (chunkLength < 16) {
          throw const FormatException('The WAV format chunk is incomplete.');
        }
        audioFormat = data.getUint16(chunkDataOffset, Endian.little);
        channels = data.getUint16(chunkDataOffset + 2, Endian.little);
        sampleRate = data.getUint32(chunkDataOffset + 4, Endian.little);
        bitsPerSample = data.getUint16(chunkDataOffset + 14, Endian.little);
      } else if (chunkId == 'data') {
        samplesOffset = chunkDataOffset;
        samplesLength = chunkLength;
      }

      offset = chunkEnd + (chunkLength.isOdd ? 1 : 0);
    }

    if (audioFormat != 1 ||
        channels != 1 ||
        bitsPerSample != 16 ||
        sampleRate == null ||
        sampleRate == 0 ||
        samplesOffset == null ||
        samplesLength == null) {
      throw const FormatException(
        'Expected mono, 16-bit PCM WAV audio with a valid sample rate.',
      );
    }

    final sampleCount = samplesLength ~/ 2;
    if (sampleCount == 0) {
      throw const FormatException('The recording contains no audio samples.');
    }

    final samples = List<double>.generate(
      sampleCount,
      (index) {
        return data.getInt16(samplesOffset! + index * 2, Endian.little) /
            32768.0;
      },
      growable: false,
    );

    var sumSquares = 0.0;
    for (final sample in samples) {
      sumSquares += sample * sample;
    }
    final rms = math.sqrt(sumSquares / sampleCount);

    const frameLengthMs = 40;
    final frameLength = math.max(1, sampleRate * frameLengthMs ~/ 1000);
    final pitches = <double>[];
    var voicedFrames = 0;
    var totalFrames = 0;

    for (var start = 0;
        start + frameLength <= samples.length;
        start += frameLength) {
      totalFrames++;
      final frame = samples.sublist(start, start + frameLength);
      final frameRms = _rms(frame);
      if (frameRms < 0.01) continue;

      final pitch = _estimatePitch(frame, sampleRate);
      if (pitch != null) {
        pitches.add(pitch);
        voicedFrames++;
      }
    }

    final meanPitch = pitches.isEmpty
        ? null
        : pitches.reduce((sum, pitch) => sum + pitch) / pitches.length;

    return AudioFeatures(
      duration: Duration(microseconds: sampleCount * 1000000 ~/ sampleRate),
      sampleRate: sampleRate,
      rms: rms,
      loudnessDbfs:
          rms == 0 ? double.negativeInfinity : 20 * math.log(rms) / math.ln10,
      meanPitchHz: meanPitch,
      voicedFrameRatio: totalFrames == 0 ? 0 : voicedFrames / totalFrames,
    );
  }

  static double _rms(List<double> samples) {
    var sumSquares = 0.0;
    for (final sample in samples) {
      sumSquares += sample * sample;
    }
    return math.sqrt(sumSquares / samples.length);
  }

  static double? _estimatePitch(List<double> frame, int sampleRate) {
    final minLag = math.max(1, sampleRate ~/ 400);
    final maxLag = math.min(frame.length ~/ 2, sampleRate ~/ 75);
    var bestLag = 0;
    var bestCorrelation = 0.0;

    for (var lag = minLag; lag <= maxLag; lag++) {
      var correlation = 0.0;
      var leftEnergy = 0.0;
      var rightEnergy = 0.0;
      for (var i = 0; i + lag < frame.length; i++) {
        final left = frame[i];
        final right = frame[i + lag];
        correlation += left * right;
        leftEnergy += left * left;
        rightEnergy += right * right;
      }
      final denominator = math.sqrt(leftEnergy * rightEnergy);
      final double normalized =
          denominator == 0 ? 0.0 : correlation / denominator;
      if (normalized > bestCorrelation) {
        bestCorrelation = normalized;
        bestLag = lag;
      }
    }

    if (bestLag == 0 || bestCorrelation < 0.3) return null;
    return sampleRate / bestLag;
  }

  static String _readString(Uint8List bytes, int offset, int length) {
    return String.fromCharCodes(bytes.sublist(offset, offset + length));
  }
}
