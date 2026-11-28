import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/gradients.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/buttons.dart';
import '../widgets/controls.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().signInWithGoogle();
    } catch (error) {
      if (!mounted) return;
      showToast(context, _readable(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Sign-in failures are usually one of a handful of setup problems, so
  /// say which rather than showing a raw exception.
  String _readable(Object error) {
    final text = error.toString();
    if (text.contains('missing-id-token')) {
      return 'Google sign-in is not switched on for this project yet.';
    }
    if (text.contains('network')) {
      return "Couldn't reach Google. Check the connection.";
    }
    if (text.contains('canceled') || text.contains('cancelled')) {
      return 'Sign-in cancelled.';
    }
    return "Couldn't sign in. Please try again.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HeroBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: KSpace.m),
                Row(
                  children: [
                    const BrandTile(size: 32),
                    const SizedBox(width: KSpace.sm),
                    Text(
                      'Wisp',
                      style: KText.sectionTitle.copyWith(letterSpacing: -0.4),
                    ),
                  ],
                ),
                // Centred when it fits, scrollable when it does not.
                // A plain Column is cut off on a short screen or at a
                // large text scale; Center around the scroll view keeps
                // the composition while letting it move when it must.
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _PreviewTile(
                            title: 'Book the villa',
                            meta: 'Done by Meera',
                            done: true,
                          ),
                          const SizedBox(height: KSpace.s),
                          const Padding(
                            padding: EdgeInsets.only(left: 20),
                            child: _PreviewTile(
                              title: 'Sunset at Chapora Fort',
                              meta: 'Added by Aman · 2 comments',
                              trailing: '5:30 pm',
                              raised: true,
                            ),
                          ),
                          const SizedBox(height: KSpace.xxl),
                          const Text(
                            'Lists you\nmake together',
                            style: KText.hero,
                          ),
                          const SizedBox(height: KSpace.m),
                          Text(
                            'One private group for your trip, your partner or '
                            'your party. Everyone adds, ticks off and comments.',
                            style: KText.bodyL.copyWith(
                              color: KColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                DarkButton(
                  label: _busy ? 'Signing in…' : 'Continue with Google',
                  onPressed: _busy ? null : _signIn,
                ),
                const SizedBox(height: KSpace.sm),
                Text(
                  'Groups stay private to the people you invite.',
                  textAlign: TextAlign.center,
                  style: KText.caption.copyWith(color: KColors.mutedGray),
                ),
                const SizedBox(height: KSpace.l),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The two cards that show what the product is. Decorative only.
class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.title,
    required this.meta,
    this.trailing,
    this.done = false,
    this.raised = false,
  });

  final String title;
  final String meta;
  final String? trailing;
  final bool done;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final card = KCard(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          IgnorePointer(
            child: KCheckbox(value: done, onChanged: (_) {}),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: KText.body.copyWith(
                      height: 1.35,
                      color: done ? KColors.mutedGray : KColors.charcoal,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: KColors.mutedGray,
                    ),
                  ),
                  Text(
                    meta,
                    style: KText.micro.copyWith(color: KColors.mutedGray),
                  ),
                ],
              ),
            ),
          ),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(right: KSpace.s),
              child: Text(
                trailing!,
                style: KText.tabular(KText.caption)
                    .copyWith(color: KColors.charcoal),
              ),
            ),
        ],
      ),
    );

    if (!raised) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(KRadius.card),
        boxShadow: KShadows.focus,
      ),
      child: card,
    );
  }
}
