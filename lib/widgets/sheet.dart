import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'buttons.dart';

/// Opens a bottom sheet: the scrim fades in, the sheet rises 16px, and a
/// tap anywhere on the scrim closes it.
Future<T?> showKSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: KMotion.normal,
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: builder(context),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final t = KMotion.curve.transform(animation.value);
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: t,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: const ColoredBox(color: KColors.scrim),
                ),
              ),
            ),
          ),
          Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - t) * 16),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

/// The sheet itself: grab handle, title row, then whatever it holds.
class KSheet extends StatelessWidget {
  const KSheet({
    super.key,
    required this.title,
    required this.children,
    this.footer,
  });

  final String title;
  final List<Widget> children;

  /// Stays put below the scrolling content — usually the primary button.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Material(
      color: KColors.cream,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            KSpace.m,
            KSpace.xs,
            KSpace.m,
            KSpace.l,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KColors.charcoal40,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: KSpace.m),
              Row(
                children: [
                  Expanded(child: Text(title, style: KText.sectionTitle)),
                  AppBarIconButton(
                    icon: LucideIcons.x,
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: KSpace.xs),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              if (footer != null) ...[
                const SizedBox(height: KSpace.m),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
