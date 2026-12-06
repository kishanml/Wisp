import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/theme_controller.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';

/// Who you are, and the few things that are yours rather than a
/// group's. Reached by tapping your own avatar.
Future<void> showProfileSheet(BuildContext context) {
  return showKSheet<void>(context: context, builder: (_) => const _Profile());
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = context.watch<ThemeController>();
    final me = state.currentUser;

    return KSheet(
      title: 'You',
      children: [
        if (me != null) ...[
          Row(
            children: [
              Avatar(user: me, size: 56),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      me.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KText.sectionTitle,
                    ),
                    Text(
                      'In ${state.myGroups.length} '
                      '${state.myGroups.length == 1 ? "group" : "groups"}',
                      style: KText.bodyS.copyWith(color: KColors.mutedGray),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: KSpace.l),
        ],
        Text('Appearance', style: KText.small),
        const SizedBox(height: KSpace.xs),
        KSegmented<AppThemeMode>(
          options: [
            for (final mode in AppThemeMode.values) (mode, mode.label),
          ],
          value: theme.mode,
          onChanged: theme.setMode,
        ),
        const SizedBox(height: KSpace.xs),
        Text(
          theme.mode == AppThemeMode.system
              ? 'Following your phone, which is currently '
                    '${theme.isDark ? "dark" : "light"}.'
              : 'Always ${theme.isDark ? "dark" : "light"}, whatever the '
                    'phone is set to.',
          style: KText.caption.copyWith(color: KColors.mutedGray),
        ),
        const SizedBox(height: KSpace.l),
        SizedBox(
          width: double.infinity,
          child: GhostButton(
            label: 'Sign out',
            onPressed: () async {
              final navigator = Navigator.of(context);
              await state.signOut();
              navigator.pop();
            },
          ),
        ),
      ],
    );
  }
}
