import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/brand_footer.dart';
import '../widgets/brand_header.dart';
import '../widgets/snapshot_list.dart';
import '../widgets/surfaces.dart';
import '../widgets/watermark_background.dart';

/// `/view/{token}` — the page anyone with the link can open, with no
/// account and nothing to sign in to.
///
/// It reads one document and shows the copy stored on it. Nothing here
/// writes, and comments are not part of the copy at all.
class PublicViewScreen extends StatefulWidget {
  const PublicViewScreen({super.key, required this.token});

  final String token;

  @override
  State<PublicViewScreen> createState() => _PublicViewScreenState();
}

class _PublicViewScreenState extends State<PublicViewScreen> {
  late Future<Share?> _share;

  @override
  void initState() {
    super.initState();
    // One read. Returns null for an unknown token and for a link the
    // owner has switched off alike, so a stranger learns nothing from
    // the difference.
    _share = context.read<AppState>().loadShare(widget.token);
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const BrandHeader(),
          Expanded(
            child: Stack(
              children: [
                const Positioned.fill(child: WatermarkBackground()),
                FutureBuilder<Share?>(
                  future: _share,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox.shrink();
                    }
                    final share = snapshot.data;
                    if (share == null) return const _Unavailable();
                    return _ShareBody(share: share, onOpenLink: _open);
                  },
                ),
              ],
            ),
          ),
          BrandFooter(onGetTheApp: () => _open('https://wisp.web.app')),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(KSpace.l),
      child: EmptyState(
        title: 'Nothing to show',
        message: 'This Wisp is private or the link was turned off.',
      ),
    ),
  );
}

class _ShareBody extends StatelessWidget {
  const _ShareBody({required this.share, required this.onOpenLink});

  final Share share;
  final void Function(String url) onOpenLink;

  @override
  Widget build(BuildContext context) {
    final snapshot = share.snapshot;
    final scope = share.isWholeBoard
        ? 'All sections'
        : snapshot.sections.isEmpty
        ? 'Nothing shared'
        : snapshot.sections.first.name;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        KSpace.gutter,
        KSpace.m,
        KSpace.gutter,
        KSpace.l,
      ),
      children: [
        Row(
          children: [
            EmojiTile(
              emoji: snapshot.groupEmoji,
              fallback: snapshot.groupName,
              size: 48,
            ),
            const SizedBox(width: KSpace.sm),
            Expanded(
              child: Text(
                snapshot.groupName,
                style: KText.screenTitle,
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpace.xs),
        Text(
          '$scope · Updated ${relativeTime(share.updatedAt)}',
          style: KText.small.copyWith(color: KColors.mutedGray),
        ),
        const SizedBox(height: KSpace.l),
        if (snapshot.sections.isEmpty)
          const EmptyState(
            message: 'There is nothing in this list yet.',
          )
        else
          for (final section in snapshot.sections) ...[
            SnapshotSectionView(
              section: section,
              // The whole board labels each section; a single shared
              // section is already named in the line above.
              showHeader: share.isWholeBoard,
              onOpenLink: onOpenLink,
            ),
            const SizedBox(height: KSpace.m),
          ],
      ],
    );
  }
}
