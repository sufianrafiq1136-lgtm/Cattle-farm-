import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/animal.dart';

/// Centralized species-to-emoji mapping with safe fallback for unknown/legacy values.
String speciesEmojiFor(AnimalSpecies? species) => switch (species) {
  AnimalSpecies.cow => '🐄',
  AnimalSpecies.buffalo => '🐃',
  AnimalSpecies.goat => '🐐',
  AnimalSpecies.sheep => '🐑',
  AnimalSpecies.camel => '🐪',
  AnimalSpecies.other || null => '🐾',
};

/// Consistent rounded emoji container replacing all animal photos across the app.
class AnimalSpeciesAvatar extends StatelessWidget {
  const AnimalSpeciesAvatar({
    super.key,
    required this.species,
    this.width = 56,
    this.height = 56,
    this.borderRadius = 14,
    this.emojiSize,
    this.label,
    this.showSpeciesLabel = false,
  });

  final AnimalSpecies? species;
  final double width;
  final double height;
  final double borderRadius;
  final double? emojiSize;
  final String? label;
  final bool showSpeciesLabel;

  @override
  Widget build(BuildContext context) {
    final emoji = speciesEmojiFor(species);
    final computedSize = emojiSize ?? (height >= 120 ? 64 : height * 0.52);
    final displayLabel = (label != null && label!.trim().isNotEmpty)
        ? label!.trim()
        : (species?.label ?? 'Other');

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.informationSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: TextStyle(fontSize: computedSize, height: 1.1)),
            if (showSpeciesLabel) ...[
              const SizedBox(height: 6),
              Text(
                displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
