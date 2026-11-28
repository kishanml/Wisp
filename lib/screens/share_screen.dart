import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart' hide Share;

import '../core/failures.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/share_service.dart';
import '../state/app_state.dart';
import '../widgets/buttons.dart';
import '../widgets/controls.dart';
import '../widgets/pressable.dart';
import '../widgets/share_image_card.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';

/// Share → View link. Picks what the link shows, creates it, keeps the
/// copy fresh, and hands the board to the system share sheet as a link,
/// a picture or plain text.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _screenshot = ScreenshotController();

  /// What the link will show, before one exists. Once it does, the share
  /// document is the source of truth.
  List<String> _pendingSections = const [kShareAll];
  bool _pendingShowNames = true;
  bool _busy = false;

  // ------------------------------------------------------------ behaviour

  Future<void> _create() async {
    final state = context.read<AppState>();
    Share? share;
    final ok = await guard(context, () async {
      share = await state.createShare(
        groupId: widget.groupId,
        sectionIds: _pendingSections,
        showNames: _pendingShowNames,
      );
    });
    if (!mounted || !ok || share == null) return;
    showToast(context, 'View link ready');
  }

  Future<void> _pickScope(Share? share, List<String> sectionIds) async {
    if (share == null) {
      setState(() => _pendingSections = sectionIds);
      return;
    }
    final state = context.read<AppState>();
    await guard(
      context,
      () => state.updateShare(share.token, sectionIds: sectionIds),
    );
  }

  Future<void> _setShowNames(Share? share, bool value) async {
    if (share == null) {
      setState(() => _pendingShowNames = value);
      return;
    }
    final state = context.read<AppState>();
    await guard(
      context,
      () => state.updateShare(share.token, showNames: value),
    );
  }

  Future<void> _refresh(Share share) async {
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.refreshShare(share.token));
    if (!mounted || !ok) return;
    showToast(context, 'Shared copy updated');
  }

  Future<void> _toggleActive(Share share, bool active) async {
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.setShareActive(share.token, active),
    );
    if (!mounted || !ok) return;
    showToast(context, active ? 'View link is on' : 'View link is off');
  }

  Future<void> _newLink(Share share) async {
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.rotateShareToken(share.token),
    );
    if (!mounted || !ok) return;
    showToast(context, 'New link ready. The old one no longer works.');
  }

  Future<void> _copy(Share share) async {
    await Clipboard.setData(ClipboardData(text: share.viewUrl));
    if (!mounted) return;
    showToast(context, 'Link copied');
  }

  Future<void> _shareLink(Share share) async {
    await SharePlus.instance.share(
      ShareParams(
        text: 'Have a look at “${share.snapshot.groupName}” on Wisp: '
            '${share.viewUrl}',
        subject: share.snapshot.groupName,
      ),
    );
  }

  Future<void> _shareText(ShareSnapshot snapshot, {String? url}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: ShareService.asText(snapshot, url: url),
        subject: snapshot.groupName,
      ),
    );
  }

  Future<void> _shareImage(ShareSnapshot snapshot, Share? share) async {
    setState(() => _busy = true);
    try {
      // Rendered off-screen, so nothing flashes on the board behind.
      final bytes = await _screenshot.captureFromWidget(
        ShareImageCard(
          snapshot: snapshot,
          section: share != null && !share.isWholeBoard
              ? snapshot.sections.firstOrNull
              : null,
        ),
        pixelRatio: 3,
        delay: const Duration(milliseconds: 20),
      );
      if (!mounted) return;

      final name =
          '${snapshot.groupName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}'
          '-wisp.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
          fileNameOverrides: [name],
          text: share == null
              ? null
              : 'Have a look at “${snapshot.groupName}” on Wisp: '
                    '${share.viewUrl}',
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(widget.groupId);
    if (group == null) return const Scaffold();

    final share = state.shareFor(group.id);
    final sections = state.sectionsOf(group.id);
    final selected = share?.sectionIds ?? _pendingSections;
    final showNames = share?.showNames ?? _pendingShowNames;

    // What a link would show right now, used by the image and text
    // actions even before a link exists.
    final preview =
        share?.snapshot ??
        ShareService.buildSnapshot(
          group: group,
          sections: selected.contains(kShareAll)
              ? sections
              : sections.where((s) => selected.contains(s.id)).toList(),
          points: state.pointsOfGroup(group.id),
          showNames: showNames,
          nameOf: (uid) => state.user(uid).name,
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              leading: AppBarIconButton(
                icon: LucideIcons.x,
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: 'Share a view link',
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
                  Text(
                    'Anyone with the link can read this list. They cannot '
                    'add, tick or comment, and comments are never shown.',
                    style: KText.small.copyWith(color: KColors.mutedGray),
                  ),
                  const SizedBox(height: KSpace.l),
                  Text('What to share', style: KText.small),
                  const SizedBox(height: KSpace.xs),
                  _ScopePicker(
                    sections: sections,
                    selected: selected,
                    onPick: (ids) => _pickScope(share, ids),
                  ),
                  const SizedBox(height: KSpace.l),
                  KCard(
                    padding: const EdgeInsets.fromLTRB(KSpace.sm, 4, 4, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Show who added each point',
                                style: KText.body,
                              ),
                              Text(
                                showNames
                                    ? 'Names are in the shared copy.'
                                    : 'The copy shows no names.',
                                style: KText.caption.copyWith(
                                  color: KColors.mutedGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                        KSwitch(
                          value: showNames,
                          onChanged: (value) => _setShowNames(share, value),
                        ),
                      ],
                    ),
                  ),
                  if (share != null) ...[
                    const SizedBox(height: KSpace.l),
                    _LinkCard(
                      share: share,
                      onCopy: () => _copy(share),
                      onRefresh: () => _refresh(share),
                    ),
                    const SizedBox(height: KSpace.l),
                    _LinkControls(
                      share: share,
                      onToggle: (value) => _toggleActive(share, value),
                      onNewLink: () => _newLink(share),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: KBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (share == null)
              PrimaryButton(
                label: 'Create view link',
                onPressed: _busy ? null : _create,
              )
            else
              PrimaryButton(
                label: 'Share link',
                onPressed: _busy ? null : () => _shareLink(share),
              ),
            const SizedBox(height: KSpace.s),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: 'Share as image',
                    onPressed: _busy
                        ? null
                        : () => _shareImage(preview, share),
                  ),
                ),
                const SizedBox(width: KSpace.s),
                Expanded(
                  child: GhostButton(
                    label: 'Share as text',
                    onPressed: _busy
                        ? null
                        : () => _shareText(preview, url: share?.viewUrl),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Whole board, or exactly one section.
class _ScopePicker extends StatelessWidget {
  const _ScopePicker({
    required this.sections,
    required this.selected,
    required this.onPick,
  });

  final List<Section> sections;
  final List<String> selected;
  final ValueChanged<List<String>> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _ScopeChip(
          label: 'Whole board',
          selected: selected.contains(kShareAll),
          onTap: () => onPick(const [kShareAll]),
        ),
        for (final section in sections)
          _ScopeChip(
            label: section.name,
            selected: selected.contains(section.id),
            onTap: () => onPick([section.id]),
          ),
      ],
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: KMotion.fast,
        curve: KMotion.curve,
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.sm,
          vertical: KSpace.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? KColors.burgundy : KColors.cream,
          borderRadius: BorderRadius.circular(KRadius.pill),
          border: Border.all(
            color: selected ? KColors.burgundy : KColors.lightCream,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: KText.small.copyWith(
                color: selected ? KColors.offWhite : KColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.share,
    required this.onCopy,
    required this.onRefresh,
  });

  final Share share;
  final VoidCallback onCopy;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(KSpace.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'View link',
                        style: KText.small.copyWith(
                          color: KColors.mutedGray,
                        ),
                      ),
                      Text(
                        share.viewLink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KText.body,
                      ),
                    ],
                  ),
                ),
                AppBarIconButton(
                  icon: LucideIcons.copy,
                  tooltip: 'Copy link',
                  onPressed: onCopy,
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Updated ${relativeTime(share.updatedAt)}',
                        style: KText.body,
                      ),
                      Text(
                        'Edits stay private until you update the copy.',
                        style: KText.caption.copyWith(
                          color: KColors.mutedGray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: KSpace.xs),
                GhostButton(
                  label: 'Update copy',
                  small: true,
                  onPressed: onRefresh,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkControls extends StatelessWidget {
  const _LinkControls({
    required this.share,
    required this.onToggle,
    required this.onNewLink,
  });

  final Share share;
  final ValueChanged<bool> onToggle;
  final VoidCallback onNewLink;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(KSpace.sm, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    share.active ? 'Link is on' : 'Link is off',
                    style: KText.body,
                  ),
                ),
                KSwitch(value: share.active, onChanged: onToggle),
              ],
            ),
          ),
          const KDivider(),
          Padding(
            padding: const EdgeInsets.all(KSpace.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'A new link stops the old one working.',
                    style: KText.caption.copyWith(color: KColors.mutedGray),
                  ),
                ),
                const SizedBox(width: KSpace.xs),
                GhostButton(
                  label: 'New link',
                  small: true,
                  onPressed: onNewLink,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
