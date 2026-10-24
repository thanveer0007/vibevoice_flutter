import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vibevoice/services/audio_feature_analyzer.dart';

void main() {
  group('AudioFeatureAnalyzer', () {
    test('measures duration, loudness, and pitch from mono PCM WAV', () {
      final features = AudioFeatureAnalyzer.analyzeWav(_wav(
        seconds: 2,
        sample: (index, sampleRate) =>
            0.2 * math.sin(2 * math.pi * 200 * index / sampleRate),
      ));

      expect(features.duration, const Duration(seconds: 2));
      expect(features.sampleRate, 16000);
      expect(features.rms, closeTo(0.2 / math.sqrt2, 0.01));
      expect(features.meanPitchHz, closeTo(200, 5));
      expect(features.isLikelySilence, isFalse);
    });

    test('identifies silence without assigning an emotion', () {
      final features = AudioFeatureAnalyzer.analyzeWav(
        _wav(seconds: 2, sample: (_, __) => 0),
      );

      expect(features.isLikelySilence, isTrue);
      expect(features.meanPitchHz, isNull);
      expect(features.voicedFrameRatio, 0);
    });

    test('rejects invalid input', () {
      expect(
        () => AudioFeatureAnalyzer.analyzeWav(Uint8List(8)),
        throwsFormatException,
      );
    });
  });
}

Uint8List _wav({
  required int seconds,
  required double Function(int index, int sampleRate) sample,
}) {
  const sampleRate = 16000;
  const channels = 1;
  const bytesPerSample = 2;
  final sampleCount = seconds * sampleRate;
  final dataLength = sampleCount * channels * bytesPerSample;
  final bytes = Uint8List(44 + dataLength);
  final data = ByteData.sublistView(bytes);

  void writeAscii(int offset, String value) {
    for (var index = 0; index < value.length; index++) {
      bytes[offset + index] = value.codeUnitAt(index);
    }
  }

  writeAscii(0, 'RIFF');
  data.setUint32(4, bytes.length - 8, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, channels, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * channels * bytesPerSample, Endian.little);
  data.setUint16(32, channels * bytesPerSample, Endian.little);
  data.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  data.setUint32(40, dataLength, Endian.little);

  for (var index = 0; index < sampleCount; index++) {
    final value = (sample(index, sampleRate).clamp(-1.0, 1.0) * 32767).round();
    data.setInt16(44 + index * bytesPerSample, value, Endian.little);
  }
  return bytes;
}
