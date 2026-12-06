import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/models.dart';
import 'brand_footer.dart';
import 'brand_header.dart';
import 'snapshot_list.dart';
import 'watermark_background.dart';

/// The card rendered off-screen and captured as a PNG for "Share as
/// image". Same branding as the view link: logo at the top, "Made with
/// Wisp" at the bottom, watermark behind — so the picture carries it
/// wherever it is forwarded.
class ShareImageCard extends StatelessWidget {
  const ShareImageCard({
    super.key,
    required this.snapshot,
    this.sections,
    this.page = 1,
    this.pageCount = 1,
    this.width = 360,
  });

  final ShareSnapshot snapshot;

  /// What this picture shows — one page of a long board. Null for all
  /// of [snapshot], which is what a short board always is.
  final List<SnapshotSection>? sections;

  /// Which picture this is, when a board takes more than one.
  final int page;
  final int pageCount;

  final double width;

  /// The picture is always drawn at this size of text, whatever the
  /// sender's phone is set to, so what arrives looks the same for
  /// everyone. It also keeps the measuring pass and the capture in
  /// agreement about how tall the picture is.
  static Widget framed(Widget card) => MediaQuery(
    data: const MediaQueryData(textScaler: TextScaler.noScaling),
    child: card,
  );

  @override
  Widget build(BuildContext context) {
    final shown = sections ?? snapshot.sections;

    return Material(
      color: KColors.cream,
      child: SizedBox(
        width: width,
        child: WatermarkBackground(
          opacity: 0.05,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MediaQuery(
                data: MediaQueryData(),
                child: BrandHeader(showViewOnlyBadge: false),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KSpace.gutter,
                  KSpace.m,
                  KSpace.gutter,
                  KSpace.m,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (snapshot.groupEmoji.trim().isNotEmpty) ...[
                          Text(
                            snapshot.groupEmoji,
                            style: const TextStyle(fontSize: 22, height: 1.2),
                          ),
                          const SizedBox(width: KSpace.xs),
                        ],
                        Expanded(
                          child: Text(
                            snapshot.groupName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: KText.inviteTitle,
                          ),
                        ),
                        if (pageCount > 1)
                          Text(
                            '$page of $pageCount',
                            style: KText.tabular(
                              KText.small,
                            ).copyWith(color: KColors.mutedGray),
                          ),
                      ],
                    ),
                    const SizedBox(height: KSpace.m),
                    for (final s in shown) ...[
                      SnapshotSectionView(
                        section: s,
                        compact: true,
                        // Always named. The group's name is the title, so
                        // without this a shared packing list would not say
                        // it was the packing list.
                        showHeader: true,
                      ),
                      const SizedBox(height: KSpace.sm),
                    ],
                  ],
                ),
              ),
              const MediaQuery(
                data: MediaQueryData(),
                child: BrandFooter(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
