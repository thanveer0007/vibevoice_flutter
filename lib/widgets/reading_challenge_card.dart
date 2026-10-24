import 'package:flutter/material.dart';

class ReadingChallengeCard extends StatelessWidget {
  final bool isListening;
  final String paragraph;
  final VoidCallback onStart;
  final VoidCallback onShuffle;

  const ReadingChallengeCard({
    super.key,
    required this.isListening,
    required this.paragraph,
    required this.onStart,
    required this.onShuffle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1940),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF293F80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: Colors.white, size: 27),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Your Reading Challenge',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              _Tag(label: 'Drama', color: const Color(0xFF9B4DFF)),
              const SizedBox(width: 6),
              const _Tag(label: 'Medium', color: Color(0xFF244C87)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF10224B),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFF1D3264)),
            ),
            child: Text(
              paragraph,
              style: const TextStyle(
                color: Color(0xFFF0F3FF),
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.mic_rounded, color: Color(0xFF00E0C0), size: 23),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  isListening
                      ? 'Listening… read the paragraph naturally.'
                      : 'Read this paragraph aloud to begin.',
                  style: const TextStyle(
                    color: Color(0xFFAAB9F5),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF515EFF), Color(0xFF8C32F5)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: onStart,
                      icon: Icon(
                        isListening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                      ),
                      label: Text(
                        isListening ? 'Stop Reading' : 'Start Reading',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 54,
                width: 54,
                child: OutlinedButton(
                  onPressed: onShuffle,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: Color(0xFF354B8C)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Icon(Icons.shuffle_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .2),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: .7)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: Colors.white.withValues(alpha: .95),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
