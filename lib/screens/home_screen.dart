import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/sheet.dart';
import '../widgets/pressable.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';
import 'board_screen.dart';
import 'create_group_screen.dart';
import 'join_screen.dart';
import 'profile_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // If the session came back but the groups listener did not, start
    // it. Does nothing when one is already running.
    context.read<AppState>().ensureSubscribed();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final groups = state.myGroups;
    final me = state.currentUser;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              titleWidget: Row(
                children: [
                  const BrandTile(size: 28),
                  const SizedBox(width: KSpace.s),
                  Text(
                    'Wisp',
                    style: KText.sectionTitle.copyWith(letterSpacing: -0.4),
                  ),
                ],
              ),
              actions: [
                if (me != null)
                  Pressable(
                    onTap: () => showProfileSheet(context),
                    child: Semantics(
                      button: true,
                      label: 'You, ${me.name}',
                      child: Avatar(user: me, size: 36),
                    ),
                  ),
              ],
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
                  Text('Your groups', style: KText.screenTitle),
                  const SizedBox(height: 2),
                  Text(
                    pluralise(groups.length, 'group', 'groups'),
                    style: KText.small.copyWith(color: KColors.mutedGray),
                  ),
                  const SizedBox(height: KSpace.m),
                  if (groups.isEmpty)
                    const EmptyState(
                      title: 'No groups yet',
                      message: 'Start one, or join with a code from a friend.',
                    )
                  else
                    for (final group in groups) ...[
                      _GroupCard(group: group),
                      const SizedBox(height: KSpace.xs),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: KBottomBar(
        child: Row(
          children: [
            Expanded(
              child: GhostButton(
                label: 'Join with code',
                onPressed: () => showJoinWithCodeSheet(context),
              ),
            ),
            const SizedBox(width: KSpace.s),
            Expanded(
              child: PrimaryButton(
                label: 'New group',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CreateGroupScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final activity = state.latestActivity(group.id);
    final members = group.memberIds.map(state.user).toList();

    return KCard(
      onTap: () => openBoard(context, group.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EmojiTile(emoji: group.emoji, fallback: group.name, size: 48),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KText.appBarTitle,
                    ),
                    Text(
                      joinedLabel(group.memberCount, group.maxPeople),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KText.tabular(
                        KText.small,
                      ).copyWith(color: KColors.mutedGray),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KSpace.xs),
              Icon(
                LucideIcons.chevronRight,
                size: 20,
                color: KColors.mutedGray,
              ),
            ],
          ),
          if (activity != null) ...[
            const SizedBox(height: KSpace.sm + 2),
            Row(
              children: [
                AvatarStack(users: members, size: 24),
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Text(
                    activity.describe(state.displayName(activity.actorId)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KText.caption.copyWith(color: KColors.mutedGray),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens the board for a group, clearing anything stacked above home.
void openBoard(BuildContext context, String groupId) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => BoardScreen(groupId: groupId)));
}

/// The sheet hands back a code it has already matched to a group; where
/// that goes next is decided here, once the sheet is out of the way.
Future<void> showJoinWithCodeSheet(BuildContext context) async {
  final code = await showKSheet<String>(
    context: context,
    builder: (_) => const _JoinWithCodeSheet(),
  );
  if (code == null || !context.mounted) return;

  final state = context.read<AppState>();
  final invite = await state.loadInvite(code);
  if (invite == null || !context.mounted) return;

  if (state.amMemberOf(invite.groupId)) {
    openBoard(context, invite.groupId);
    showToast(context, "You're already in ${invite.name}");
    return;
  }

  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => JoinScreen(code: code)));
}

class _JoinWithCodeSheet extends StatefulWidget {
  const _JoinWithCodeSheet();

  @override
  State<_JoinWithCodeSheet> createState() => _JoinWithCodeSheetState();
}

class _JoinWithCodeSheetState extends State<_JoinWithCodeSheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Looks the code up in the public invite document.
  ///
  /// It must not search the groups already on this device: those are
  /// only the ones you belong to, so somebody who is not a member yet —
  /// which is everybody using this sheet — would never find anything.
  Future<void> _find() async {
    final code = _controller.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final invite = await context.read<AppState>().loadInvite(code);
    if (!mounted) return;
    setState(() => _busy = false);

    if (invite == null || !invite.active) {
      setState(() => _error = 'No group found for this code');
      return;
    }
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _controller.text.trim().isNotEmpty;

    return KSheet(
      title: 'Join with a code',
      footer: PrimaryButton(
        label: _busy ? 'Looking…' : 'Find group',
        onPressed: (canSubmit && !_busy) ? _find : null,
      ),
      children: [
        Text(
          "Use this if the invite link didn't open the app.",
          style: KText.body.copyWith(color: KColors.mutedGray),
        ),
        const SizedBox(height: KSpace.l),
        KField(
          label: 'Invite code',
          controller: _controller,
          placeholder: 'e.g. KB7Q2M',
          hint: 'Try KB7Q2M',
          error: _error,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.go,
          textStyle: KText.body.copyWith(letterSpacing: 3),
          inputFormatters: [
            TextInputFormatter.withFunction(
              (_, next) => next.copyWith(text: next.text.toUpperCase()),
            ),
          ],
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _find(),
        ),
      ],
    );
  }
}
