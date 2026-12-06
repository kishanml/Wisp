import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/failures.dart';
import '../core/format.dart';
import '../core/gradients.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';
import 'board_screen.dart';

/// Opened from a `/join/{code}` link or from the code sheet.
///
/// Everything here comes from the public invite document. Someone who is
/// not a member cannot read the group itself — that is what the rules
/// are for — so the invite carries just enough to decide with: the name,
/// the emoji, how full it is and who else is in.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.code});

  final String code;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late Future<InvitePreview?> _invite;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _invite = context.read<AppState>().loadInvite(widget.code);
  }

  /// Opened from a link there is nothing below this screen, so back goes
  /// to the groups list rather than nowhere.
  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/');
    }
  }

  void _open(String groupId) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => BoardScreen(groupId: groupId)),
    );
  }

  Future<void> _join(InvitePreview invite) async {
    setState(() => _busy = true);
    final state = context.read<AppState>();
    JoinResult? result;
    await guard(context, () async {
      result = await state.joinWithCode(widget.code);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (result == null) return;

    switch (result!.outcome) {
      case JoinOutcome.joined:
        _open(invite.groupId);
        showToast(context, 'You joined ${invite.name}');
      case JoinOutcome.alreadyMember:
        _open(invite.groupId);
      case JoinOutcome.full:
        showToast(context, 'This group is full');
      case JoinOutcome.inactive:
        showToast(context, 'This invite link is turned off');
      case JoinOutcome.notFound:
        showToast(context, 'No group found for this code');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HeroBackground(
        child: SafeArea(
          child: FutureBuilder<InvitePreview?>(
            future: _invite,
            builder: (context, snapshot) {
              final invite = snapshot.data;
              final loading =
                  snapshot.connectionState == ConnectionState.waiting;

              return Column(
                children: [
                  KAppBar(
                    leading: AppBarIconButton(
                      icon: LucideIcons.arrowLeft,
                      tooltip: 'Back',
                      onPressed: _back,
                    ),
                    titleWidget: Text(
                      'Code ${widget.code.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KText.bodyS.copyWith(color: KColors.mutedGray),
                    ),
                  ),
                  Expanded(
                    child: loading
                        ? Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: KColors.burgundy,
                              ),
                            ),
                          )
                        : invite == null
                        ? const _NoGroup()
                        : _JoinBody(invite: invite),
                  ),
                  if (!loading && invite != null)
                    _JoinActions(
                      invite: invite,
                      busy: _busy,
                      onJoin: () => _join(invite),
                      onOpen: () => _open(invite.groupId),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NoGroup extends StatelessWidget {
  const _NoGroup();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(KSpace.l),
      child: EmptyState(
        title: 'Nothing here',
        message: 'No group found for this code. Ask whoever invited you to '
            'send a new link.',
      ),
    ),
  );
}

class _JoinBody extends StatelessWidget {
  const _JoinBody({required this.invite});

  final InvitePreview invite;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.l),
      child: Column(
        children: [
          const SizedBox(height: KSpace.xxl),
          Text(
            '${invite.ownerName} invited you to',
            style: KText.small.copyWith(color: KColors.mutedGray),
          ),
          const SizedBox(height: KSpace.m),
          EmojiTile(
            emoji: invite.emoji,
            fallback: invite.name,
            size: 88,
            radius: 20,
            plain: true,
          ),
          const SizedBox(height: KSpace.m),
          Text(
            invite.name,
            textAlign: TextAlign.center,
            style: KText.screenTitleL,
          ),
          const SizedBox(height: KSpace.xs),
          Text(
            '${invite.template.listLabel} · '
            '${joinedLabel(invite.joined, invite.maxPeople)}',
            style: KText.tabular(
              KText.bodyS,
            ).copyWith(color: KColors.mutedGray),
          ),
          const SizedBox(height: KSpace.l),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: KSpace.xs,
            runSpacing: KSpace.xs,
            children: [
              for (final name in invite.memberNames) _MemberChip(name: name),
            ],
          ),
          const SizedBox(height: KSpace.xxl),
        ],
      ),
    );
  }
}

class _MemberChip extends StatelessWidget {
  const _MemberChip({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    // The invite carries names but not uids, so the avatar tint is
    // hashed from the name here rather than from the member's id.
    final stand = AppUser(uid: name, name: name);

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, KSpace.sm, 4),
      decoration: BoxDecoration(
        color: KColors.cream,
        borderRadius: BorderRadius.circular(KRadius.pill),
        border: Border.all(color: KColors.lightCream),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(user: stand, size: 26),
          const SizedBox(width: KSpace.xs),
          Text(name, style: KText.bodyS),
        ],
      ),
    );
  }
}

class _JoinActions extends StatelessWidget {
  const _JoinActions({
    required this.invite,
    required this.busy,
    required this.onJoin,
    required this.onOpen,
  });

  final InvitePreview invite;
  final bool busy;
  final VoidCallback onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final alreadyIn = context.select<AppState, bool>(
      (state) => state.amMemberOf(invite.groupId),
    );
    final full = invite.isFull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(KSpace.l, 0, KSpace.l, KSpace.l),
      child: Column(
        children: [
          if (alreadyIn) ...[
            Text(
              "You're already in",
              style: KText.small.copyWith(color: KColors.mutedGray),
            ),
            const SizedBox(height: KSpace.xs),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(label: 'Open group', onPressed: onOpen),
            ),
          ] else ...[
            if (full) ...[
              Text(
                'This group is full. Ask the owner to raise the limit.',
                textAlign: TextAlign.center,
                style: KText.small.copyWith(color: KColors.error),
              ),
              const SizedBox(height: KSpace.xs),
            ] else if (!invite.active) ...[
              Text(
                'This invite link is turned off. Ask the owner for a new one.',
                textAlign: TextAlign.center,
                style: KText.small.copyWith(color: KColors.warning),
              ),
              const SizedBox(height: KSpace.xs),
            ],
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: busy ? 'Joining…' : 'Join group',
                onPressed: (full || !invite.active || busy) ? null : onJoin,
              ),
            ),
            const SizedBox(height: KSpace.sm),
            Text(
              'Members see everything in the group, including what you add.',
              textAlign: TextAlign.center,
              style: KText.caption.copyWith(color: KColors.mutedGray),
            ),
          ],
        ],
      ),
    );
  }
}
