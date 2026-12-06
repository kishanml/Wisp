import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart' hide Share;

import '../core/app_links.dart';
import '../core/failures.dart';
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

/// Share → a picture or the text of the board.
///
/// There is no web link for now. A link let somebody read the list in a
/// browser without the app; until there is a site to send them to, the
/// way to see a list properly is to have the app. What leaves the phone
/// is a picture or text, and both say where to get it.
///
/// Both are built from the live board every time. They used to come
/// from the stored copy behind the view link, which could be stale, or
/// cut down to whichever single section the link had been set to.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _screenshot = ScreenshotController();

  List<String> _scope = const [kShareAll];
  bool _showNames = true;
  bool _busy = false;

  /// The longest side a picture may have, in pixels. Above roughly 8000
  /// some phones cannot draw an image at all.
  static const _maxPixels = 7600.0;

  ShareSnapshot? _snapshot(AppState state) {
    final group = state.groupById(widget.groupId);
    if (group == null) return null;
    final sections = state.sectionsOf(group.id);
    return ShareService.buildSnapshot(
      group: group,
      sections: _scope.contains(kShareAll)
          ? sections
          : sections.where((s) => _scope.contains(s.id)).toList(),
      points: state.pointsOfGroup(group.id),
      showNames: _showNames,
      nameOf: (uid) => state.user(uid).name,
    );
  }

  // ------------------------------------------------------------ behaviour

  /// Renders one picture at its full height.
  ///
  /// It used to be laid out within the height of the screen, so a board
  /// longer than one screenful was cut off at the bottom of the picture
  /// and the rest of the lists never made it in. Now it is measured
  /// first — a tiny, cheap render — and then captured whole, at the
  /// sharpest resolution that stays inside what a phone can draw.
  Future<Uint8List> _capture(Widget card) async {
    const width = BoxConstraints(maxWidth: 360);
    const probeRatio = 0.2;
    final probe = await _screenshot.longWidgetToUiImage(
      card,
      pixelRatio: probeRatio,
      constraints: width,
      delay: const Duration(milliseconds: 10),
    );
    final logicalHeight = probe.height / probeRatio;
    probe.dispose();

    final ratio = (_maxPixels / logicalHeight).clamp(1.0, 3.0);
    return _screenshot.captureFromLongWidget(
      card,
      pixelRatio: ratio,
      constraints: width,
      delay: const Duration(milliseconds: 20),
    );
  }

  Future<void> _shareImage(ShareSnapshot snapshot) async {
    setState(() => _busy = true);
    try {
      await guard(context, () async {
        final pages = ShareService.paginate(snapshot.sections);
        final base = snapshot.groupName
            .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), '');
        final stem = base.isEmpty ? 'wisp' : base;

        final files = <XFile>[];
        final names = <String>[];
        for (var i = 0; i < pages.length; i++) {
          final bytes = await _capture(
            ShareImageCard.framed(
              ShareImageCard(
                snapshot: snapshot,
                sections: pages[i],
                page: i + 1,
                pageCount: pages.length,
              ),
            ),
          );
          final name = pages.length == 1
              ? '$stem-wisp.png'
              : '$stem-wisp-${i + 1}-of-${pages.length}.png';
          files.add(XFile.fromData(bytes, mimeType: 'image/png', name: name));
          names.add(name);
        }

        await SharePlus.instance.share(
          ShareParams(
            files: files,
            fileNameOverrides: names,
            text: '“${snapshot.groupName}”, shared from Wisp. $getTheAppLine',
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText(ShareSnapshot snapshot) async {
    await guard(
      context,
      () => SharePlus.instance.share(
        ShareParams(
          text: ShareService.asText(snapshot),
          subject: snapshot.groupName,
        ),
      ),
    );
  }

  Future<void> _copyText(ShareSnapshot snapshot) async {
    await Clipboard.setData(
      ClipboardData(text: ShareService.asText(snapshot)),
    );
    if (!mounted) return;
    showToast(context, 'Copied. Paste it anywhere.');
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(widget.groupId);
    final snapshot = _snapshot(state);
    if (group == null || snapshot == null) return const Scaffold();

    final sections = state.sectionsOf(group.id);
    final pictures = ShareService.paginate(snapshot.sections).length;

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
              title: 'Share this list',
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
                    'Send it as a picture or as text. To see it live and '
                    'add to it, people need the Wisp app.',
                    style: KText.small.copyWith(color: KColors.mutedGray),
                  ),
                  const SizedBox(height: KSpace.l),
                  Text('What to share', style: KText.small),
                  const SizedBox(height: KSpace.xs),
                  _ScopePicker(
                    sections: sections,
                    selected: _scope,
                    onPick: (ids) => setState(() => _scope = ids),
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
                              Text(
                                'Show who added each point',
                                style: KText.body,
                              ),
                              Text(
                                _showNames
                                    ? 'Names are included.'
                                    : 'No names are included.',
                                style: KText.caption.copyWith(
                                  color: KColors.mutedGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                        KSwitch(
                          value: _showNames,
                          onChanged: (value) =>
                              setState(() => _showNames = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: KSpace.l),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Preview', style: KText.small),
                      const SizedBox(width: KSpace.sm),
                      // Wraps rather than running off the edge with large
                      // text — and it is worth keeping whole, since it
                      // says how many pictures a long board becomes.
                      Expanded(
                        child: Text(
                          _countLine(snapshot, pictures),
                          textAlign: TextAlign.end,
                          style: KText.tabular(
                            KText.caption,
                          ).copyWith(color: KColors.mutedGray),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: KSpace.xs),
                  // Exactly what will be sent, every list in it, so
                  // nobody has to wonder whether the bottom got cut off.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(KRadius.card),
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(KRadius.card),
                        border: Border.all(color: KColors.lightCream),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: ShareImageCard.framed(
                          ShareImageCard(snapshot: snapshot),
                        ),
                      ),
                    ),
                  ),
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
            PrimaryButton(
              label: _busy
                  ? 'Preparing…'
                  : pictures == 1
                  ? 'Share as image'
                  : 'Share as $pictures images',
              onPressed: _busy ? null : () => _shareImage(snapshot),
            ),
            const SizedBox(height: KSpace.s),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: 'Share as text',
                    onPressed: _busy ? null : () => _shareText(snapshot),
                  ),
                ),
                const SizedBox(width: KSpace.s),
                Expanded(
                  child: GhostButton(
                    label: 'Copy text',
                    onPressed: _busy ? null : () => _copyText(snapshot),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "3 lists · 16 points", and how many pictures that makes.
  static String _countLine(ShareSnapshot snapshot, int pictures) {
    final lists = snapshot.sections.length;
    final points = snapshot.pointCount;
    final base =
        '$lists ${lists == 1 ? 'list' : 'lists'} · '
        '$points ${points == 1 ? 'point' : 'points'}';
    return pictures == 1 ? base : '$base · $pictures pictures';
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
          color: selected ? KColors.accentFill : KColors.cream,
          borderRadius: BorderRadius.circular(KRadius.pill),
          border: Border.all(
            color: selected ? KColors.accentFill : KColors.lightCream,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: KText.small.copyWith(
                color: selected ? KColors.onAccent : KColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
