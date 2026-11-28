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
    this.section,
    this.width = 360,
  });

  final ShareSnapshot snapshot;

  /// One section, or null for the whole board.
  final SnapshotSection? section;
  final double width;

  @override
  Widget build(BuildContext context) {
    final sections = section == null ? snapshot.sections : [section!];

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
                        Text(
                          snapshot.groupEmoji,
                          style: const TextStyle(fontSize: 22, height: 1.2),
                        ),
                        const SizedBox(width: KSpace.xs),
                        Expanded(
                          child: Text(
                            snapshot.groupName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KText.inviteTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KSpace.m),
                    for (final s in sections) ...[
                      SnapshotSectionView(
                        section: s,
                        compact: true,
                        showHeader: sections.length > 1 || section != null,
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
