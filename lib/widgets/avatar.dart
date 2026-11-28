import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/app_user.dart';

/// A circle with the member's initial on a tint picked from their uid.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.user, this.size = 32, this.ring});

  final AppUser user;
  final double size;

  /// A cream ring, used where avatars overlap in a stack.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: KColors.avatarTintFor(user.uid),
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 2),
      ),
      child: Text(
        user.initial,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: KColors.charcoal,
          height: 1,
        ),
      ),
    );
  }
}

/// Overlapping avatars, newest first, capped at [max].
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.users,
    this.size = 24,
    this.max = 5,
  });

  final List<AppUser> users;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final shown = users.take(max).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    const overlap = 6.0;

    return SizedBox(
      height: size,
      width: size * shown.length - overlap * (shown.length - 1),
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * (size - overlap),
              child: Avatar(user: shown[i], size: size, ring: KColors.cream),
            ),
        ],
      ),
    );
  }
}

/// A rose-tinted pill. "Owner" / "You".
class SoftBadge extends StatelessWidget {
  const SoftBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.s, vertical: 4),
      decoration: BoxDecoration(
        color: KColors.charcoal04,
        borderRadius: BorderRadius.circular(KRadius.control),
      ),
      child: Text(label, style: KText.caption.copyWith(color: KColors.charcoal)),
    );
  }
}
