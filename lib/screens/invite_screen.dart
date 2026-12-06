import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_links.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';
import 'board_screen.dart';

class InviteScreen extends StatelessWidget {
  const InviteScreen({
    super.key,
    required this.groupId,
    this.openBoardOnClose = true,
  });

  final String groupId;

  /// True when invite is the first thing shown after creating a group:
  /// closing it should land on the board, not back on the create form.
  final bool openBoardOnClose;

  void _leave(BuildContext context) {
    if (!openBoardOnClose) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => BoardScreen(groupId: groupId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(groupId);
    if (group == null) return const Scaffold();

    final members = group.memberIds.map(state.user).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              leading: AppBarIconButton(
                icon: LucideIcons.x,
                tooltip: 'Close',
                onPressed: () => _leave(context),
              ),
              title: 'Invite people',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KSpace.gutter,
                  KSpace.l,
                  KSpace.gutter,
                  KSpace.l,
                ),
                children: [
                  Center(
                    child: EmojiTile(
                      emoji: group.emoji,
                      fallback: group.name,
                      size: 72,
                      radius: KRadius.sheet,
                    ),
                  ),
                  const SizedBox(height: KSpace.m),
                  Text(
                    group.name,
                    textAlign: TextAlign.center,
                    style: KText.inviteTitle,
                  ),
                  const SizedBox(height: KSpace.s),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AvatarStack(users: members, size: 30, max: 6),
                      const SizedBox(width: KSpace.sm),
                      Text(
                        joinedLabel(group.memberCount, group.maxPeople),
                        style: KText.tabular(
                          KText.small,
                        ).copyWith(color: KColors.mutedGray),
                      ),
                    ],
                  ),
                  const SizedBox(height: KSpace.l),
                  // The code is the invite. There is no web page for a
                  // link to open, so the person invited joins in the app.
                  KCard(
                    child: Column(
                      children: [
                        Text(
                          'Invite code',
                          style: KText.small.copyWith(
                            color: KColors.mutedGray,
                          ),
                        ),
                        const SizedBox(height: KSpace.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(group.code, style: KText.code),
                              ),
                            ),
                            const SizedBox(width: KSpace.xs),
                            AppBarIconButton(
                              icon: LucideIcons.copy,
                              tooltip: 'Copy code',
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: group.code),
                                );
                                if (context.mounted) {
                                  showToast(context, 'Code copied');
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!group.inviteActive) ...[
                    const SizedBox(height: KSpace.sm),
                    const _LinkOffNote(),
                  ],
                  const SizedBox(height: KSpace.l),
                  Text(
                    group.maxPeople == 1
                        ? 'This list is just for you. Raise the limit in '
                              'group settings to invite someone.'
                        : 'Anyone with the code can join in the Wisp app, '
                              'until ${group.maxPeople} people are in. Send '
                              'it on WhatsApp, Instagram or anywhere else.',
                    textAlign: TextAlign.center,
                    style: KText.small.copyWith(color: KColors.mutedGray),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: KBottomBar(
        child: Column(
          // Without this the bar would stretch over the whole screen.
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: 'Share invite',
              onPressed: () => SharePlus.instance.share(
                ShareParams(
                  text: inviteMessage(groupName: group.name, code: group.code),
                  subject: 'Join ${group.name} on Wisp',
                ),
              ),
            ),
            const SizedBox(height: KSpace.s),
            GhostButton(
              label: 'Open board',
              onPressed: () => _leave(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkOffNote extends StatelessWidget {
  const _LinkOffNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(KSpace.sm),
      decoration: BoxDecoration(
        color: KColors.charcoal04,
        borderRadius: BorderRadius.circular(KRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.link2Off,
            size: 18,
            color: KColors.warning,
          ),
          const SizedBox(width: KSpace.s),
          Expanded(
            child: Text(
              'Joining is turned off. Turn it on in group settings before '
              'sharing the code.',
              style: KText.small.copyWith(color: KColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}
