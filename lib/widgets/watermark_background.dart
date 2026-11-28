import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A faint repeated wordmark behind a view link, so even a cropped
/// screenshot still says where the list came from. Around 6% opacity —
/// legible if you look for it, invisible if you are reading the list.
class WatermarkBackground extends StatelessWidget {
  const WatermarkBackground({
    super.key,
    this.child,
    this.opacity = 0.06,
    this.spacing = 140,
  });

  final Widget? child;
  final double opacity;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WatermarkPainter(opacity: opacity, spacing: spacing),
      child: child,
    );
  }
}

class _WatermarkPainter extends CustomPainter {
  _WatermarkPainter({required this.opacity, required this.spacing});

  final double opacity;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    // The grid deliberately starts off-canvas; CustomPaint does not clip
    // on its own, so without this the marks spill over whatever sits
    // above and below.
    canvas.clipRect(Offset.zero & size);

    final painter = TextPainter(
      text: TextSpan(
        text: 'Wisp',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: KColors.charcoal.withValues(alpha: opacity),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    // Every other row is offset, so the marks read as a texture rather
    // than as columns.
    var row = 0;
    for (var y = -spacing; y < size.height + spacing; y += spacing * 0.75) {
      final offset = row.isEven ? 0.0 : spacing / 2;
      for (var x = -spacing; x < size.width + spacing; x += spacing) {
        canvas
          ..save()
          ..translate(x + offset, y)
          ..rotate(-math.pi / 12);
        painter.paint(canvas, Offset.zero);
        canvas.restore();
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(_WatermarkPainter old) =>
      old.opacity != opacity || old.spacing != spacing;
}
