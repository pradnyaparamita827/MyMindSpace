import 'package:flutter/material.dart';

import '../core/constants/emotions.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import 'emotion_face.dart';

/// Kartu pilihan emosi (seperti layar "Mood Status" pada referensi).
class EmotionCard extends StatelessWidget {
  const EmotionCard({
    super.key,
    required this.emotion,
    required this.selected,
    required this.onTap,
  });

  final Emotion emotion;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: emotion.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(AppDimens.gapMd + 2),
          decoration: BoxDecoration(
            color: emotion.boldColor,
            borderRadius: BorderRadius.circular(AppDimens.radiusTile),
            border: Border.all(
              color: selected ? emotion.onBold : Colors.transparent,
              width: 3,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 0,
                top: 0,
                child: Text(
                  emotion.label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: emotion.onBold,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                bottom: 0,
                child: EmotionFace(
                  emotion: emotion,
                  size: 54,
                  color: emotion.boldFace,
                  featureColor: emotion.boldFeature,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selected
                        ? emotion.onBold
                        : Colors.white.withAlpha(200),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    selected ? Icons.check : Icons.add,
                    size: 18,
                    color: selected ? emotion.boldColor : AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
