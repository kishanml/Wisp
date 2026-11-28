import 'package:flutter/material.dart';

import 'theme.dart';

/// 135°, crimson → burgundy at 50% → maroon. Only on the "K" logo tile.
const kGradientBrand = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [KColors.crimson, KColors.burgundy, KColors.maroon],
  stops: [0.0, 0.5, 1.0],
);

/// 135°, peach → cream. Group and section emoji tiles.
const kGradientWash = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [KColors.peach, KColors.cream],
);

/// Soft radial rose blobs on cream. Login and Join backgrounds only.
class HeroBackground extends StatelessWidget {
  const HeroBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: KColors.cream),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.6, -0.55),
                radius: 0.95,
                colors: [Color(0x59F4CDC6), Color(0x00F4CDC6)],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.85, 0.1),
                radius: 0.9,
                colors: [Color(0x66F7DED3), Color(0x00F7DED3)],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.1, 0.9),
                radius: 1.0,
                colors: [Color(0x33F4CDC6), Color(0x00F4CDC6)],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
