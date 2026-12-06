import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'buttons.dart';
import 'emoji_keyboard.dart';
import 'fields.dart';
import 'sheet.dart';
import 'surfaces.dart';

/// Lets somebody use any emoji their keyboard can reach, rather than
/// only the handful the grid offers.
///
/// There is no bundled emoji catalogue here on purpose: the phone
/// already has one, it is the one the person knows, and it is current.
/// This just takes whatever they type and keeps the last character.
///
/// Returns the chosen emoji, or null if they backed out.
Future<String?> showCustomEmojiSheet(
  BuildContext context, {
  String? current,
}) {
  return showKSheet<String>(
    context: context,
    builder: (_) => _CustomEmojiSheet(current: current),
  );
}

class _CustomEmojiSheet extends StatefulWidget {
  const _CustomEmojiSheet({this.current});

  final String? current;

  @override
  State<_CustomEmojiSheet> createState() => _CustomEmojiSheetState();
}

class _CustomEmojiSheetState extends State<_CustomEmojiSheet> {
  late final TextEditingController _field = TextEditingController(
    text: widget.current ?? '',
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// The last thing typed, as one character.
  ///
  /// Counted in graphemes, so a skin tone, a flag or a family comes back
  /// whole instead of as the several code points it is really made of.
  /// Taking the *last* one means a second tap replaces the first rather
  /// than appending, which is what somebody changing their mind expects.
  String? get _chosen {
    final typed = _field.text.trim();
    if (typed.isEmpty) return null;
    return typed.characters.last;
  }

  /// Anything outside plain ASCII counts. That lets through ™, ★ and
  /// every emoji while catching the real mistake, which is a stray
  /// letter left behind from typing a name.
  bool get _usable {
    final one = _chosen;
    return one != null && one.runes.any((rune) => rune > 0x7F);
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    final usable = _usable;
    final mistyped = chosen != null && !usable;

    return KSheet(
      title: 'Choose an emoji',
      footer: PrimaryButton(
        label: 'Use this emoji',
        onPressed: usable ? () => Navigator.of(context).pop(chosen) : null,
      ),
      children: [
        Center(
          child: EmojiTile(
            emoji: usable ? chosen! : '',
            size: 88,
            radius: 20,
            plain: true,
          ),
        ),
        const SizedBox(height: KSpace.l),
        // Tapping one is the quick way; the field is still here because
        // a keyboard reaches emoji this list leaves out, and because
        // pasting one somebody sent you should work.
        EmojiKeyboard(
          height: 228,
          onPick: (emoji) => setState(() => _field.text = emoji),
        ),
        const SizedBox(height: KSpace.s),
        KField(
          controller: _field,
          placeholder: 'Or type one',
          textCapitalization: TextCapitalization.none,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: KSpace.xs),
        Text(
          mistyped
              ? "That's a letter, not an emoji."
              : 'Whatever you type, the last character is used.',
          style: KText.caption.copyWith(
            color: mistyped ? KColors.error : KColors.mutedGray,
          ),
        ),
      ],
    );
  }
}
