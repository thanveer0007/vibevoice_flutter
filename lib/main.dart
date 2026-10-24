import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'services/audio_feature_analyzer.dart';

void main() {
  runApp(const VibeVoiceApp());
}

const Color navy = Color(0xFF080F2A);
const Color cardColor = Color(0xFF151F42);
const Color lavender = Color(0xFFAAB8FF);
const Color accent = Color(0xFF7164F5);

// LOCAL DEVELOPMENT ONLY:
// Replace the IP with your Windows computer's Wi-Fi IPv4 address from `ipconfig`.
// Use the same development API_KEY value configured in the Python backend's .env.
// Do not ship a shared API key inside a publicly released mobile app.
const String backendBaseUrl = 'http://10.139.176.252:8000';
const String backendApiKey = '5jvCYKjR7ug4N7Eqi1WuOgyquNvfWJWjcVu7X7aMzFo';



class Mood {
  final String name;
  final String emoji;
  final Color color;

  const Mood(this.name, this.emoji, this.color);
}

// These labels match the seven classes returned by the current English model.
const List<Mood> moods = [
  Mood('Angry', '😠', Color(0xFFFF5A64)),
  Mood('Disgust', '🤢', Color(0xFF87C879)),
  Mood('Fear', '😨', Color(0xFFB39DDB)),
  Mood('Happy', '😊', Color(0xFFFFC857)),
  Mood('Neutral', '😐', Color(0xFFB0BEC5)),
  Mood('Sad', '😢', Color(0xFF5798FF)),
  Mood('Surprise', '😲', Color(0xFFFF9F68)),
];

class VibeVoiceApp extends StatelessWidget {
  const VibeVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'VibeVoice',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String paragraph =
      'The rain was falling heavily when Alex reached the old house. '
      'A strange sound came from inside. Heart racing, Alex slowly '
      'opened the door and discovered something completely unexpected.';

  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _recordingPath;

  bool isListening = false;
  bool _isStarting = false;
  bool _isAnalyzing = false;
  String? currentEmotion;
  double confidence = 0.0;
  String _statusMessage =
      'Ready to record. Your voice will be analyzed and saved to the cloud.';

  Mood? get currentMood {
    for (final mood in moods) {
      if (mood.name == currentEmotion) return mood;
    }
    return null;
  }

  @override
  void dispose() {
    unawaited(_disposeRecorder());
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (isListening || _isStarting || _isAnalyzing) return;
    setState(() {
      _isStarting = true;
      _statusMessage = 'Requesting microphone permission...';
    });
    try {
      final status = await Permission.microphone.request();
      if (!mounted) return;
      if (status != PermissionStatus.granted) {
        setState(() {
          _statusMessage = status.isPermanentlyDenied
              ? 'Microphone permission is permanently denied. Enable it in Android settings.'
              : 'Microphone permission was denied. Allow it to record your reading.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required to read aloud.'),
          ),
        );
        return;
      }

      final hasPermission = await _audioRecorder.hasPermission();
      if (!mounted) return;
      if (!hasPermission) {
        setState(() {
          _statusMessage = 'Microphone permission was not granted.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission was not granted.'),
          ),
        );
        return;
      }

      final path = '${Directory.systemTemp.path}${Platform.pathSeparator}'
          'vibevoice-${DateTime.now().microsecondsSinceEpoch}.wav';
      _recordingPath = path;
      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          numChannels: 1,
          sampleRate: 16000,
        ),
        path: path,
      );

      if (!mounted) {
        _recordingPath = null;
        await _audioRecorder.stop();
        await File(path).delete();
        return;
      }
      setState(() {
        isListening = true;
        _statusMessage = 'Recording your voice. Read the paragraph aloud.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          isListening = false;
          _statusMessage = 'Could not start recording: $error';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start recording: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  Future<void> _stopRecording() async {
    if (!isListening) return;

    setState(() {
      isListening = false;
      _isAnalyzing = true;
      _statusMessage = 'Recording stopped. Checking the audio...';
    });

    String? path;
    try {
      path = await _audioRecorder.stop();
      _recordingPath = null;
      if (path == null) {
        throw StateError('The recorder did not return an audio file.');
      }

      final audioBytes = await File(path).readAsBytes();
      final features = AudioFeatureAnalyzer.analyzeWav(audioBytes);
      final durationSeconds = features.duration.inMilliseconds / 1000;

      if (durationSeconds < 1.5) {
        throw StateError(
          'Recording too short (${durationSeconds.toStringAsFixed(1)} s). '
          'Read the paragraph for longer and try again.',
        );
      }
      if (features.isLikelySilence || features.voicedFrameRatio < 0.1) {
        throw StateError(
          'No clear speech detected. Check microphone access and background '
          'noise, then try again.',
        );
      }

      if (!mounted) return;
      setState(() {
        _statusMessage = 'Uploading your voice and analyzing emotion...';
      });

      final result = await _uploadAndAnalyzeRecording(path);
      final rawEmotion = (result['emotion'] ?? '').toString();
      if (rawEmotion.trim().isEmpty) {
        throw const FormatException(
          'The server response did not contain an emotion label.',
        );
      }

      final emotion = _normalizeEmotion(rawEmotion);
      final confidenceValue = result['confidence'];
      final resultConfidence = confidenceValue is num
          ? confidenceValue.toDouble().clamp(0.0, 1.0).toDouble()
          : 0.0;
      final recordingId = (result['recording_id'] ?? '').toString();

      if (!mounted) return;
      setState(() {
        currentEmotion = emotion;
        confidence = resultConfidence;
        _isAnalyzing = false;
        _statusMessage = recordingId.isEmpty
            ? 'Analysis complete. The recording and result were saved to Supabase.'
            : 'Analysis complete. Recording and result saved to Supabase. '
                'ID: ${recordingId.substring(0, recordingId.length < 8 ? recordingId.length : 8)}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _statusMessage = 'Could not analyze the recording: $error';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recording analysis failed: $error')),
      );
    } finally {
      try {
        if (path != null) {
          final recording = File(path);
          if (await recording.exists()) await recording.delete();
        }
      } catch (error) {
        debugPrint('Could not remove temporary recording: $error');
      }
      if (mounted && _isAnalyzing) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  Future<Map<String, dynamic>> _uploadAndAnalyzeRecording(
    String recordingPath,
  ) async {
    if (backendBaseUrl.contains('YOUR_COMPUTER_IP')) {
      throw StateError(
        'Set backendBaseUrl in main.dart to your computer IPv4 address.',
      );
    }
    if (backendApiKey == 'PASTE_YOUR_DEVELOPMENT_API_KEY_HERE' ||
        backendApiKey.trim().isEmpty) {
      throw StateError(
        'Set backendApiKey in main.dart to the development API key from .env.',
      );
    }

    final uri = Uri.parse('$backendBaseUrl/analyze');
    final request = http.MultipartRequest('POST', uri)
      ..headers['X-API-Key'] = backendApiKey;
    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        recordingPath,
        filename: 'vibevoice-recording.wav',
      ),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 180),
    );
    final response = await http.Response.fromStream(streamedResponse).timeout(
      const Duration(seconds: 30),
    );

    Map<String, dynamic> responseData;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object from the server.');
      }
      responseData = decoded;
    } catch (_) {
      throw HttpException(
        'The server returned an unreadable response '
        '(HTTP ${response.statusCode}).',
      );
    }

    if (response.statusCode != 200) {
      final detail = responseData['detail']?.toString() ?? 'Unknown server error';
      throw HttpException('Server error ${response.statusCode}: $detail');
    }

    return responseData;
  }

  String _normalizeEmotion(String label) {
    final value = label.trim().toLowerCase().replaceAll('_', ' ').replaceAll('-', ' ');
    if (value.contains('anger') || value.contains('angry')) return 'Angry';
    if (value.contains('disgust')) return 'Disgust';
    if (value.contains('fear')) return 'Fear';
    if (value.contains('happ') || value.contains('joy')) return 'Happy';
    if (value.contains('neutral') || value.contains('calm')) return 'Neutral';
    if (value.contains('sad')) return 'Sad';
    if (value.contains('surpris')) return 'Surprise';
    return label.trim().isEmpty
        ? 'Unknown'
        : '${label.trim()[0].toUpperCase()}${label.trim().substring(1)}';
  }

  Future<void> _toggleListening() async {
    if (isListening) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _disposeRecorder() async {
    var path = _recordingPath;
    try {
      if (await _audioRecorder.isRecording()) {
        path = await _audioRecorder.stop() ?? path;
      }
    } catch (error) {
      debugPrint('Error stopping microphone during dispose: $error');
    } finally {
      _recordingPath = null;
      try {
        if (path != null) {
          final recording = File(path);
          if (await recording.exists()) await recording.delete();
        }
      } catch (error) {
        debugPrint(
            'Could not remove temporary recording during dispose: $error');
      }
      await _audioRecorder.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'VibeVoice',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Read aloud. Feel the moment.',
              style: TextStyle(fontSize: 12, color: lavender),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double gaugeWidth = math.max(
              0.0,
              math.min(constraints.maxWidth - 24, 360.0),
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SizedBox(
                      width: gaugeWidth,
                      height: 300,
                      child: EmotionGauge(
                        emotion: currentEmotion ?? '',
                        isListening: isListening,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  buildParagraphCard(),
                  const SizedBox(height: 26),
                  buildEmotionCard(currentMood),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget buildParagraphCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF303D68)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.menu_book_rounded, color: Color(0xFFA99AFF)),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Your Reading Challenge',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            children: [
              MoodTag(label: 'Drama'),
              MoodTag(label: 'Medium'),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            paragraph,
            style: const TextStyle(
              fontSize: 15,
              height: 1.65,
              color: Color(0xFFE0E7FF),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isStarting || _isAnalyzing ? null : _toggleListening,
              style: ElevatedButton.styleFrom(
                backgroundColor: isListening ? const Color(0xFFB83D52) : accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                isListening ? Icons.stop_rounded : Icons.mic_rounded,
              ),
              label: Text(
                _isStarting
                    ? 'Starting...'
                    : _isAnalyzing
                        ? 'Analyzing...'
                        : isListening
                            ? 'Stop Reading'
                            : 'Start Reading',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusMessage,
            style: const TextStyle(
              fontSize: 12,
              color: lavender,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmotionCard(Mood? mood) {
    final emotionColor = mood?.color ?? lavender;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: emotionColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CURRENT EMOTION',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
              color: lavender,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(mood?.emoji ?? '—', style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mood?.name ?? 'Not analyzed',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: emotionColor,
                  ),
                ),
              ),
              if (mood != null && confidence > 0)
                Text(
                  '${(confidence * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: confidence,
              minHeight: 7,
              backgroundColor: const Color(0xFF303D68),
              valueColor: AlwaysStoppedAnimation<Color>(emotionColor),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _statusMessage,
            style: const TextStyle(
              color: lavender,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class EmotionGauge extends StatelessWidget {
  final String emotion;
  final bool isListening;

  const EmotionGauge({
    super.key,
    required this.emotion,
    required this.isListening,
  });

  @override
  Widget build(BuildContext context) {
    final int selectedIndex = moods.indexWhere((mood) => mood.name == emotion);

    return CustomPaint(
      painter: GaugePainter(
        selectedIndex: selectedIndex,
      ),
      child: Center(
        child: Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            color: cardColor,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF485681)),
          ),
          child: Icon(
            isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
            color: Colors.white,
            size: 36,
          ),
        ),
      ),
    );
  }
}

class GaugePainter extends CustomPainter {
  final int selectedIndex;

  GaugePainter({required this.selectedIndex});

  @override
  void paint(Canvas canvas, Size size) {
    const double totalSweep = 260 * math.pi / 180;
    final double segmentSweep = totalSweep / moods.length;
    const double startAngle = 140 * math.pi / 180;
    const double gap = 0.025;

    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(
      size.width * 0.36,
      size.height * 0.43,
    );
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    for (int i = 0; i < moods.length; i++) {
      canvas.drawArc(
        rect,
        startAngle + i * segmentSweep + gap / 2,
        segmentSweep - gap,
        false,
        Paint()
          ..color = moods[i].color
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == selectedIndex ? 21 : 18
          ..strokeCap = StrokeCap.round,
      );
    }

    if (selectedIndex >= 0) {
      final double baseAngle =
          startAngle + selectedIndex * segmentSweep + segmentSweep / 2;
      final Offset needleEnd = Offset(
        center.dx + (radius - 23) * math.cos(baseAngle),
        center.dy + (radius - 23) * math.sin(baseAngle),
      );

      canvas.drawLine(
        center,
        needleEnd,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );

      canvas.drawCircle(center, 7, Paint()..color = Colors.white);
    }

    for (int i = 0; i < moods.length; i++) {
      final double labelAngle =
          startAngle + i * segmentSweep + segmentSweep / 2;

      final Offset position = Offset(
        center.dx + (radius + 27) * math.cos(labelAngle),
        center.dy + (radius + 27) * math.sin(labelAngle),
      );

      final TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: moods[i].emoji,
          style: const TextStyle(fontSize: 20),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          position.dx - textPainter.width / 2,
          position.dy - textPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex;
  }
}

class MoodTag extends StatelessWidget {
  final String label;

  const MoodTag({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF27345D),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFD5DCFF),
          fontSize: 12,
        ),
      ),
    );
  }
}
