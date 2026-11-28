import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'pressable.dart';
import 'surfaces.dart';

/// One section in the scrolling row above the board. The count is how
/// many points are still open.
///
/// Deliberately no emoji: the section's own emoji already appears where
/// the section is named, and repeating it across a row of chips turns
/// the top of the board into a wall of pictures.
class SectionChip extends StatelessWidget {
  const SectionChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? KColors.offWhite : KColors.charcoal;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: KMotion.fast,
            curve: KMotion.curve,
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.sm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: selected ? KColors.burgundy : KColors.cream,
              borderRadius: BorderRadius.circular(KRadius.pill),
              border: Border.all(
                color: selected ? KColors.burgundy : KColors.lightCream,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: KText.small.copyWith(color: foreground),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Opacity(
                    opacity: 0.7,
                    child: Text(
                      '$count',
                      style: KText.tabular(
                        KText.small,
                      ).copyWith(color: foreground),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dashed "+ Section" chip at the end of the row.
class AddSectionChip extends StatelessWidget {
  const AddSectionChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Center(
          child: DashedBorder(
            color: KColors.charcoal55,
            radius: KRadius.pill,
            child: const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: KSpace.sm,
                vertical: 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.plus, size: 14, color: KColors.charcoal),
                  SizedBox(width: 6),
                  Text('Section', style: KText.small),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
