import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'emoji_picker_sheet.dart';
import 'pressable.dart';
import 'surfaces.dart';

/// An optional emoji: nothing until somebody wants one.
///
/// There used to be a grid of nine picks with one already selected,
/// which meant every group and section had an emoji whether anyone
/// chose it or not. Now the tile shows the name's initial until
/// somebody opens the picker, and they can take it off again.
class EmojiField extends StatelessWidget {
  const EmojiField({
    super.key,
    required this.emoji,
    required this.name,
    required this.onChanged,
    this.tileSize = 52,
    this.radius = KRadius.card,
  });

  /// Empty when there is none.
  final String emoji;

  /// Used for the initial shown in place of an emoji.
  final String name;

  /// Called with the new emoji, or with '' when it is removed.
  final ValueChanged<String> onChanged;

  final double tileSize;
  final double radius;

  bool get _hasEmoji => emoji.trim().isNotEmpty;

  Future<void> _choose(BuildContext context) async {
    final picked = await showCustomEmojiSheet(
      context,
      current: _hasEmoji ? emoji : null,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: _hasEmoji ? 'Emoji $emoji, change it' : 'Choose an emoji',
          child: Pressable(
            onTap: () => _choose(context),
            child: EmojiTile(
              emoji: emoji,
              fallback: name,
              size: tileSize,
              radius: radius,
            ),
          ),
        ),
        const SizedBox(width: KSpace.sm),
        Expanded(
          child: Wrap(
            spacing: KSpace.xs,
            runSpacing: KSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Action(
                icon: LucideIcons.smilePlus,
                label: _hasEmoji ? 'Change' : 'Add emoji',
                onTap: () => _choose(context),
              ),
              if (_hasEmoji)
                _Action(
                  icon: LucideIcons.x,
                  label: 'Remove',
                  muted: true,
                  onTap: () => onChanged(''),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colour = muted ? KColors.mutedGray : KColors.burgundy;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: KSpace.sm),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(KRadius.pill),
          border: Border.all(color: KColors.lightCream),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colour),
            const SizedBox(width: 6),
            // Shrinks rather than overflowing on a narrow phone with
            // large text, where even a short label can run out of room.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KText.small.copyWith(color: colour),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
