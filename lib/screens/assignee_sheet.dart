import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/pressable.dart';
import '../widgets/sheet.dart';

/// Picks who a point belongs to.
///
/// Returns the chosen uid, the empty string for "nobody", or null if
/// the sheet was dismissed — three outcomes, because clearing an
/// assignment and backing out are not the same thing.
Future<String?> showAssigneeSheet(
  BuildContext context, {
  required String groupId,
  required String? current,
}) {
  return showKSheet<String>(
    context: context,
    builder: (_) => _AssigneeSheet(groupId: groupId, current: current),
  );
}

class _AssigneeSheet extends StatelessWidget {
  const _AssigneeSheet({required this.groupId, required this.current});

  final String groupId;
  final String? current;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(groupId);
    if (group == null) return const SizedBox.shrink();

    return KSheet(
      title: 'Who is doing this?',
      children: [
        for (final uid in group.memberIds)
          _Choice(
            label: uid == state.myUid
                ? '${state.user(uid).name} (you)'
                : state.user(uid).name,
            leading: Avatar(user: state.user(uid), size: 32),
            selected: uid == current,
            onTap: () => Navigator.of(context).pop(uid),
          ),
        const SizedBox(height: KSpace.xs),
        _Choice(
          label: 'Nobody in particular',
          leading: Icon(
            LucideIcons.userMinus,
            size: 20,
            color: KColors.mutedGray,
          ),
          selected: current == null || current!.isEmpty,
          // Empty string, not null: null would be indistinguishable
          // from dismissing the sheet.
          onTap: () => Navigator.of(context).pop(''),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.leading,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Widget leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.sm,
          vertical: KSpace.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? KColors.burgundy08 : Colors.transparent,
          borderRadius: BorderRadius.circular(KRadius.card),
          border: Border.all(
            color: selected ? KColors.burgundy : KColors.lightCream,
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 32, height: 32, child: Center(child: leading)),
            const SizedBox(width: KSpace.sm),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KText.body,
              ),
            ),
            if (selected)
              Icon(LucideIcons.check, size: 18, color: KColors.burgundy),
          ],
        ),
      ),
    );
  }
}
