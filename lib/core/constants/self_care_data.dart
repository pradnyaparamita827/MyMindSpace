import 'package:flutter/material.dart';

class SelfCareItem {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<String> forEmotions; // id emosi yang cocok

  const SelfCareItem(
    this.id,
    this.title,
    this.description,
    this.icon,
    this.forEmotions,
  );
}

class SelfCareData {
  static const all = <SelfCareItem>[
    SelfCareItem(
      'rest',
      'Take a short break',
      'Step away from what you are doing and rest for a few minutes.',
      Icons.bedtime_outlined,
      ['tired', 'stressed', 'anxious'],
    ),
    SelfCareItem(
      'music',
      'Listen to music you like',
      'Put on a song or playlist that makes you feel at ease.',
      Icons.headphones_outlined,
      ['sad', 'stressed', 'neutral', 'tired'],
    ),
    SelfCareItem(
      'gratitude',
      'Write down things you are grateful for',
      'List three small things that went well today.',
      Icons.edit_note_outlined,
      ['sad', 'neutral', 'happy', 'calm'],
    ),
    SelfCareItem(
      'stretch',
      'Do some light stretching',
      'Gently stretch your neck, shoulders, and back.',
      Icons.accessibility_new,
      ['tired', 'stressed', 'angry'],
    ),
    SelfCareItem(
      'reach',
      'Reach out to someone you trust',
      'Send a message or call a friend or family member.',
      Icons.chat_bubble_outline,
      ['sad', 'anxious', 'angry'],
    ),
    SelfCareItem(
      'slow',
      'Slow down when things feel overwhelming',
      'Do one thing at a time and let the rest wait for a moment.',
      Icons.spa_outlined,
      ['stressed', 'anxious', 'angry'],
    ),
    SelfCareItem(
      'breathe',
      'Breathe slowly for one minute',
      'Inhale for four counts, exhale for six, and repeat.',
      Icons.air,
      ['anxious', 'angry', 'stressed'],
    ),
    SelfCareItem(
      'walk',
      'Take a short walk outside',
      'A few minutes of fresh air can help you reset.',
      Icons.directions_walk,
      ['neutral', 'calm', 'happy', 'sad'],
    ),
  ];

  static List<SelfCareItem> forEmotion(String emotionId) =>
      all.where((i) => i.forEmotions.contains(emotionId)).toList();
}
