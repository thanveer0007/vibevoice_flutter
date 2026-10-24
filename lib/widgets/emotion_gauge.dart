import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/emotion.dart';

class EmotionGauge extends StatelessWidget {
  final Emotion emotion;
  final bool isListening;

  const EmotionGauge({
    super.key,
    required this.emotion,
    required this.isListening,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 285,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, 410.0);
          return Center(
            child: SizedBox(
              width: width,
              height: 285,
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size(width, 285),
                    painter: _GaugePainter(),
                  ),
                  _MoodLabel(
                    left: width * .20,
                    top: 43,
                    emotion: Emotion.happy,
                    selected: emotion == Emotion.happy,
                  ),
                  _MoodLabel(
                    left: width * .64,
                    top: 43,
                    emotion: Emotion.angry,
                    selected: emotion == Emotion.angry,
                  ),
                  _MoodLabel(
                    left: width * .04,
                    top: 155,
                    emotion: Emotion.calm,
                    selected: emotion == Emotion.calm,
                  ),
                  _MoodLabel(
                    left: width * .77,
                    top: 155,
                    emotion: Emotion.sad,
                    selected: emotion == Emotion.sad,
                  ),
                  Positioned.fill(
                    child: Center(
                      child: Transform.rotate(
                        angle: _needleAngle(emotion),
                        child: Container(
                          width: 7,
                          height: 112,
                          margin: const EdgeInsets.only(bottom: 102),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: const Color(0xFFF4F5FF),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x666B8CFF),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 102,
                      height: 102,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF123D8D), Color(0xFF091735)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: const Color(0xFF318CFF),
                          width: 4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF287BFF).withValues(alpha: .3),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: Icon(
                        isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Four equal 65-degree zones across the 260-degree arc.
  double _needleAngle(Emotion value) {
    switch (value) {
      case Emotion.happy:
        return -0.48;
      case Emotion.angry:
        return 0.48;
      case Emotion.sad:
        return 1.25;
      case Emotion.calm:
        return -1.25;
    }
  }
}

class _MoodLabel extends StatelessWidget {
  final double left;
  final double top;
  final Emotion emotion;
  final bool selected;

  const _MoodLabel({
    required this.left,
    required this.top,
    required this.emotion,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: selected ? 49 : 43,
            height: selected ? 49 : 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: emotion.color.withValues(alpha: selected ? .28 : .18),
              border: selected
                  ? Border.all(color: emotion.color, width: 2)
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: emotion.color.withValues(alpha: .25),
                        blurRadius: 14,
                      )
                    ]
                  : [],
            ),
            child: Text(emotion.emoji, style: const TextStyle(fontSize: 25)),
          ),
          const SizedBox(height: 5),
          Text(
            emotion.label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFFE3E9FF),
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, 158);
    final radius = math.min(size.width * .43, 166.0);
    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = math.pi * 1.22;
    const totalSweep = math.pi * 260 / 180;
    final segmentSweep = totalSweep / 4;
    const colors = [
      Color(0xFFFFC928), // Happy
      Color(0xFFFF465F), // Angry
      Color(0xFF168CFF), // Sad
      Color(0xFF00D9A5), // Calm
    ];

    // Draw four equal segments with a small visual gap between them.
    for (var i = 0; i < 4; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 42
        ..strokeCap = StrokeCap.round
        ..color = colors[i];
      final angle = startAngle + i * segmentSweep;
      canvas.drawArc(
        rect,
        angle,
        segmentSweep - .025,
        false,
        paint,
      );
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 48
        ..color = colors[i].withValues(alpha: .08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawArc(rect, angle, segmentSweep - .025, false, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
