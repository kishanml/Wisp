import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'pressable.dart';
import 'surfaces.dart';

/// A tick box that cannot be ticked. A view link has no controls that
/// change anything, so this is the only kind of checkbox it shows.
class StaticCheck extends StatelessWidget {
  const StaticCheck({super.key, required this.done, this.size = 18});

  final bool done;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: done ? KColors.accentFill : KColors.cream,
          borderRadius: BorderRadius.circular(KRadius.checkbox),
          border: Border.all(
            color: done ? KColors.accentFill : KColors.charcoal55,
          ),
        ),
        child: done
            ? Icon(
                LucideIcons.check,
                size: size * 0.67,
                color: KColors.onAccent,
              )
            : null,
      ),
    );
  }
}

/// One point from a snapshot. Display only.
class SnapshotPointTile extends StatelessWidget {
  const SnapshotPointTile({
    super.key,
    required this.point,
    this.onOpenLink,
    this.compact = false,
  });

  final SnapshotPoint point;
  final VoidCallback? onOpenLink;

  /// Tighter spacing, for the shareable image.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final local = point.localDateTime;
    final metaStyle = KText.micro.copyWith(color: KColors.mutedGray);

    return KCard(
      padding: EdgeInsets.symmetric(
        horizontal: KSpace.sm,
        vertical: compact ? KSpace.s : KSpace.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: StaticCheck(done: point.done),
          ),
          const SizedBox(width: KSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.title,
                  style: KText.body.copyWith(
                    height: 1.35,
                    color: point.done ? KColors.mutedGray : KColors.charcoal,
                    decoration: point.done
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: KColors.mutedGray,
                  ),
                ),
                if ((point.note ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    point.note!,
                    style: KText.caption.copyWith(color: KColors.charcoal82),
                  ),
                ],
                if (point.addedBy != null || (point.link ?? '').isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: KSpace.s,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (point.addedBy != null)
                        Text('Added by ${point.addedBy}', style: metaStyle),
                      if ((point.link ?? '').isNotEmpty)
                        _LinkChip(
                          link: point.link!,
                          onTap: onOpenLink,
                          style: metaStyle,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (local != null) ...[
            const SizedBox(width: KSpace.xs),
            Text(
              tileTimeLabel(local, allDay: point.allDay),
              style: KText.tabular(
                KText.caption,
              ).copyWith(color: KColors.charcoal),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({required this.link, required this.onTap, required this.style});

  final String link;
  final VoidCallback? onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(linkIcon(link), size: 13, color: KColors.mutedGray),
        const SizedBox(width: 4),
        // Shortens rather than running off the card: a long domain used
        // to overflow, and in a release build that is silently clipped —
        // in the shared picture, too.
        Flexible(
          child: Text(
            linkDomain(link),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(
              color: onTap == null ? KColors.mutedGray : KColors.burgundy,
            ),
          ),
        ),
      ],
    );
    return onTap == null ? row : Pressable(onTap: onTap, child: row);
  }
}

/// A whole section from a snapshot: its header, then its points, with day
/// headers when the section is sorted by date and time.
class SnapshotSectionView extends StatelessWidget {
  const SnapshotSectionView({
    super.key,
    required this.section,
    this.onOpenLink,
    this.compact = false,
    this.showHeader = true,
  });

  final SnapshotSection section;
  final void Function(String link)? onOpenLink;
  final bool compact;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];

    if (showHeader) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: KSpace.s),
          child: Row(
            children: [
              if (section.emoji.trim().isNotEmpty) ...[
                Text(
                  section.emoji,
                  style: const TextStyle(fontSize: 18, height: 1.2),
                ),
                const SizedBox(width: KSpace.xs),
              ],
              Expanded(
                child: Text(
                  section.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KText.sectionTitle,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (section.points.isEmpty) {
      children.add(
        Text(
          'Nothing here yet.',
          style: KText.small.copyWith(color: KColors.mutedGray),
        ),
      );
    }

    String? currentHeader;
    for (final point in section.points) {
      if (section.sortMode == SortMode.time) {
        final local = point.localDateTime;
        final header = local == null ? 'No date' : dayHeader(local);
        if (header != currentHeader) {
          currentHeader = header;
          children.add(
            Padding(
              padding: EdgeInsets.only(
                top: children.isEmpty ? 0 : KSpace.s,
                bottom: KSpace.xs,
                left: 2,
              ),
              child: Text(
                header,
                style: KText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: KColors.mutedGray,
                ),
              ),
            ),
          );
        }
      }

      children
        ..add(
          SnapshotPointTile(
            point: point,
            compact: compact,
            onOpenLink: onOpenLink == null || (point.link ?? '').isEmpty
                ? null
                : () => onOpenLink!(point.link!),
          ),
        )
        ..add(const SizedBox(height: KSpace.xs));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
