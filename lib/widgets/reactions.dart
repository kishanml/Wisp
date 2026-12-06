import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'emoji_keyboard.dart';
import 'pressable.dart';
import 'sheet.dart';

/// The handful offered without opening anything. Everything else is
/// behind the panel.
const kQuickReactions = <String>['👍', '❤️', '😂', '🎉', '👀', '🙏'];

/// The reaction row under a point: a chip per emoji with a count, and
/// a way to add one.
class ReactionBar extends StatelessWidget {
  const ReactionBar({
    super.key,
    required this.reactions,
    required this.myUid,
    required this.onReact,
  });

  /// `{emoji: [uid, ...]}`.
  final Map<String, List<String>> reactions;
  final String myUid;
  final ValueChanged<String> onReact;

  @override
  Widget build(BuildContext context) {
    final entries = reactions.entries.toList()
      // Most-reacted first, then alphabetically so the order is stable
      // rather than shuffling every time somebody taps.
      ..sort((a, b) {
        final byCount = b.value.length.compareTo(a.value.length);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });

    return Wrap(
      spacing: KSpace.xs,
      runSpacing: KSpace.xs,
      children: [
        for (final entry in entries)
          _ReactionChip(
            emoji: entry.key,
            count: entry.value.length,
            mine: entry.value.contains(myUid),
            onTap: () => onReact(entry.key),
          ),
        _AddReaction(onPicked: onReact),
      ],
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    required this.emoji,
    required this.count,
    required this.mine,
    required this.onTap,
  });

  final String emoji;
  final int count;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: mine,
      label: '$emoji $count',
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: KMotion.fast,
          curve: KMotion.curve,
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.xs,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: mine ? KColors.burgundy08 : KColors.charcoal04,
            borderRadius: BorderRadius.circular(KRadius.pill),
            border: Border.all(
              color: mine ? KColors.burgundy : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 14, height: 1)),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: KText.tabular(KText.caption).copyWith(
                  color: mine ? KColors.burgundy : KColors.mutedGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddReaction extends StatelessWidget {
  const _AddReaction({required this.onPicked});

  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add a reaction',
      child: Pressable(
        onTap: () async {
          final picked = await showReactionPicker(context);
          if (picked != null) onPicked(picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.xs,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: KColors.charcoal04,
            borderRadius: BorderRadius.circular(KRadius.pill),
          ),
          child: Icon(
            LucideIcons.smilePlus,
            size: 15,
            color: KColors.mutedGray,
          ),
        ),
      ),
    );
  }
}

/// Six common ones up front, the whole panel underneath. Most reactions
/// are one of the six, and making those a single tap is the point.
Future<String?> showReactionPicker(BuildContext context) {
  return showKSheet<String>(
    context: context,
    builder: (sheetContext) => KSheet(
      title: 'React',
      children: [
        Wrap(
          spacing: KSpace.xs,
          runSpacing: KSpace.xs,
          children: [
            for (final emoji in kQuickReactions)
              Pressable(
                onTap: () => Navigator.of(sheetContext).pop(emoji),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: KColors.cream,
                    borderRadius: BorderRadius.circular(KRadius.tile),
                    border: Border.all(color: KColors.lightCream),
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 24, height: 1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: KSpace.m),
        EmojiKeyboard(
          height: 240,
          onPick: (emoji) => Navigator.of(sheetContext).pop(emoji),
        ),
      ],
    ),
  );
}
