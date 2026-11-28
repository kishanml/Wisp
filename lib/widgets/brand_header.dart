import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'surfaces.dart';

/// The bar pinned to the top of a view link. It sits outside the scroll
/// view, so it is in every screenshot however far down the page someone
/// has scrolled.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.showViewOnlyBadge = true});

  final bool showViewOnlyBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: KColors.cream,
        border: Border(bottom: BorderSide(color: KColors.lightCream)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: KSpace.gutter,
        vertical: KSpace.s,
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            const BrandTile(size: 28),
            const SizedBox(width: KSpace.s),
            Expanded(
              child: Text(
                'Wisp',
                style: KText.sectionTitle.copyWith(letterSpacing: -0.4),
              ),
            ),
            if (showViewOnlyBadge) const ViewOnlyBadge(),
          ],
        ),
      ),
    );
  }
}

/// Says plainly that nothing here can be changed.
///
/// The share spec draws this with an eye emoji; app chrome in Wisp never
/// uses emoji, so this is the Lucide eye instead.
class ViewOnlyBadge extends StatelessWidget {
  const ViewOnlyBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.s, vertical: 5),
      decoration: BoxDecoration(
        color: KColors.charcoal04,
        borderRadius: BorderRadius.circular(KRadius.pill),
        border: Border.all(color: KColors.lightCream),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'VIEW ONLY',
            style: KText.micro.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: KColors.mutedGray,
            ),
          ),
          const SizedBox(width: 5),
          const Icon(LucideIcons.eye, size: 13, color: KColors.mutedGray),
        ],
      ),
    );
  }
}
