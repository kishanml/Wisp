import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'buttons.dart';
import 'surfaces.dart';

/// The bar pinned to the bottom of a view link: who made this, and where
/// to get it. Pinned for the same reason as the header — it travels with
/// every screenshot.
class BrandFooter extends StatelessWidget {
  const BrandFooter({super.key, this.onGetTheApp});

  final VoidCallback? onGetTheApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: KColors.cream,
        border: Border(top: BorderSide(color: KColors.lightCream)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: KSpace.gutter,
        vertical: KSpace.s,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            const BrandTile(size: 24),
            const SizedBox(width: KSpace.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Made with Wisp',
                    style: KText.small.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'wisp.web.app',
                    style: KText.caption.copyWith(color: KColors.mutedGray),
                  ),
                ],
              ),
            ),
            if (onGetTheApp != null)
              GhostButton(
                label: 'Get the app',
                small: true,
                onPressed: onGetTheApp,
              ),
          ],
        ),
      ),
    );
  }
}
