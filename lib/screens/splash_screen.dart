import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/surfaces.dart';

/// The first thing the app shows, while Firebase starts up and the
/// session is worked out.
///
/// Deliberately plain: the mark, the name, and the trademark line. It is
/// on screen for a moment, so there is nothing here to read or do.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: KColors.cream,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BrandTile(size: 40),
                  SizedBox(width: KSpace.sm),
                  Text(
                    'Wisp',
                    style: TextStyle(
                      fontSize: 32,
                      height: 1.1,
                      letterSpacing: -0.8,
                      fontWeight: FontWeight.w600,
                      color: KColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: KSpace.l,
              bottom: KSpace.l,
              child: Text(
                'vayne™',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w400,
                  color: KColors.mutedGray,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
