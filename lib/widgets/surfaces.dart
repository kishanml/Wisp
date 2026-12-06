import 'package:flutter/material.dart';

import '../core/gradients.dart';
import '../core/theme.dart';
import 'pressable.dart';

/// Cream, one hairline border, radius 12, no shadow. Every card in the app.
class KCard extends StatefulWidget {
  const KCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(KSpace.m),
    this.radius = KRadius.card,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;

  @override
  State<KCard> createState() => _KCardState();
}

class _KCardState extends State<KCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: KMotion.fast,
      curve: KMotion.curve,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: KColors.cream,
        border: Border.all(
          color: _down ? KColors.charcoal40 : KColors.lightCream,
        ),
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: widget.child,
    );

    if (widget.onTap == null) return card;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: card,
    );
  }
}

/// The 52px-tall bar at the top of every screen.
class KAppBar extends StatelessWidget {
  const KAppBar({
    super.key,
    this.leading,
    this.title,
    this.titleWidget,
    this.actions = const [],
  });

  final Widget? leading;
  final String? title;
  final Widget? titleWidget;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.gutter),
        child: Row(
          children: [
            ?leading,
            if (leading != null) const SizedBox(width: 4),
            Expanded(
              child:
                  titleWidget ??
                  (title == null
                      ? const SizedBox.shrink()
                      : Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KText.appBarTitle,
                        )),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// The fixed action bar at the bottom of a screen.
class KBottomBar extends StatelessWidget {
  const KBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Flutter lifts a screen's body above the keyboard but leaves its
    // bottom bar exactly where it is, so a box in the bar — "Add to…" on
    // the board, the comment box — ended up hidden behind the keyboard
    // while you typed into it. The bar lifts itself by the keyboard's
    // height instead.
    final keyboard = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        decoration: BoxDecoration(
          color: KColors.cream,
          border: Border(top: BorderSide(color: KColors.lightCream)),
        ),
        padding: const EdgeInsets.fromLTRB(
          KSpace.gutter,
          KSpace.sm,
          KSpace.gutter,
          KSpace.m,
        ),
        // The system navigation bar's space is covered by the keyboard
        // when it is open, so it is not allowed for twice.
        child: SafeArea(top: false, bottom: keyboard == 0, child: child),
      ),
    );
  }
}

/// A rounded tile holding a group or section emoji, on the rose wash.
class EmojiTile extends StatelessWidget {
  const EmojiTile({
    super.key,
    required this.emoji,
    this.fallback = '',
    this.size = 48,
    this.radius = KRadius.card,
    this.plain = false,
  });

  /// May be empty: an emoji is optional.
  final String emoji;

  /// Whose initial to show when there is no emoji — the group's or
  /// section's name. The tile stays, so no layout grows a hole where a
  /// picture used to be; it just says something plainer.
  final String fallback;

  final double size;
  final double radius;

  /// Cream with a hairline instead of the wash. Used on the join screen.
  final bool plain;

  bool get _hasEmoji => emoji.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final initial = fallback.trim().isEmpty
        ? ''
        : fallback.trim().characters.first.toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: plain ? KColors.cream : null,
        gradient: plain ? null : kGradientWash,
        borderRadius: BorderRadius.circular(radius),
        border: plain ? Border.all(color: KColors.lightCream) : null,
      ),
      child: _hasEmoji
          ? Text(emoji, style: TextStyle(fontSize: size * 0.5, height: 1))
          : Text(
              initial,
              style: TextStyle(
                fontSize: size * 0.42,
                height: 1,
                fontWeight: FontWeight.w600,
                color: KColors.burgundy,
              ),
            ),
    );
  }
}

/// The "K" logo tile. A placeholder mark, per the spec.
class BrandTile extends StatelessWidget {
  const BrandTile({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: kGradientBrand,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Text(
        'W',
        style: TextStyle(
          fontSize: size * 0.53,
          fontWeight: FontWeight.w600,
          color: kBrandOnMark,
          height: 1,
        ),
      ),
    );
  }
}

/// A dashed hairline rectangle, used by empty states and the
/// "+ Section" chip.
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    this.color,
    this.radius = KRadius.card,
  });

  final Widget child;

  /// Null means the theme's own hairline colour, read at build time.
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(
      color: color ?? KColors.charcoal40,
      radius: radius,
    ),
    child: child,
  );
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dash = 4.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color || old.radius != radius;
}

/// Dashed box with calm copy, and sometimes a button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return DashedBorder(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.l,
          vertical: KSpace.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) ...[
              Text(title!, textAlign: TextAlign.center, style: KText.appBarTitle),
              const SizedBox(height: KSpace.xs),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: KText.small.copyWith(color: KColors.mutedGray),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: KSpace.m),
              _EmptyStateAction(label: actionLabel!, onPressed: onAction!),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyStateAction extends StatelessWidget {
  const _EmptyStateAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: KSpace.m),
        decoration: BoxDecoration(
          color: KColors.accentFill,
          borderRadius: BorderRadius.circular(KRadius.control),
          border: Border.all(color: KShadows.ring, width: 0.5),
          boxShadow: KShadows.button,
        ),
        child: Center(
          heightFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: KColors.onAccent,
            ),
          ),
        ),
      ),
    );
  }
}

/// A one-pixel divider in the hairline colour.
class KDivider extends StatelessWidget {
  const KDivider({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: indent),
    child: SizedBox(
      height: 1,
      child: ColoredBox(color: KColors.lightCream),
    ),
  );
}
