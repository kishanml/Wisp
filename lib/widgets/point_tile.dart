import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'avatar.dart';
import 'controls.dart';
import 'pressable.dart';
import 'surfaces.dart';

/// One open point on the board.
class PointTile extends StatelessWidget {
  const PointTile({
    super.key,
    required this.point,
    required this.author,
    required this.authorLabel,
    required this.commentCount,
    required this.assignee,
    this.assigneeLabel,
    required this.onToggle,
    required this.onOpen,
    this.trailing,
  });

  final Point point;
  final AppUser author;

  /// Whose job this is, or null when it is nobody's.
  final AppUser? assignee;

  /// "You" when it is yours, like [authorLabel]. Falls back to the
  /// assignee's name.
  final String? assigneeLabel;

  /// "You" for your own points.
  final String authorLabel;
  final int commentCount;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  /// The time label in a time-sorted section, or the drag grip in a
  /// manually ordered one.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          KCheckbox(
            value: false,
            semanticLabel: 'Mark ${point.title} as done',
            onChanged: (_) => onToggle(),
          ),
          Expanded(
            child: Pressable(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: KSpace.s,
                  horizontal: 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(point.title, style: KText.body.copyWith(height: 1.35)),
                    const SizedBox(height: 2),
                    _MetaRow(
                      author: author,
                      authorLabel: authorLabel,
                      link: point.link,
                      commentCount: commentCount,
                      assignee: assignee,
                      assigneeLabel: assigneeLabel,
                      reactions: point.reactionsByEmoji,
                    ),
                  ],
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.author,
    required this.authorLabel,
    required this.link,
    required this.commentCount,
    required this.assignee,
    required this.assigneeLabel,
    required this.reactions,
  });

  final AppUser author;
  final String authorLabel;
  final String? link;
  final int commentCount;
  final AppUser? assignee;
  final String? assigneeLabel;
  final Map<String, List<String>> reactions;

  @override
  Widget build(BuildContext context) {
    final style = KText.micro.copyWith(color: KColors.mutedGray);

    return Wrap(
      spacing: KSpace.s,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (assignee != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.userCheck, size: 13, color: KColors.burgundy),
              const SizedBox(width: 4),
              Avatar(user: assignee!, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  assigneeLabel ?? assignee!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.copyWith(color: KColors.burgundy),
                ),
              ),
            ],
          ),
        for (final entry in reactions.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(entry.key, style: const TextStyle(fontSize: 12, height: 1)),
              if (entry.value.length > 1) ...[
                const SizedBox(width: 2),
                Text('${entry.value.length}', style: KText.tabular(style)),
              ],
            ],
          ),
        // The author, unless they are also the one doing it — then the
        // assignee above already names them, and saying it twice read
        // as "Sid Sid".
        if (assignee == null || assignee!.uid != author.uid)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Avatar(user: author, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  authorLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        if (link != null && link!.isNotEmpty)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(linkIcon(link!), size: 13, color: KColors.mutedGray),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  linkDomain(link!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        if (commentCount > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.messageCircle,
                size: 13,
                color: KColors.mutedGray,
              ),
              const SizedBox(width: 4),
              Text('$commentCount', style: KText.tabular(style)),
            ],
          ),
      ],
    );
  }
}

/// A ticked point under the Done header.
class DonePointTile extends StatelessWidget {
  const DonePointTile({
    super.key,
    required this.point,
    required this.doneByLabel,
    required this.onToggle,
    required this.onOpen,
  });

  final Point point;
  final String doneByLabel;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        KCheckbox(
          value: true,
          semanticLabel: 'Move ${point.title} back to the list',
          onChanged: (_) => onToggle(),
        ),
        Expanded(
          child: Pressable(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    point.title,
                    style: KText.body.copyWith(
                      height: 1.35,
                      color: KColors.mutedGray,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: KColors.mutedGray,
                    ),
                  ),
                  Text(
                    'Done by $doneByLabel',
                    style: KText.micro.copyWith(color: KColors.mutedGray),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The grip on the right of a manually ordered point.
class DragGrip extends StatelessWidget {
  const DragGrip({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: Icon(LucideIcons.gripVertical, size: 18, color: KColors.charcoal40),
  );
}
