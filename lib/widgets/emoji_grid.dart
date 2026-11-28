import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'pressable.dart';

/// The five-across emoji picker used when creating a group or a section.
/// Tiles stretch to fill the row, so it holds together on any width.
class EmojiGrid extends StatelessWidget {
  const EmojiGrid({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.radius = KRadius.card,
    this.maxTileSize = 52,
  });

  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;
  final double radius;
  final double maxTileSize;

  @override
  Widget build(BuildContext context) {
    const spacing = KSpace.s;
    const columns = 5;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tile = (((constraints.maxWidth - spacing * (columns - 1)) /
                    columns)
                .clamp(36.0, maxTileSize))
            .toDouble();

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final emoji in options)
              _EmojiTileButton(
                emoji: emoji,
                size: tile,
                radius: radius,
                selected: emoji == selected,
                onTap: () => onSelected(emoji),
              ),
          ],
        );
      },
    );
  }
}

class _EmojiTileButton extends StatelessWidget {
  const _EmojiTileButton({
    required this.emoji,
    required this.size,
    required this.radius,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final double size;
  final double radius;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: KMotion.fast,
        curve: KMotion.curve,
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? KColors.burgundy08 : KColors.cream,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: selected ? KColors.burgundy : KColors.lightCream,
          ),
        ),
        child: Text(
          emoji,
          style: TextStyle(fontSize: size * 0.45, height: 1),
        ),
      ),
    );
  }
}
