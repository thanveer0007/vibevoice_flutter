import 'package:flutter/material.dart';

enum Emotion { happy, angry, sad, calm }

extension EmotionInfo on Emotion {
  String get label {
    switch (this) {
      case Emotion.happy:
        return 'Happy';
      case Emotion.angry:
        return 'Angry';
      case Emotion.sad:
        return 'Sad';
      case Emotion.calm:
        return 'Calm';
    }
  }

  String get emoji {
    switch (this) {
      case Emotion.happy:
        return '😊';
      case Emotion.angry:
        return '😠';
      case Emotion.sad:
        return '😢';
      case Emotion.calm:
        return '😌';
    }
  }

  Color get color {
    switch (this) {
      case Emotion.happy:
        return const Color(0xFFFFC928);
      case Emotion.angry:
        return const Color(0xFFFF465F);
      case Emotion.sad:
        return const Color(0xFF168CFF);
      case Emotion.calm:
        return const Color(0xFF00D9A5);
    }
  }

  String get description {
    switch (this) {
      case Emotion.happy:
        return 'Your voice sounds cheerful!';
      case Emotion.angry:
        return 'Your voice sounds intense.';
      case Emotion.sad:
        return 'Your voice sounds subdued.';
      case Emotion.calm:
        return 'Your voice sounds relaxed.';
    }
  }
}
