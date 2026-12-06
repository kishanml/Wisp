import 'package:flutter/material.dart';

import 'theme.dart';

/// The W on the brand mark. Constant for the same reason the mark is.
const kBrandOnMark = Color(0xFFFFFAF2);

/// 135°, crimson → burgundy at 50% → maroon. Only on the "K" logo tile.
/// A getter, not a final: a top-level final is computed once and
/// cached, which would pin the gradient to whichever theme happened to
/// be loaded first and leave it there after a switch.
LinearGradient get kGradientBrand => const LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  // Fixed, not from the palette: this is the logo, and it is the same
  // mark as the launcher icon. Following the theme had it turn a
  // washed-out pink at night.
  colors: [Color(0xFFB01A38), Color(0xFF7A1035), Color(0xFF3A0F22)],
  stops: [0.0, 0.5, 1.0],
);

/// 135°, peach → cream. Group and section emoji tiles.
LinearGradient get kGradientWash => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [KColors.tileWashFrom, KColors.tileWashTo],
);

/// Soft radial rose blobs on cream. Login and Join backgrounds only.
class HeroBackground extends StatelessWidget {
  const HeroBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: KColors.page),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Glow(center: Alignment(-0.6, -0.55), radius: 0.95, opacity: 0.35),
          _Glow(center: Alignment(0.85, 0.1), radius: 0.9, opacity: 0.4),
          _Glow(center: Alignment(-0.1, 0.9), radius: 1.0, opacity: 0.2),
          child,
        ],
      ),
    );
  }
}


/// One of the soft blobs behind the login and join screens.
///
/// It reads the palette rather than naming a colour, so the login
/// screen is not the one place the app forgets which theme it is in.
class _Glow extends StatelessWidget {
  const _Glow({
    required this.center,
    required this.radius,
    required this.opacity,
  });

  final Alignment center;
  final double radius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final glow = KColors.heroGlow;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: center,
          radius: radius,
          colors: [
            glow.withValues(alpha: opacity),
            glow.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
