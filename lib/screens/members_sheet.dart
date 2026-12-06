import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/sheet.dart';
import '../widgets/surfaces.dart';

/// Who is in this group, reached by tapping the name in the board's
/// header.
///
/// Read-only on purpose: everything that changes a group already lives
/// in its settings, and this is the question people actually ask mid-
/// conversation — "who else can see this?"
Future<void> showMembersSheet(BuildContext context, String groupId) {
  return showKSheet<void>(
    context: context,
    builder: (_) => _MembersSheet(groupId: groupId),
  );
}

class _MembersSheet extends StatelessWidget {
  const _MembersSheet({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(groupId);
    if (group == null) return const SizedBox.shrink();

    return KSheet(
      title: group.name,
      children: [
        Row(
          children: [
            EmojiTile(
              emoji: group.emoji,
              fallback: group.name,
              size: 44,
              radius: KRadius.tile,
            ),
            const SizedBox(width: KSpace.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.template.listLabel, style: KText.body),
                  Text(
                    joinedLabel(group.memberCount, group.maxPeople),
                    style: KText.tabular(
                      KText.bodyS,
                    ).copyWith(color: KColors.mutedGray),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpace.l),
        Text('In this group', style: KText.small),
        const SizedBox(height: KSpace.xs),
        for (final uid in group.memberIds)
          _MemberLine(
            member: state.user(uid),
            isOwner: group.ownerId == uid,
            isMe: state.myUid == uid,
          ),
        if (group.memberCount < group.maxPeople) ...[
          const SizedBox(height: KSpace.s),
          Row(
            children: [
              Icon(
                LucideIcons.userPlus,
                size: 16,
                color: KColors.mutedGray,
              ),
              const SizedBox(width: KSpace.xs),
              Expanded(
                child: Text(
                  'Room for '
                  '${group.maxPeople - group.memberCount} more. '
                  'Share the invite link to add somebody.',
                  style: KText.caption.copyWith(color: KColors.mutedGray),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MemberLine extends StatelessWidget {
  const _MemberLine({
    required this.member,
    required this.isOwner,
    required this.isMe,
  });

  final AppUser member;
  final bool isOwner;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Avatar(user: member, size: 32),
          const SizedBox(width: KSpace.sm),
          Expanded(
            child: Text(
              isMe ? '${member.name} (you)' : member.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KText.body,
            ),
          ),
          if (isOwner) const SoftBadge('Owner'),
        ],
      ),
    );
  }
}
