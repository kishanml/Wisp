import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'pressable.dart';

/// The subtle inset that dark and burgundy buttons carry: a half-pixel
/// white highlight along the top, a half-pixel dark ring, and a soft
/// one-pixel drop shadow. No Material elevation anywhere.
class _Inset extends StatelessWidget {
  const _Inset({
    required this.child,
    required this.color,
    required this.radius,
  });

  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: Border.all(color: KShadows.ring, width: 0.5),
        boxShadow: KShadows.button,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 0.5,
              child: const ColoredBox(color: KShadows.highlight),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {required this.color, this.size = 16});

  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w400,
      color: color,
      height: 1.2,
    ),
  );
}

/// Burgundy fill. The main action on every screen.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.minHeight = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final double minHeight;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        child: AnimatedContainer(
          duration: KMotion.fast,
          curve: KMotion.curve,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          decoration: BoxDecoration(
            color: _down ? KColors.accentPressed : KColors.accentFill,
            borderRadius: BorderRadius.circular(KRadius.control),
            border: Border.all(color: KShadows.ring, width: 0.5),
            boxShadow: KShadows.button,
          ),
          padding: const EdgeInsets.symmetric(horizontal: KSpace.m),
          child: Center(
            heightFactor: 1,
            child: _Label(widget.label, color: KColors.onAccent),
          ),
        ),
      ),
    );
  }
}

/// Charcoal fill. "Continue with Google" and "Delete group".
class DarkButton extends StatelessWidget {
  const DarkButton({
    super.key,
    required this.label,
    this.onPressed,
    this.minHeight = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Pressable(
        onTap: onPressed,
        child: _Inset(
          color: KColors.inverseSurface,
          radius: KRadius.control,
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: const EdgeInsets.symmetric(horizontal: KSpace.m),
            child: Center(
              heightFactor: 1,
              child: _Label(label, color: KColors.onInverse),
            ),
          ),
        ),
      ),
    );
  }
}

/// A hairline-bordered button on cream. Secondary actions.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Pressable(
        onTap: onPressed,
        child: Container(
          constraints: BoxConstraints(minHeight: small ? 36 : 48),
          padding: small
              ? const EdgeInsets.symmetric(horizontal: KSpace.sm, vertical: 6)
              : const EdgeInsets.symmetric(horizontal: KSpace.m),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: KColors.charcoal55),
            borderRadius: BorderRadius.circular(KRadius.control),
          ),
          child: Center(
            heightFactor: 1,
            child: _Label(
              label,
              color: KColors.charcoal,
              size: small ? 14 : 16,
            ),
          ),
        ),
      ),
    );
  }
}

/// A flat tinted button, no border. "Move left" / "Move right".
class SubtleButton extends StatelessWidget {
  const SubtleButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Pressable(
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: KColors.charcoal04,
            borderRadius: BorderRadius.circular(KRadius.control),
          ),
          child: Center(
            heightFactor: 1,
            child: _Label(label, color: KColors.charcoal, size: 14),
          ),
        ),
      ),
    );
  }
}

/// A 44 × 44 transparent circle. App bar actions.
class AppBarIconButton extends StatefulWidget {
  const AppBarIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// Null means the theme's own text colour, read at build time. It
  /// cannot default to it here: a default has to be a constant, and
  /// the palette moves.
  final Color? color;

  @override
  State<AppBarIconButton> createState() => _AppBarIconButtonState();
}

class _AppBarIconButtonState extends State<AppBarIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onPressed,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      child: AnimatedContainer(
        duration: KMotion.fast,
        curve: KMotion.curve,
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: _down ? KColors.charcoal04 : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(widget.icon, size: 20, color: widget.color),
      ),
    );
    final label = widget.tooltip;
    return label == null
        ? button
        : Tooltip(message: label, child: Semantics(button: true, child: button));
  }
}

/// A 44 × 44 burgundy circle. The send buttons.
class BrandIconButton extends StatelessWidget {
  const BrandIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = Opacity(
      opacity: enabled ? 1 : 0.3,
      child: Pressable(
        onTap: onPressed,
        child: _Inset(
          color: KColors.accentFill,
          radius: KRadius.pill,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: KColors.onAccent),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// A 44 × 44 hairline circle. "Add with details".
class OutlineIconButton extends StatelessWidget {
  const OutlineIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: KColors.cream,
          shape: BoxShape.circle,
          border: Border.all(color: KColors.lightCream),
        ),
        child: Icon(icon, size: 20, color: KColors.charcoal),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
