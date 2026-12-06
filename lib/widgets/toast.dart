import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'pressable.dart';

OverlayEntry? _current;
Timer? _timer;

/// A dark bar that sits above the composer for four seconds. The only
/// feedback surface in the app — there are no snackbars or dialogs.
void showToast(BuildContext context, String message, {VoidCallback? onUndo}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  hideToast();

  final entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      onUndo: onUndo == null
          ? null
          : () {
              hideToast();
              onUndo();
            },
      onDismiss: hideToast,
    ),
  );
  _current = entry;
  overlay.insert(entry);
  _timer = Timer(const Duration(seconds: 4), hideToast);
}

void hideToast() {
  _timer?.cancel();
  _timer = null;
  _current?.remove();
  _current = null;
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.onUndo,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback? onUndo;
  final VoidCallback onDismiss;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: KMotion.normal,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Positioned(
      left: KSpace.gutter,
      right: KSpace.gutter,
      bottom: 84 + bottomInset,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = KMotion.curve.transform(_controller.value);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - t) * 16),
              child: child,
            ),
          );
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.m,
              vertical: KSpace.sm,
            ),
            decoration: BoxDecoration(
              color: KColors.inverseSurface,
              borderRadius: BorderRadius.circular(KRadius.card),
              boxShadow: KShadows.focus,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.message,
                    style: KText.small.copyWith(color: KColors.onInverse),
                  ),
                ),
                if (widget.onUndo != null)
                  Pressable(
                    onTap: widget.onUndo,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: KSpace.xs),
                      child: Text(
                        'Undo',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: KColors.inverseAccent,
                        ),
                      ),
                    ),
                  ),
                Pressable(
                  onTap: widget.onDismiss,
                  child: Padding(
                    padding: EdgeInsets.only(left: KSpace.xs),
                    child: Icon(
                      LucideIcons.x,
                      size: 16,
                      color: KColors.onInverse,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
