import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/failures.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/templates.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/controls.dart';
import '../widgets/emoji_grid.dart';
import '../widgets/fields.dart';
import '../widgets/sheet.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';

class GroupSettingsScreen extends StatefulWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  Future<void> _toggleInvite(Group group, bool on) async {
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.setInviteActive(group.id, on));
    if (!mounted || !ok) return;
    showToast(context, on ? 'Invite link is on' : 'Invite link is off');
  }

  Future<void> _newLink(Group group) async {
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.rotateInviteCode(group.id));
    if (!mounted || !ok) return;
    showToast(context, 'New link ready. The old one no longer works.');
  }

  Future<void> _removeMember(Group group, AppUser member) async {
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.removeMember(group.id, member.uid),
    );
    if (!mounted || !ok) return;
    showToast(context, '${member.name} removed');
  }

  Future<void> _leave(Group group) async {
    final navigator = Navigator.of(context);
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.leaveGroup(group.id));
    if (!mounted || !ok) return;
    navigator.popUntil((route) => route.isFirst);
    showToast(navigator.context, 'You left ${group.name}');
  }

  Future<void> _confirmDelete(Group group) async {
    final confirmed = await showKSheet<bool>(
      context: context,
      builder: (_) => _DeleteConfirmSheet(group: group),
    );
    if (confirmed != true || !mounted) return;

    final navigator = Navigator.of(context);
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.deleteGroup(group.id));
    if (!mounted || !ok) return;
    navigator.popUntil((route) => route.isFirst);
    showToast(navigator.context, 'Deleted ${group.name}');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(widget.groupId);
    if (group == null) return const Scaffold();

    final isOwner = group.isOwner(state.myUid);
    final owner = state.user(group.ownerId);
    _name ??= TextEditingController(text: group.name);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              leading: AppBarIconButton(
                icon: LucideIcons.arrowLeft,
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: 'Group settings',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KSpace.gutter,
                  KSpace.xs,
                  KSpace.gutter,
                  KSpace.l,
                ),
                children: [
                  KField(
                    label: 'Group name',
                    controller: _name,
                    enabled: isOwner,
                    onChanged: (value) =>
                        state.renameGroup(group.id, value),
                  ),
                  if (isOwner) ...[
                    const SizedBox(height: KSpace.l + 4),
                    Text('Emoji', style: KText.small),
                    const SizedBox(height: KSpace.xs),
                    EmojiGrid(
                      options: kGroupEmoji,
                      selected: group.emoji,
                      onSelected: (emoji) =>
                          state.setGroupEmoji(group.id, emoji),
                    ),
                    const SizedBox(height: KSpace.l + 4),
                    Text('Invite link', style: KText.small),
                    const SizedBox(height: KSpace.xs),
                    KCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              KSpace.sm,
                              4,
                              4,
                              4,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    group.inviteActive
                                        ? 'Link is on'
                                        : 'Link is off',
                                    style: KText.body,
                                  ),
                                ),
                                KSwitch(
                                  value: group.inviteActive,
                                  onChanged: (on) => _toggleInvite(group, on),
                                ),
                              ],
                            ),
                          ),
                          const KDivider(),
                          Padding(
                            padding: const EdgeInsets.all(KSpace.sm),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        group.inviteLink,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: KText.body,
                                      ),
                                      Text(
                                        'A new link stops the old one '
                                        'working.',
                                        style: KText.caption.copyWith(
                                          color: KColors.mutedGray,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: KSpace.xs),
                                GhostButton(
                                  label: 'New link',
                                  small: true,
                                  onPressed: () => _newLink(group),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: KSpace.l),
                    KCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Max people', style: KText.body),
                                Text(
                                  joinedLabel(
                                    group.memberCount,
                                    group.maxPeople,
                                  ),
                                  style: KText.tabular(
                                    KText.caption,
                                  ).copyWith(color: KColors.mutedGray),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: KSpace.xs),
                          // A couple's limit is fixed at two, so there is
                          // nothing to step through.
                          if (group.template.fixedMaxPeople != null)
                            Padding(
                              padding: const EdgeInsets.only(right: KSpace.sm),
                              child: Text(
                                '${group.maxPeople}',
                                style: KText.tabular(KText.sectionTitle),
                              ),
                            )
                          else
                            KStepper(
                              value: group.maxPeople,
                              // Never below the number of people already in.
                              min: group.memberCount < 2
                                  ? 2
                                  : group.memberCount,
                              max: 50,
                              onChanged: (value) =>
                                  state.setMaxPeople(group.id, value),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: KSpace.l),
                  Text(
                    'Members · ${group.memberCount}',
                    style: KText.small,
                  ),
                  const SizedBox(height: KSpace.xs),
                  KCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < group.memberIds.length; i++) ...[
                          if (i > 0) const KDivider(),
                          _MemberRow(
                            member: state.user(group.memberIds[i]),
                            isOwner: group.ownerId == group.memberIds[i],
                            isMe: state.myUid == group.memberIds[i],
                            onRemove:
                                isOwner &&
                                    group.memberIds[i] != state.myUid
                                ? () => _removeMember(
                                    group,
                                    state.user(group.memberIds[i]),
                                  )
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isOwner) ...[
                    const SizedBox(height: KSpace.sm),
                    Text(
                      'Only ${owner.name} can change the invite link, limit '
                      'and members.',
                      style: KText.caption.copyWith(color: KColors.mutedGray),
                    ),
                  ],
                  const SizedBox(height: KSpace.l + 4),
                  if (isOwner)
                    DarkButton(
                      label: 'Delete group',
                      onPressed: () => _confirmDelete(group),
                    )
                  else
                    GhostButton(
                      label: 'Leave group',
                      onPressed: () => _leave(group),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.isOwner,
    required this.isMe,
    required this.onRemove,
  });

  final AppUser member;
  final bool isOwner;
  final bool isMe;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(KSpace.sm, 4, 4, 4),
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
          if (isOwner)
            const SoftBadge('Owner')
          else if (isMe)
            const SoftBadge('You'),
          if (onRemove != null)
            AppBarIconButton(
              icon: LucideIcons.userMinus,
              tooltip: 'Remove ${member.name}',
              onPressed: onRemove,
            )
          else
            const SizedBox(width: KSpace.xs),
        ],
      ),
    );
  }
}

/// The app's only destructive confirm.
class _DeleteConfirmSheet extends StatelessWidget {
  const _DeleteConfirmSheet({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    return KSheet(
      title: 'Delete ${group.name}?',
      children: [
        Text(
          'This removes ${group.name}, its sections, points and comments '
          'for all ${group.memberCount} members.',
          style: KText.body.copyWith(color: KColors.charcoal82),
        ),
        const SizedBox(height: KSpace.m),
        Row(
          children: [
            Expanded(
              child: GhostButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: KSpace.s),
            Expanded(
              child: DarkButton(
                label: 'Delete group',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
