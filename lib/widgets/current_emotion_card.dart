import 'package:flutter/material.dart';
import '../models/emotion.dart';

class CurrentEmotionCard extends StatelessWidget {
  final Emotion emotion;
  final int confidence;

  const CurrentEmotionCard({
    super.key,
    required this.emotion,
    required this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1940),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFF1B3267)),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: emotion.color.withValues(alpha: .14),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: emotion.color.withValues(alpha: .13),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Text(emotion.emoji, style: const TextStyle(fontSize: 35)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENT EMOTION',
                  style: TextStyle(
                    color: Color(0xFFAAB9F5),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  emotion.label,
                  style: TextStyle(
                    color: emotion.color,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  emotion.description,
                  style: const TextStyle(
                    color: Color(0xFFC0CBF3),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF2D4B88)),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.graphic_eq_rounded,
                    color: Color(0xFFFFC928), size: 19),
                const SizedBox(width: 5),
                Text(
                  '$confidence%',
                  style: const TextStyle(
                    color: Color(0xFFFFD34A),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
