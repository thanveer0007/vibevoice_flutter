import 'package:flutter/material.dart';
import '../models/emotion.dart';
import '../widgets/current_emotion_card.dart';
import '../widgets/emotion_gauge.dart';
import '../widgets/reading_challenge_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isListening = false;
  int _selectedTab = 0;
  Emotion _emotion = Emotion.happy;

  static const _paragraphs = [
    'The rain was falling heavily when Alex reached the old house. A strange sound came from inside. Heart racing, Alex slowly opened the door and discovered something completely unexpected.',
    'After weeks of practice, Maya stepped onto the stage. The crowd grew quiet, the lights shone brightly, and she began to sing with a smile she could not hide.',
    'The morning sun warmed the quiet garden. Birds moved between the branches, and a gentle breeze made the leaves dance peacefully.',
  ];
  int _paragraphIndex = 0;

  void _toggleReading() {
    setState(() {
      _isListening = !_isListening;
      // UI preview only: replace this with real microphone + model results.
      if (!_isListening) _emotion = Emotion.happy;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isListening
              ? 'UI preview: connect microphone analysis to enable real detection.'
              : 'Reading preview stopped.',
        ),
        backgroundColor: const Color(0xFF192B57),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _shuffleParagraph() {
    setState(() {
      _paragraphIndex = (_paragraphIndex + 1) % _paragraphs.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 5, 16, 16),
                child: Column(
                  children: [
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: EmotionGauge(
                        key: ValueKey(_emotion),
                        emotion: _emotion,
                        isListening: _isListening,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ReadingChallengeCard(
                      isListening: _isListening,
                      paragraph: _paragraphs[_paragraphIndex],
                      onStart: _toggleReading,
                      onShuffle: _shuffleParagraph,
                    ),
                    const SizedBox(height: 14),
                    CurrentEmotionCard(
                      emotion: _emotion,
                      confidence: 82,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Emotion shown is a UI preview until AI analysis is connected.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF7F91CB),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 16, 8),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF8C3CFF), Color(0xFF087DFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Vibe',
                        style: TextStyle(color: Colors.white),
                      ),
                      TextSpan(
                        text: 'Voice',
                        style: TextStyle(color: Color(0xFF739BFF)),
                      ),
                    ],
                  ),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Voice Emotion Meter',
                  style: TextStyle(
                    color: Color(0xFFAAB9F5),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings screen can be added next.')),
              );
            },
            icon: const Icon(Icons.settings_rounded),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF142552),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    const labels = ['Home', 'History', 'Genres', 'Profile'];
    const icons = [
      Icons.home_rounded,
      Icons.history_rounded,
      Icons.star_border_rounded,
      Icons.person_outline_rounded,
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF06112D),
        border: Border(top: BorderSide(color: Color(0xFF142653))),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          height: 66,
          backgroundColor: const Color(0xFF06112D),
          indicatorColor: const Color(0xFF24245F),
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) {
            setState(() => _selectedTab = index);
            if (index != 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$labels[index] screen can be added next.')),
              );
            }
          },
          destinations: List.generate(
            labels.length,
            (index) => NavigationDestination(
              icon: Icon(icons[index]),
              selectedIcon: Icon(icons[index], color: const Color(0xFF9C62FF)),
              label: labels[index],
            ),
          ),
        ),
      ),
    );
  }
}
